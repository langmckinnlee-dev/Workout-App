import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../models/duel.dart';
import '../models/shared_workout.dart';
import '../models/workout.dart';
import 'app_store.dart';

enum FriendStatus {
  accepted,

  /// They asked, and the user hasn't answered yet.
  askedMe,

  /// The user asked, and they haven't answered yet.
  waiting,
}

typedef Friend = ({
  String id,
  String uid,
  String name,
  FriendStatus status,
});

/// Something the user can fix, with a message to show them.
class FriendsException implements Exception {
  const FriendsException(this.message);

  final String message;

  @override
  String toString() => message;
}

const kMaxNameLength = 30;

/// Friends and challenges. All of it is off until the user turns it on.
///
/// Firestore layout (firestore.rules decides who can see and change it):
///   users/{uid}.friends                 -> { name, code }, missing if it's off
///   friendCodes/{code}                  -> { uid, name }
///   friendships/{uidA_uidB}             -> { people, from, status, names, code }
///   sharedWorkouts/{uid}/days/{yyyy-MM-dd} -> { exercises }
///   duels/{uidA_uidB}                   -> see [Duel]
///
/// The shared workouts are copies without private details (see [sharedDay]).
/// Everyone's own app adds up their score.
class FriendsStore extends ChangeNotifier {
  FriendsStore({this._testDb, this._log = _appLog});

  static final FriendsStore instance = FriendsStore();

  /// The signed-in user's workouts, or null while they are loading.
  static Map<DateTime, List<Exercise>>? _appLog(String uid) {
    final store = AppStore.instance;
    return store.loaded && store.uid == uid ? store.workouts : null;
  }

  final Map<DateTime, List<Exercise>>? Function(String uid) _log;
  final FirebaseFirestore? _testDb;
  late final FirebaseFirestore _db = _testDb ?? FirebaseFirestore.instance;

  String? _uid;
  StreamSubscription<dynamic>? _meSub;
  StreamSubscription<dynamic>? _friendsSub;
  StreamSubscription<dynamic>? _duelsSub;
  Timer? _soon;

  /// What friends can see now, as day ids with fingerprints. Null until known.
  Map<String, String>? _sent;
  Future<void>? _syncing;
  bool _syncAgain = false;
  bool _turningOff = false;

  /// False until it's known whether this is turned on.
  bool loaded = false;

  /// True if friends or challenges couldn't be loaded.
  bool failed = false;

  /// The name friends see and the code they can add the user with. Both are
  /// null while this is turned off.
  String? name;
  String? code;
  List<Friend> _friends = const [];
  List<Duel> _duels = const [];

  bool get isOn => code != null;
  String get uid => _uid ?? '';

  List<Friend> friendsWith(FriendStatus status) =>
      [for (final f in _friends) if (f.status == status) f];

  /// The weekly challenges. The ones where it's the user's turn come first, then
  /// the ones that end first.
  List<Duel> get duels {
    final now = DateTime.now();
    int order(Duel d) => isMyTurn(d)
        ? 0
        : d.isOver(now)
            ? 2
            : d.hasStarted
                ? 1
                : 3;
    return [..._duels]..sort((a, b) {
        final byOrder = order(a).compareTo(order(b));
        return byOrder != 0
            ? byOrder
            : (a.until ?? now).compareTo(b.until ?? now);
      });
  }

  Duel? duelWith(Friend friend) =>
      _duels.where((d) => d.id == friend.id).firstOrNull;

  /// True if the user can spin the wheel now.
  bool isMyTurn(Duel duel) => duel.isTurnOf(uid, DateTime.now());

  /// Things that wait for the user, for the number on the tab.
  int get waitingCount =>
      friendsWith(FriendStatus.askedMe).length + _duels.where(isMyTurn).length;

  /// Call once from main(), after [AppStore.init].
  void init() {
    FirebaseAuth.instance.authStateChanges().listen((user) => load(user?.uid));
    AppStore.instance.addListener(logChanged);
  }

  /// Loads everything for a user, or clears it for null.
  void load(String? uid) {
    _meSub?.cancel();
    _stopListening();
    _uid = uid;
    loaded = false;
    name = code = null;
    notifyListeners();
    if (uid == null) return;

    _meSub = _userDoc.snapshots().listen((snap) {
      final friends = snap.data()?['friends'] as Map?;
      final wasOn = isOn;
      name = friends?['name'] as String?;
      code = friends?['code'] as String?;
      loaded = true;
      if (isOn && !wasOn) _startListening();
      if (!isOn) _stopListening();
      notifyListeners();
    }, onError: _loadFailed);
  }

  /// Tries again after something couldn't be loaded.
  void retry() => load(_uid);

