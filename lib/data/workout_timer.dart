import 'package:material_ui/material_ui.dart';

import 'set_drafts.dart';

/// Times one thing at once: either a set, or the rest after it. Starting a set
/// ends the rest, and finishing a set starts the next rest.
///
/// It compares clock times instead of counting ticks, so it stays right while
/// the page is closed or the phone is locked. Like unsaved sets, it is only in
/// memory. Listeners hear about starts and stops, not every second.
class WorkoutTimer extends ChangeNotifier {
  WorkoutTimer({this._now = DateTime.now});

  /// A rest longer than this means the workout ended, so it isn't recorded.
  static const maxRest = Duration(hours: 1);

  final DateTime Function() _now;
  DateTime _startedAt = DateTime(2000);
  bool _resting = false;
  SetDraft? _draft; // the set being timed

  bool get isTimingSet => _draft != null;
  bool get isResting => _resting && elapsed <= maxRest;
  bool isTiming(SetDraft draft) => identical(draft, _draft);

  Duration get elapsed => _now().difference(_startedAt);

  /// Starts timing [draft] and records the rest before it, if there was one.
  void startSet(SetDraft draft) {
    if (isTimingSet) _draft!.setSeconds = elapsed.inSeconds;
    if (isResting) draft.restSeconds = elapsed.inSeconds;
    _change(draft: draft);
  }

  /// Records the time of the current set and starts resting.
  void finishSet() {
    if (!isTimingSet) return;
    _draft!.setSeconds = elapsed.inSeconds;
    _change(resting: true);
  }

  void startRest() => _change(resting: true);

  /// Stops without recording anything.
  void stop() => _change();

  void _change({SetDraft? draft, bool resting = false}) {
    _draft = draft;
    _resting = resting;
    _startedAt = _now();
    notifyListeners();
  }
}
