import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../legal/legal_text.dart';
import '../models/cardio_effort.dart';
import '../models/history.dart' as history;
import '../models/home_layout.dart';
import '../models/routine.dart';
import '../models/shared_workout.dart' show fingerprint;
import '../models/workout.dart';
import 'report.dart';
import 'set_drafts.dart';
import 'workout_timer.dart';

/// Holds the signed-in user's data and keeps it in sync with Firestore.
///
/// Firestore layout (everything lives under the user's own id):
///   users/{uid}                  -> { waterGoal: 8, bodyWeight: 180, consent }
///   users/{uid}/days/{yyyy-MM-dd} -> { exercises: [...], water: 3 }
///
/// When the signed-in user changes (log in, log off, switch account) the old
/// data is cleared and the new user's data is loaded automatically.
class AppStore extends ChangeNotifier {
  @visibleForTesting
  AppStore({this._testDb});

  static final AppStore instance = AppStore();

  final FirebaseFirestore? _testDb;
  late final FirebaseFirestore _db = _testDb ?? FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  final List<StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
      _daysSubs = [];

  String? _uid;

  /// The id of the user whose data this is, or null if nobody is signed in.
  String? get uid => _uid;

  final Map<DateTime, List<Exercise>> _workouts = {};
  final Map<DateTime, int> _water = {};

  /// Sets that have been typed in but not saved yet.
  final SetDrafts drafts = SetDrafts();

  /// Times today's sets and rests.
  final WorkoutTimer timer = WorkoutTimer();

  /// False until the signed-in user's data has arrived from Firestore.
  bool loaded = false;

  /// True while the data can't be reached. It goes on trying.
  bool loadProblem = false;

  /// True if the data arrived, but some of it can't be read. Nothing is shown
  /// then, because the missing part could be saved over.
  bool unreadable = false;

  /// Called when the server refuses a change. main.dart tells the user.
  VoidCallback? onSaveFailed;

  /// Daily water goal in glasses (changed on the Settings page).
  int waterGoal = 8;

  /// Workouts to do each week (changed on the Settings page).
  int weeklyGoal = 3;

  /// Where the sections of Home are.
  HomeLayout homeLayout = HomeLayout.standard;

  /// Seconds of rest after which the timer says to go again, or null for never.
  int? restGoal;

  /// The user's body weight in lb (Settings page), or null if not set.
  double? bodyWeight;

  /// Lowercased names of "Your exercises" the user removed from the picker.
  final Set<String> hiddenExercises = {};

  /// What the user weighed on each day they entered it, in lb.
  final Map<DateTime, double> weightLog = {};

  /// The user's saved routines, A to Z.
  List<Routine> routines = const [];

  /// Picker edits, keyed by the lowercased ORIGINAL exercise name.
  final Map<String, Map<String, dynamic>> exerciseEdits = {};