  void _loadFailed(Object _) {
    failed = true;
    notifyListeners();
  }

  void _stopListening() {
    _friendsSub?.cancel();
    _duelsSub?.cancel();
    _soon?.cancel();
    _friends = const [];
    _duels = const [];
    _sent = null;
    failed = false;
  }

  void _startListening() {
    final me = uid;
    _friendsSub = _mine('friendships').snapshots().listen((snap) {
      _friends = [
        for (final d in snap.docs) ?_readFriend(d.id, d.data(), me),
      ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      notifyListeners();
    }, onError: _loadFailed);
    _duelsSub = _mine('duels').snapshots().listen((snap) {
      _duels = [for (final d in snap.docs) ?_readDuel(d)];
      notifyListeners();
      logChanged();
    }, onError: _loadFailed);
    logChanged();
  }

  static Duel? _readDuel(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) return null;
    final until = data['until'];
    return Duel.fromMap(doc.id,
        {...data, 'until': until is Timestamp ? until.toDate() : null});
  }

  static Friend? _readFriend(String id, Map<String, dynamic> m, String me) {
    try {
      final other =
          (m['people'] as List).cast<String>().firstWhere((p) => p != me);
      return (
        id: id,
        uid: other,
        name: (m['names'] as Map)[other] as String,
        status: m['status'] == 'accepted'
            ? FriendStatus.accepted
            : m['from'] == me
                ? FriendStatus.waiting
                : FriendStatus.askedMe,
      );
    } catch (_) {
      return null;
    }
  }

  // ---- places in the database ---------------------------------------------

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      _db.collection('users').doc(_uid);
  CollectionReference<Map<String, dynamic>> get _sharedDays =>
      _db.collection('sharedWorkouts').doc(_uid).collection('days');
  DocumentReference<Map<String, dynamic>> _codeDoc(String code) =>
      _db.collection('friendCodes').doc(code);
  DocumentReference<Map<String, dynamic>> _duelDoc(String id) =>
      _db.collection('duels').doc(id);
  Query<Map<String, dynamic>> _mine(String collection) =>
      _db.collection(collection).where('people', arrayContains: _uid);

  // ---- turning it on and off ----------------------------------------------

  /// No letters or numbers that look alike.
  static const _codeLetters = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';

  static String _newCode() {
    final random = math.Random.secure();
    return [
      for (var i = 0; i < 8; i++)
        _codeLetters[random.nextInt(_codeLetters.length)],
    ].join();
  }

  /// "ABCD2345" -> "ABCD-2345"
  static String showCode(String code) =>
      code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;

  /// Reads a code however it was typed, also if the whole [invitation] was
  /// pasted.
  static String cleanCode(String typed) =>
      (RegExp(r'\b[A-Z0-9]{4}-[A-Z0-9]{4}\b').stringMatch(typed) ?? typed)
          .toUpperCase()
          .replaceAll(RegExp('[^A-Z0-9]'), '');

  /// A message that tells a friend what to do with the code.
  static String invitation(String code) =>
      'Add me on LiftLog so we can challenge each other! My friend code is '
      '${showCode(code)}. Sign in at https://liftlog-lang-2026.web.app, open '
      'Challenges and tap "Add a friend".';

  Future<void> turnOn(String name) => _setMe(name, _newCode());

  /// Makes the old code stop working. Friends stay friends.
  Future<void> changeCode() => _setMe(name!, _newCode());

  Future<void> _setMe(String name, String code) async {
    final old = this.code;
    final batch = _db.batch()
      ..set(_codeDoc(code), {'uid': uid, 'name': name})
      ..set(_userDoc, {
        'friends': {'name': name, 'code': code},
      }, SetOptions(merge: true));
    if (old != null) batch.delete(_codeDoc(old));
    await batch.commit();
  }

  /// Changes the name friends see, everywhere.
  Future<void> rename(String name) async {
    final batch = _db.batch()
      ..set(_codeDoc(code!), {'uid': uid, 'name': name})
      ..set(_userDoc, {
        'friends': {'name': name, 'code': code},
      }, SetOptions(merge: true));
    for (final f in _friends) {
      batch.update(
          _db.collection('friendships').doc(f.id), {'names.$uid': name});
    }
    for (final d in _duels) {
      batch.update(_duelDoc(d.id), {'names.$uid': name});
    }
    await batch.commit();
  }

  /// Removes everything friends could see, and all friends and challenges. Does
  /// nothing if it was never turned on. Has to be called before the account is
  /// deleted.
  Future<void> turnOff() async {
    if (_uid == null) return;
    _turningOff = true; // stops anything from being shared again
    try {
      await _turnOff();
    } finally {
      _turningOff = false;
    }
  }

