import 'dart:async';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import '../models/challenge.dart';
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
const kMaxChallengeFriends = 8;

/// Friends and challenges. All of it is off until the user turns it on.
///
/// Firestore layout (firestore.rules decides who can see and change it):
///   users/{uid}.friends                 -> { name, code }, missing if it's off
///   friendCodes/{code}                  -> { uid, name }
///   friendships/{uidA_uidB}             -> { people, from, status, names, code }
///   sharedWorkouts/{uid}/days/{yyyy-MM-dd} -> { exercises }
///   challenges/{id}                     -> see [Challenge]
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
  StreamSubscription<dynamic>? _challengesSub;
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
  List<Challenge> _challenges = const [];

  bool get isOn => code != null;
  String get uid => _uid ?? '';

  List<Friend> friendsWith(FriendStatus status) =>
      [for (final f in _friends) if (f.status == status) f];

  /// Challenges the user was invited to but hasn't answered.
  List<Challenge> get invitations => [
        for (final c in _challenges)
          if (!c.joined.contains(uid) && !c.isOver(DateTime.now())) c,
      ];

  /// Challenges the user is in. The ones that end first come first, then the
  /// ones that are over, newest first.
  List<Challenge> get challenges {
    final now = DateTime.now();
    final mine = [for (final c in _challenges) if (c.joined.contains(uid)) c];
    return [
      ...mine.where((c) => !c.isOver(now)).toList()
        ..sort((a, b) => a.end.compareTo(b.end)),
      ...mine.where((c) => c.isOver(now)).toList()
        ..sort((a, b) => b.end.compareTo(a.end)),
    ];
  }

  /// Things that wait for an answer, for the number on the tab.
  int get waitingCount =>
      friendsWith(FriendStatus.askedMe).length + invitations.length;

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
    _challengesSub?.cancel();
    _soon?.cancel();
    _friends = const [];
    _challenges = const [];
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
    _challengesSub = _mine('challenges').snapshots().listen((snap) {
      _challenges = [
        for (final d in snap.docs) ?Challenge.fromMap(d.id, d.data()),
      ];
      notifyListeners();
      logChanged();
    }, onError: _loadFailed);
    logChanged();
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

  static String cleanCode(String typed) =>
      typed.toUpperCase().replaceAll(RegExp('[^A-Z0-9]'), '');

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
    for (final c in _challenges) {
      batch.update(_db.collection('challenges').doc(c.id), {'names.$uid': name});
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
      _mine('challenges').get(server),
    ]);
    final [days, friendships, challenges] = results;
    final steps = <void Function(WriteBatch)>[
      for (final d in [...days.docs, ...friendships.docs])
        (b) => b.delete(d.reference),
      for (final d in challenges.docs)
        d.data()['by'] == uid
            ? (b) => b.delete(d.reference)
            : (b) => b.update(d.reference, _leaving),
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

  /// Ends a friendship, or takes back or turns down a request.
  Future<void> remove(Friend friend) =>
      _db.collection('friendships').doc(friend.id).delete();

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

  // ---- challenges -----------------------------------------------------------

  /// Starts a challenge today and invites [friends].
  Future<void> startChallenge({
    required ChallengeMetric metric,
    required int days,
    required List<Friend> friends,
    String? exercise,
  }) async {
    final now = DateTime.now();
    final challenge = Challenge(
      id: '',
      metric: metric,
      exercise: exercise,
      start: dayKey(now),
      end: DateTime(now.year, now.month, now.day + days - 1),
      by: uid,
      people: [uid, for (final f in friends) f.uid],
      joined: [uid],
      names: {uid: name!, for (final f in friends) f.uid: f.name},
      scores: const {},
    );
    await _db.collection('challenges').add({
      ...challenge.toMap(),
      'scores': {uid: challenge.scoreOf(_log(uid) ?? const {})},
    });
  }

  Future<void> join(Challenge challenge) =>
      _db.collection('challenges').doc(challenge.id).update({
        'joined': FieldValue.arrayUnion([uid]),
        'names.$uid': name,
        'scores.$uid': challenge.scoreOf(_log(uid) ?? const {}),
      });

  Map<String, dynamic> get _leaving => {
        'people': FieldValue.arrayRemove([uid]),
        'joined': FieldValue.arrayRemove([uid]),
        'names.$uid': FieldValue.delete(),
        'scores.$uid': FieldValue.delete(),
      };

  /// Leaves a challenge or turns down an invitation. If the user made it, it is
  /// deleted for everyone.
  Future<void> leave(Challenge challenge) {
    final doc = _db.collection('challenges').doc(challenge.id);
    return challenge.by == uid ? doc.delete() : doc.update(_leaving);
  }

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
    for (final c in _challenges) {
      // A few days late still counts, for sets logged without internet.
      if (!c.joined.contains(me) || daysBetween(c.end, now) > 3) continue;
      final score = c.scoreOf(log);
      if (((c.scores[me] ?? -1) - score).abs() < 0.001) continue;
      await _db
          .collection('challenges')
          .doc(c.id)
          .update({'scores.$me': score});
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
          'challenges': [for (final c in _challenges) c.toMap()],
        };

  /// Shows this without a server.
  @visibleForTesting
  void show({
    String uid = 'me',
    String? name,
    String? code,
    List<Friend> friends = const [],
    List<Challenge> challenges = const [],
  }) {
    _uid = uid;
    loaded = true;
    this.name = name;
    this.code = code;
    _friends = friends;
    _challenges = challenges;
    notifyListeners();
  }
}
