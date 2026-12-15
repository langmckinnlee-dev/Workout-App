import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_application_1/models/workout.dart';
import 'package:material_ui/material_ui.dart';



/// Holds the signed-in user's data and keeps it in sync with Firestore.
///
/// Firestore layout (everything lives under the user's own id):
///   users/{uid}                  -> { waterGoal: 8 }
///   users/{uid}/days/{yyyy-MM-dd} -> { exercises: [...], water: 3 }
///
/// When the signed-in user changes (log in, log off, switch account) the old
/// data is cleared and the new user's data is loaded automatically.
class AppStore extends ChangeNotifier {
  AppStore._();

  static final AppStore instance = AppStore._();

  final FirebaseFirestore _db = FirebaseFirestore.instance;

  StreamSubscription<User?>? _authSub;
  StreamSubscription<DocumentSnapshot<Map<String, dynamic>>>? _profileSub;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _daysSub;

  String? _uid;
  final Map<DateTime, List<Exercise>> _workouts = {};
  final Map<DateTime, int> _water = {};

  /// False until the signed-in user's data has arrived from Firestore.
  bool loaded = false;

  /// Daily water goal in glasses (changed on the Settings page).
  int waterGoal = 8;

  /// Call once from main() after Firebase.initializeApp().
  void init() {
    _authSub?.cancel();
    _authSub = FirebaseAuth.instance.authStateChanges().listen(_onUserChanged);
  }

  void _onUserChanged(User? user) {
    _profileSub?.cancel();
    _daysSub?.cancel();
    _workouts.clear();
    _water.clear();
    waterGoal = 8;
    loaded = false;
    _uid = user?.uid;
    notifyListeners();

    if (user == null) return;

    final userDoc = _db.collection('users').doc(user.uid);

    _profileSub = userDoc.snapshots().listen((snap) {
      waterGoal = (snap.data()?['waterGoal'] as num?)?.toInt() ?? 8;
      notifyListeners();
    });

    _daysSub = userDoc.collection('days').snapshots().listen((snap) {
      _workouts.clear();
      _water.clear();
      for (final doc in snap.docs) {
        final day = DateTime.parse(doc.id);
        final data = doc.data();
        final exercises = (data['exercises'] as List? ?? const [])
            .map((e) => Exercise.fromMap(Map<String, dynamic>.from(e as Map)))
            .toList();
        if (exercises.isNotEmpty) _workouts[day] = exercises;
        final water = (data['water'] as num?)?.toInt() ?? 0;
        if (water > 0) _water[day] = water;
      }
      loaded = true;
      notifyListeners();
    });
  }

  // ---- workouts ----------------------------------------------------------

  /// The exercise list for a day (created empty if there isn't one yet).
  List<Exercise> exercisesFor(DateTime day) =>
      _workouts.putIfAbsent(dayKey(day), () => []);

  bool hasWorkout(DateTime day) =>
      (_workouts[dayKey(day)] ?? const []).isNotEmpty;

  double volumeFor(DateTime day) => (_workouts[dayKey(day)] ?? const [])
      .fold<double>(0, (sum, e) => sum + e.volume);

  double get allTimeVolume =>
      _workouts.keys.fold<double>(0, (sum, d) => sum + volumeFor(d));

  /// Days with at least one exercise in the last 7 days (including today).
  int get workoutsThisWeek {
    final today = dayKey(DateTime.now());
    var count = 0;
    for (var i = 0; i < 7; i++) {
      if (hasWorkout(today.subtract(Duration(days: i)))) count++;
    }
    return count;
  }

  /// Call this after you change exercises or sets for [day]. Updates the
  /// screens right away, then saves that day to the user's Firestore data.
  Future<void> saveDay(DateTime day) async {
    notifyListeners();
    final uid = _uid;
    if (uid == null) return;

    final key = dayKey(day);
    final exercises = _workouts[key] ?? const <Exercise>[];
    final water = _water[key] ?? 0;
    final ref =
        _db.collection('users').doc(uid).collection('days').doc(dayId(key));

    if (exercises.isEmpty && water == 0) {
      await ref.delete(); // don't keep empty days around
    } else {
      await ref.set({
        'exercises': exercises.map((e) => e.toMap()).toList(),
        'water': water,
      });
    }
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
    final uid = _uid;
    if (uid == null) return;
    _db
        .collection('users')
        .doc(uid)
        .set({'waterGoal': goal}, SetOptions(merge: true));
  }
}