  Future<void> _turnOff() async {
    const server = GetOptions(source: Source.server);
    final me = await _userDoc.get(server);
    final code = (me.data()?['friends'] as Map?)?['code'] as String?;
    if (code == null) return;
    await _syncing;
    _sent = null;

    final results = await Future.wait([
      _sharedDays.get(server),
      _mine('friendships').get(server),
      _mine('duels').get(server),
    ]);
    final docs = [for (final r in results) ...r.docs];
    final steps = <void Function(WriteBatch)>[
      for (final d in docs) (b) => b.delete(d.reference),
      (b) => b.delete(_codeDoc(code)),
      // Last, so a failure halfway can be tried again.
      (b) => b.set(_userDoc, {'friends': FieldValue.delete()},
          SetOptions(merge: true)),
    ];
    // One batch can hold 500.
    for (var i = 0; i < steps.length; i += 400) {
      final batch = _db.batch();
      for (final step in steps.skip(i).take(400)) {
        step(batch);
      }
      await batch.commit();
    }
  }

  // ---- friends --------------------------------------------------------------

  /// Asks the person with this code to be friends. Accepts right away if they
  /// had already asked.
  Future<void> addFriend(String typed) async {
    final code = cleanCode(typed);
    if (code == this.code) {
      throw const FriendsException("That's your own code. Ask your friend for "
          'theirs.');
    }
    final found = code.length != 8
        ? null
        : (await _codeDoc(code).get(const GetOptions(source: Source.server)))
            .data();
    if (found == null) {
      throw const FriendsException('No one has that code. Check it and try '
          'again.');
    }
    final other = found['uid'] as String;
    final known = _friends.where((f) => f.uid == other).firstOrNull;
    switch (known?.status) {
      case FriendStatus.accepted:
        throw FriendsException('You and ${known!.name} are already friends.');
      case FriendStatus.waiting:
        throw FriendsException("You've already asked ${known!.name}.");
      case FriendStatus.askedMe:
        return accept(known!);
      case null:
    }
    final people = [uid, other]..sort();
    await _db.collection('friendships').doc(people.join('_')).set({
      'people': people,
      'from': uid,
      'status': 'pending',
      'names': {uid: name, other: found['name']},
      'code': code,
    });
  }

  Future<void> accept(Friend friend) => _db
      .collection('friendships')
      .doc(friend.id)
      .update({'status': 'accepted', 'names.$uid': name});

  /// Ends a friendship and deletes the score between them, or takes back or
  /// turns down a request.
  Future<void> remove(Friend friend) async {
    final batch = _db.batch()
      ..delete(_db.collection('friendships').doc(friend.id));
    final duel = duelWith(friend);
    if (duel != null) batch.delete(_duelDoc(duel.id));
    await batch.commit();
  }

  /// What a friend logged in the last [kSharedDays] days.
  Future<Map<DateTime, List<Exercise>>> workoutsOf(Friend friend) async {
    final days = await _db
        .collection('sharedWorkouts')
        .doc(friend.uid)
        .collection('days')
        .get();
    final first = _firstSharedDay();
    final workouts = <DateTime, List<Exercise>>{};
    for (final d in days.docs) {
      final day = DateTime.tryParse(d.id);
      final exercises = readSharedDay(d.data());
      // Their app may not have cleaned up old days yet.
      if (day != null && !day.isBefore(first) && exercises.isNotEmpty) {
        workouts[dayKey(day)] = exercises;
      }
    }
    return workouts;
  }

  // ---- weekly challenges ----------------------------------------------------

  /// Challenges a friend. They start it by spinning the wheel.
  Future<void> challenge(Friend friend) => _duelDoc(friend.id).set(Duel(
        id: friend.id,
        people: [uid, friend.uid]..sort(),
        names: {uid: name!, friend.uid: friend.name},
        spinner: friend.uid,
      ).toMap());