  /// Call once from main() after Firebase.initializeApp().
  void init() {
    _authSub?.cancel();
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUserChanged);
  }

  /// The version of the terms the user agreed to, or null until it has loaded.
  int? _consentVersion;

  /// True right after agreeing on the login page, until that is saved.
  bool agreedAtSignIn = false;

  /// True if the user still has to agree to the terms and privacy policy.
  bool get needsConsent => (_consentVersion ?? kLegalVersion) < kLegalVersion;

  /// Remembers that the user agreed to the current terms, and when.
  void saveConsent() {
    agreedAtSignIn = false;
    _consentVersion = kLegalVersion;
    notifyListeners();
    _saveProfile({
      'consent': {
        'version': kLegalVersion,
        'at': FieldValue.serverTimestamp(),
      },
    });
  }

  void _onUserChanged(User? user) => load(user?.uid);

  /// Loads the signed-in user's data again.
  void reload() => load(FirebaseAuth.instance.currentUser?.uid);

  /// Loads a user's data, or clears it for null.
  void load(String? uid) {
    _profileSub?.cancel();
    _stopDays();
    _workouts.clear();
    _water.clear();
    drafts.clear();
    timer.stop();
    waterGoal = 8;
    weeklyGoal = 3;
    homeLayout = HomeLayout.standard;
    restGoal = null;
    bodyWeight = null;
    hiddenExercises.clear();
    exerciseEdits.clear();
    routines = const [];
    weightLog.clear();
    loaded = false;
    loadProblem = unreadable = false;
    _consentVersion = null;
    _uid = uid;
    notifyListeners();

    if (uid == null) return;

    final userDoc = _db.collection('users').doc(uid);

    _profileSub = userDoc.snapshots().listen((snap) {
      try {
        _readProfile(snap.data());
      } catch (error, stack) {
        reportProblem('reading the settings', error, stack);
      }
      notifyListeners();
    }, onError: _loadFailed);

    _listenToDays(userDoc.collection('days'));
  }

  void _readProfile(Map<String, dynamic>? data) {
    waterGoal = (data?['waterGoal'] as num?)?.toInt() ?? 8;
    bodyWeight = (data?['bodyWeight'] as num?)?.toDouble();
    restGoal = (data?['restGoal'] as num?)?.toInt();
    weeklyGoal = ((data?['weeklyGoal'] as num?)?.toInt() ?? 3).clamp(1, 7);
    homeLayout = HomeLayout.fromMap(data);

    hiddenExercises
      ..clear()
      ..addAll((data?['hiddenExercises'] as List? ?? const []).cast<String>());

    exerciseEdits.clear();
    final edits = data?['exerciseEdits'] as Map? ?? const {};
    edits.forEach((k, v) =>
        exerciseEdits[k as String] = Map<String, dynamic>.from(v as Map));

    weightLog.clear();
    for (final MapEntry(:key, :value)
        in ((data?['bodyWeights'] as Map?) ?? const {}).entries) {
      final day = DateTime.tryParse(key as String);
      if (day != null) weightLog[day] = (value as num).toDouble();
    }

    _setRoutines([
      for (final r in (data?['routines'] as List?) ?? const [])
        ?Routine.fromMap(r),
    ]);

    final consent = data?['consent'] as Map?;
    _consentVersion = (consent?['version'] as num?)?.toInt() ?? 0;
    if (needsConsent && agreedAtSignIn) saveConsent();
    agreedAtSignIn = false;
  }

  void _loadFailed(Object _) {
    if (loaded) return;
    loadProblem = true;
    notifyListeners();
  }

  void _stopDays() {
    for (final sub in _daysSubs) {
      sub.cancel();
    }
    _daysSubs.clear();
  }

  /// How many days back count as recent.
  static const _recentDays = 42;

  /// Keeps up with the saved days. The recent ones are listened to separately,
  /// because every change delivers all the days of its listener again.
  ///
  /// Without internet and without a saved copy, Firestore says there are no
  /// days at all. Believing that would save over the real ones later, so it
  /// waits for the server ([untilServer]).
  void _listenToDays(CollectionReference<Map<String, dynamic>> days,
      {bool untilServer = false}) {
    _stopDays();
    final now = DateTime.now();
    final since = dayId(DateTime(now.year, now.month, now.day - _recentDays));
    final parts = [
      days.where(FieldPath.documentId, isGreaterThanOrEqualTo: since),
      days.where(FieldPath.documentId, isLessThan: since),
    ];
    final first = List<QuerySnapshot<Map<String, dynamic>>?>.filled(2, null);
    for (final (i, part) in parts.indexed) {
      _daysSubs.add(part
          .snapshots(includeMetadataChanges: untilServer)
          .listen((snap) {
        if (loaded) {
          try {
            applyDays({
              for (final change in snap.docChanges)
                // What this app is still saving is on the screen already.
                if (!change.doc.metadata.hasPendingWrites)
                  change.doc.id: change.type == DocumentChangeType.removed
                      ? null
                      : change.doc.data(),
            });
          } catch (error, stack) {
            reportProblem('reading changed days', error, stack);
          }
          return;
        }
        first[i] = snap;
        final all = first.nonNulls;
        if (all.length < parts.length) return;
        if (all.every((s) => s.docs.isEmpty) &&
            all.any((s) => s.metadata.isFromCache)) {
          loadProblem = true;
          notifyListeners();
          if (!untilServer) _listenToDays(days, untilServer: true);
          return;
        }
        try {
          loadDays({
            for (final s in all)
              for (final d in s.docs) d.id: d.data(),
          });
        } catch (error, stack) {
          reportProblem('reading the log', error, stack);
          unreadable = true;
          notifyListeners();
        }
      }, onError: _loadFailed));
    }
  }

  static ({List<Exercise> exercises, int water}) _readDay(
          Map<String, dynamic> data) =>
      (
        exercises: [
          for (final (i, e) in (data['exercises'] as List? ?? const []).indexed)
            Exercise.fromMap(Map<String, dynamic>.from(e as Map), index: i),
        ],
        water: (data['water'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> _dayMap(DateTime day) => {
        'exercises': [
          for (final e in _workouts[day] ?? const <Exercise>[]) e.toMap(),
        ],
        'water': _water[day] ?? 0,
      };

  /// Takes over days that changed, keyed by [dayId]. Null means it was deleted.
  /// Days that are the same already are left alone, so nothing is redrawn for
  /// this app's own changes.
  @visibleForTesting
  void applyDays(Map<String, Map<String, dynamic>?> changes) {
    final read = {
      for (final MapEntry(key: id, value: data) in changes.entries)
        if (DateTime.parse(id) case final day
            when fingerprint(data ?? const {'exercises': [], 'water': 0}) !=
                fingerprint(_dayMap(day)))
          day: _readDay(data ?? const {}),
    };
    if (read.isEmpty) return;
    read.forEach((day, data) {
      _workouts[day] = data.exercises;
      _water[day] = data.water;
    });
    notifyListeners();
  }

  /// Replaces every day with the saved ones, keyed by [dayId].
  ///
  /// Reads them all before replacing anything. If one can't be read, this
  /// throws and what's on screen stays, so it can't be saved over as empty.
  @visibleForTesting
  void loadDays(Map<String, Map<String, dynamic>> days) {
    final workouts = <DateTime, List<Exercise>>{};
    final waters = <DateTime, int>{};
    days.forEach((id, data) {
      final day = DateTime.parse(id);
      final (:exercises, :water) = _readDay(data);
      if (exercises.isNotEmpty) workouts[day] = exercises;
      if (water > 0) waters[day] = water;
    });

    _workouts
      ..clear()
      ..addAll(workouts);
    _water
      ..clear()
      ..addAll(waters);
    loaded = true;
    loadProblem = unreadable = false;
    notifyListeners();
  }

  /// Deletes everything stored for the user, on the server too.
  Future<void> deleteEverything() async {
    final uid = _uid;
    if (uid == null) return;
    load(null); // stop listening, and stop anything else from being saved

    final userDoc = _db.collection('users').doc(uid);
    final days = await userDoc
        .collection('days')
        .get(const GetOptions(source: Source.server));
    final docs = [for (final d in days.docs) d.reference, userDoc];
    // One batch can hold 500.
    for (var i = 0; i < docs.length; i += 400) {
      final batch = _db.batch();
      docs.skip(i).take(400).forEach(batch.delete);
      await batch.commit();
    }
  }

  /// The user's log and settings, as text they can keep.
  String exportData(
      {String? name, String? email, Map<String, dynamic>? friends}) {
    final days = {..._workouts.keys, ..._water.keys}.toList()..sort();
    return const JsonEncoder.withIndent('  ').convert({
      'name': name,
      'email': email,
      'waterGoal': waterGoal,
      'bodyWeight': bodyWeight,
      'bodyWeights': {
        for (final day in weightLog.keys.toList()..sort())
          dayId(day): weightLog[day],
      },
      'restGoalSeconds': restGoal,
      'weeklyGoal': weeklyGoal,
      ...homeLayout.toMap(),
      'agreedToTermsVersion': _consentVersion,
      'hiddenExercises': hiddenExercises.toList(),
      'exerciseEdits': exerciseEdits,
      'routines': [for (final r in routines) r.toMap()],
      'friendsAndChallenges': ?friends,
      'days': {
        for (final day in days)
          if (hasWorkout(day) || waterFor(day) > 0)
            dayId(day): {
              'exercises': [
                for (final e in _workouts[day] ?? const <Exercise>[]) e.toMap(),
              ],
              'water': waterFor(day),
            },
      },
    });
  }

  // ---- workouts ----------------------------------------------------------

  /// The exercise list for a day (created empty if there isn't one yet).
  List<Exercise> exercisesFor(DateTime day) =>
      _workouts.putIfAbsent(dayKey(day), () => []);

  /// Every logged day and its exercises.
  Map<DateTime, List<Exercise>> get workouts => UnmodifiableMapView(_workouts);

  bool hasWorkout(DateTime day) =>
      (_workouts[dayKey(day)] ?? const []).isNotEmpty;

  double volumeFor(DateTime day) => (_workouts[dayKey(day)] ?? const [])
      .fold<double>(0, (total, e) => total + e.volume);

  /// Days with a workout, newest first. Pass [month] for just that month.
  List<DateTime> workoutDays({DateTime? month}) => [
        for (final day in _workouts.keys)
          if (hasWorkout(day) &&
              (month == null ||
                  (day.year == month.year && day.month == month.month)))
            day,
      ]..sort((a, b) => b.compareTo(a));

  double get allTimeVolume =>
      _workouts.keys.fold<double>(0, (total, d) => total + volumeFor(d));

  /// Your heaviest set of [exercise] with the same equipment.
  ({double weight, int reps})? personalBest(Exercise exercise) =>
      history.personalBest(_workouts.values.expand((day) => day), exercise);

  /// Equipment names you've typed in before.
  List<String> get customEquipment =>
      history.customEquipment(_workouts.values.expand((day) => day));

  /// What was done the last time before [day], with the same equipment.
  history.Session? lastTime(Exercise exercise, DateTime day) =>
      history.lastTime(_workouts, exercise, day);

  /// Every day [exercise] was done with the same equipment, oldest first.
  List<history.Session> sessionsOf(Exercise exercise) =>
      history.sessionsOf(_workouts, exercise);

  /// The most recent exercise with this name.
  Exercise? lastLogged(String name) => history.lastLogged(_workouts, name);

  // ---- saving --------------------------------------------------------------

  DocumentReference<Map<String, dynamic>>? get _userDoc =>
      _uid == null ? null : _db.collection('users').doc(_uid);

  /// Looks after something that is being saved, without anyone waiting for it.
  /// The screens show it already, and without internet Firestore is only done
  /// once there is a connection again.
  void _watch(Future<void> saving) {
    final user = _uid;
    saving.catchError((Object error, StackTrace stack) {
      reportProblem('saving', error, stack);
      if (_uid == user) onSaveFailed?.call();
    });
  }

  /// Saves [changes] to the user's settings. The others stay as they are.
  void _saveProfile(Map<String, dynamic> changes) {
    final doc = _userDoc;
    if (doc != null) _watch(doc.set(changes, SetOptions(merge: true)));
  }

  /// Call this after you change exercises or sets for [day]. Updates the
  /// screens right away, then saves that day to the user's Firestore data.
  void saveDay(DateTime day) {
    notifyListeners();
    final key = dayKey(day);
    final doc = _userDoc?.collection('days').doc(dayId(key));
    if (doc == null) return;
    _watch(!hasWorkout(key) && waterFor(key) == 0
        ? doc.delete() // don't keep empty days around
        : doc.set(_dayMap(key)));
  }

  /// Adds [exercises] to [day] without their sets, except any it already has.
  void addAgain(DateTime day, Iterable<Exercise> exercises) {
    final into = exercisesFor(day);
    into.addAll(missingFrom(into, exercises));
    saveDay(day);
  }

  /// Moves an exercise so that it's number [to] of its day, counting from 0.
  void moveExercise(DateTime day, String id, int to) {
    final exercises = exercisesFor(day);
    final from = exercises.indexWhere((e) => e.id == id);
    if (from < 0 || from == to) return;
    exercises.insert(
        to.clamp(0, exercises.length - 1), exercises.removeAt(from));
    saveDay(day);
  }

  void _setRoutines(List<Routine> all) => routines = all
    ..sort((a, b) => Routine.keyOf(a.name).compareTo(Routine.keyOf(b.name)));

  /// Saves [exercises] as a routine. It replaces one with the same name.
  void saveRoutine(String name, Iterable<Exercise> exercises) =>
      _changeRoutines(name, Routine(name.trim(), missingFrom([], exercises)));

  void deleteRoutine(Routine routine) => _changeRoutines(routine.name, null);

  void _changeRoutines(String name, Routine? routine) {
    _setRoutines([
      for (final r in routines)
        if (Routine.keyOf(r.name) != Routine.keyOf(name)) r,
      ?routine,
    ]);
    notifyListeners();
    _saveProfile({
      'routines': [for (final r in routines) r.toMap()],
    });
  }

  /// Saves a stretch of cardio, timed or typed in. Looks the exercise up by id,
  /// because its object may have been replaced since [draft] was made.
  void saveTime(DateTime day, SetDraft draft) {
    final exercise = exerciseById(day, draft.cardioId);
    final seconds = draft.setSeconds ?? 0;
    if (exercise == null) return;
    drafts.of(day, exercise).remove(draft);
    draft.dispose();
    if (seconds > 0) {
      exercise.sets.add(SetEntry.time(seconds,
          pause: draft.restSeconds, meters: draft.meters));
      exercise.distanceUnit = draft.distanceUnit ?? exercise.distanceUnit;
    }
    saveDay(day);
  }

  Exercise? exerciseById(DateTime day, String? id) =>
      exercisesFor(day).where((e) => e.id == id).firstOrNull;

  /// Sets how far one go at a cardio exercise was. [index] is any of its
  /// stretches. Null [meters] clears it.
  void saveDistance(DateTime day, String exerciseId, int index,
      double? meters, DistanceUnit unit) {
    final exercise = exerciseById(day, exerciseId);
    if (exercise == null || index >= exercise.sets.length) return;
    final bout = cardioBouts(exercise)
        .firstWhere((b) => b.first <= index && index <= b.last);
    for (var i = bout.first; i <= bout.last; i++) {
      exercise.sets[i].meters = i == bout.last ? meters : null;
    }
    exercise.distanceUnit = unit;
    saveDay(day);
  }

  // ---- water -------------------------------------------------------------

  int waterFor(DateTime day) => _water[dayKey(day)] ?? 0;

  void addWater(DateTime day, int delta) {
    final key = dayKey(day);
    _water[key] = (waterFor(key) + delta).clamp(0, 99);
    saveDay(key);
  }

  void setWaterGoal(int goal) {
    waterGoal = goal;
    notifyListeners();
    _saveProfile({'waterGoal': goal});
  }

  void setWeeklyGoal(int workouts) {
    weeklyGoal = workouts;
    notifyListeners();
    _saveProfile({'weeklyGoal': workouts});
  }

  void setHomeLayout(HomeLayout layout) {
    homeLayout = layout;
    notifyListeners();
    _saveProfile(layout.toMap());
  }

  void setRestGoal(int? seconds) {
    restGoal = seconds;
    notifyListeners();
    _saveProfile({'restGoal': seconds ?? FieldValue.delete()});
  }

  /// Used for bodyweight sets saved from now on, and kept as today's weight.
  /// Null clears it, but not the weights of earlier days.
  void setBodyWeight(double? weight) {
    final today = dayKey(DateTime.now());
    bodyWeight = weight;
    if (weight != null) weightLog[today] = weight;
    notifyListeners();
    _saveProfile({
      'bodyWeight': weight ?? FieldValue.delete(),
      if (weight != null) 'bodyWeights': {dayId(today): weight},
    });
  }

  void deleteWeight(DateTime day) {
    weightLog.remove(day);
    notifyListeners();
    _saveProfile({
      'bodyWeights': {dayId(day): FieldValue.delete()},
    });
  }

  // ---- your custom exercises (picker only; past workouts are untouched) ----

  /// Remove an exercise from "Your exercises".
  void hideExercise(String key) {
    hiddenExercises.add(key);
    exerciseEdits.remove(key);
    notifyListeners();
    _saveProfile({
      'hiddenExercises': FieldValue.arrayUnion([key]),
      'exerciseEdits': {key: FieldValue.delete()},
    });
  }

  /// Bring a removed exercise back (used when the user re-adds it by name).
  void unhideExercise(String name) {
    final key = name.trim().toLowerCase();
    if (!hiddenExercises.remove(key)) return;
    notifyListeners();
    _saveProfile({
      'hiddenExercises': FieldValue.arrayRemove([key]),
    });
  }

  /// Save a new name / muscles for an exercise in the picker.
  void editExercise(
    String key,
    String name,
    List<String> primary,
    List<String> secondary, {
    bool cardio = false,
    bool hold = false,
  }) {
    final edit = {
      'name': name,
      'primary': primary,
      'secondary': secondary,
      'cardio': cardio,
      'hold': hold,
    };
    exerciseEdits[key] = edit;
    notifyListeners();
    _saveProfile({
      'exerciseEdits': {key: edit},
    });
  }

  /// Every exercise logged on days between [from] and [to] (inclusive).
  Iterable<Exercise> exercisesBetween(DateTime from, DateTime to) sync* {
    final start = dayKey(from);
    final end = dayKey(to);
    for (final entry in _workouts.entries) {
      if (!entry.key.isBefore(start) && !entry.key.isAfter(end)) {
        yield* entry.value;
      }
    }
  }
}