  /// Spins the wheel and starts the week today. The result is saved before
  /// it's shown, so it can't be spun again for a better one. Never the same
  /// goal twice in a row.
  Future<WeeklyGoal> spin(Duel duel, {math.Random? random}) async {
    final goals = [...WeeklyGoal.values]..remove(duel.goal);
    final goal = goals[(random ?? math.Random()).nextInt(goals.length)];
    final now = DateTime.now();
    final start = dayKey(now);
    final end = DateTime(now.year, now.month, now.day + 6);
    final ref = _duelDoc(duel.id);
    // The last scores may have changed a moment ago, so read them again.
    await _db.runTransaction((change) async {
      final doc = await change.get(ref);
      final old = doc.data();
      final last = _readDuel(doc);
      if (old == null || last == null) {
        throw const FriendsException('This challenge is gone.');
      }
      change.update(ref, {
        'spinner': duel.otherThan(uid),
        'round': duel.round + 1,
        'goal': goal.name,
        'target': goal.target,
        'start': dayId(start),
        'end': dayId(end),
        'until': DateTime(now.year, now.month, now.day + 7),
        'scores': {uid: goal.scoreOf(_log(uid) ?? const {}, start, end)},
        'wins': {
          for (final p in duel.people) p: last.winsOf(p, withThisWeek: true),
        },
        'gaveUp': FieldValue.delete(),
        if (last.hasStarted)
          'history': [
            ...(old['history'] as List?) ?? const [],
            {
              for (final key in const ['round', 'goal', 'target', 'end', 'scores'])
                key: old[key],
              'gaveUp': old['gaveUp'] ?? '',
            },
          ],
      });
    });
    return goal;
  }

  /// Ends the week early. The friend wins it and spins next.
  Future<void> giveUp(Duel duel) => _duelDoc(duel.id)
      .update({'gaveUp': uid, 'spinner': duel.otherThan(uid)});

  /// Turns down or takes back a challenge that hasn't started. After that, it
  /// stays until they stop being friends.
  Future<void> cancelDuel(Duel duel) => _duelDoc(duel.id).delete();

  // ---- keeping friends up to date -------------------------------------------

  static DateTime _firstSharedDay() {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - kSharedDays + 1);
  }

  /// Call when the log may have changed. Waits a moment, because changes often
  /// come in a row.
  void logChanged() {
    if (_uid == null || !isOn) return;
    _soon?.cancel();
    _soon = Timer(const Duration(seconds: 1), sync);
  }

  /// Brings the shared workouts and the user's scores up to date. If it fails,
  /// e.g. without internet, the next change or start of the app does it.
  @visibleForTesting
  Future<void> sync() {
    _syncAgain = true;
    return _syncing ??= _syncAll().whenComplete(() => _syncing = null);
  }

  Future<void> _syncAll() async {
    try {
      do {
        _syncAgain = false;
        await _syncOnce();
      } while (_syncAgain);
    } catch (_) {
      _sent = null; // look again next time
    }
  }

  Future<void> _syncOnce() async {
    final me = _uid;
    bool stopped() => _uid != me || !isOn || _turningOff;
    if (me == null || stopped()) return;

    var sent = _sent;
    if (sent == null) {
      final days = await _sharedDays.get();
      if (stopped()) return;
      sent = _sent = {
        for (final d in days.docs) d.id: fingerprint(d.data()),
      };
    }
    final log = _log(me);
    if (log == null) return;

    final first = _firstSharedDay();
    final wanted = {
      for (final MapEntry(key: day, value: exercises) in log.entries)
        if (!day.isBefore(first)) dayId(day): ?sharedDay(exercises),
    };
    final batch = _db.batch();
    var changes = 0;
    final after = {...sent};
    wanted.forEach((id, data) {
      final print = fingerprint(data);
      if (sent![id] == print) return;
      batch.set(_sharedDays.doc(id), data);
      after[id] = print;
      changes++;
    });
    for (final id in sent.keys) {
      if (wanted.containsKey(id)) continue;
      batch.delete(_sharedDays.doc(id));
      after.remove(id);
      changes++;
    }
    if (changes > 0) {
      await batch.commit();
      if (stopped()) return;
      _sent = after;
    }

    final now = DateTime.now();
    for (final d in _duels) {
      // A few days late still counts, for sets logged without internet.
      if (!d.hasStarted || d.gaveUp != null) continue;
      if (daysBetween(d.end!, now) > 3) continue;
      final score = d.goal!.scoreOf(log, d.start!, d.end!);
      if (((d.scores[me] ?? -1) - score).abs() < 0.001) continue;
      await _duelDoc(d.id).update({'scores.$me': score});
      if (stopped()) return;
    }
  }

  /// For "Copy my data". Null if it's off.
  Map<String, dynamic>? export() => !isOn
      ? null
      : {
          'name': name,
          'code': code,
          'friends': [
            for (final f in _friends)
              {'name': f.name, 'status': f.status.name},
          ],
          'challenges': [
            for (final d in _duels)
              {...d.toMap(), 'until': ?d.until?.toIso8601String()},
          ],
        };

  /// Shows this without a server.
  @visibleForTesting
  void show({
    String uid = 'me',
    String? name,
    String? code,
    List<Friend> friends = const [],
    List<Duel> duels = const [],
  }) {
    _uid = uid;
    loaded = true;
    this.name = name;
    this.code = code;
    _friends = friends;
    _duels = duels;
    notifyListeners();
  }
}
