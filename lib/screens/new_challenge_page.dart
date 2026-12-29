import 'package:material_ui/material_ui.dart';

import '../data/friends_store.dart';
import '../models/challenge.dart';
import '../theme.dart';
import '../widgets/add_exercise_sheet.dart';
import '../widgets/challenge_card.dart';
import '../widgets/friend_actions.dart';
import '../widgets/ui.dart';

/// Picks what a new challenge counts, how long it takes and who is in it.
class NewChallengePage extends StatefulWidget {
  const NewChallengePage({super.key, required this.friends});

  final List<Friend> friends;

  @override
  State<NewChallengePage> createState() => _NewChallengePageState();
}

class _NewChallengePageState extends State<NewChallengePage> {
  static const _lengths = {3: '3 days', 7: '1 week', 14: '2 weeks', 30: '30 days'};

  ChallengeMetric _metric = ChallengeMetric.weight;
  String? _exercise;
  int _days = 7;
  late final Set<String> _invited = {
    if (widget.friends.length == 1) widget.friends.single.uid,
  };
  bool _busy = false;

  Future<void> _pickExercise() async {
    final picked = await showAddExerciseSheet(context);
    if (picked == null || !mounted) return;
    if (picked.isTimed) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Cardio has no sets. Choose "Most cardio" instead.')));
      return;
    }
    setState(() => _exercise = picked.name);
  }

  Future<void> _start() async {
    setState(() => _busy = true);
    final ok = await doWithFriends(
      context,
      () => FriendsStore.instance.startChallenge(
        metric: _metric,
        exercise: _metric.canPickExercise ? _exercise : null,
        days: _days,
        friends: [
          for (final f in widget.friends)
            if (_invited.contains(f.uid)) f,
        ],
      ),
    );
    if (!mounted) return;
    if (ok) return Navigator.pop(context);
    setState(() => _busy = false);
  }

  Widget _choice<T>(T value, T current, String label, ValueChanged<T> set,
      {IconData? icon}) {
    final selected = value == current;
    final color = selected ? Colors.black : Colors.white;
    return ChoiceChip(
      avatar: icon == null ? null : Icon(icon, size: 18, color: color),
      label: Text(label),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w600),
      showCheckmark: false,
      selected: selected,
      onSelected: (_) => setState(() => set(value)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = Theme.of(context).textTheme.titleLarge;
    const gap = SizedBox(height: 26);
    return Scaffold(
      appBar: const PageAppBar('New challenge'),
      body: PageBody(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            Text('Who has the...', style: title),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final m in ChallengeMetric.values)
                  _choice(m, _metric, m.label, (v) => _metric = v,
                      icon: challengeIcon(m)),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${_metric.explanation}.'
              '${_metric == ChallengeMetric.weight || _metric == ChallengeMetric.heaviest ? " Body weight isn't counted." : ''}',
              style: const TextStyle(color: kMuted),
            ),
            if (_metric.canPickExercise) ...[
              const SizedBox(height: 14),
              Panel(
                onTap: _pickExercise,
                padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Exercise',
                                style: TextStyle(color: kMuted, fontSize: 13)),
                            Text(_exercise ?? 'All exercises',
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                    if (_exercise == null)
                      const Padding(
                        padding: EdgeInsets.all(12),
                        child: Icon(Icons.chevron_right, color: kMuted),
                      )
                    else
                      IconButton(
                        icon: const Icon(Icons.close, color: kMuted),
                        tooltip: 'Count all exercises',
                        onPressed: () => setState(() => _exercise = null),
                      ),
                  ],
                ),
              ),
            ],
            gap,
            Text('For how long?', style: title),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                for (final MapEntry(key: days, value: label)
                    in _lengths.entries)
                  _choice(days, _days, label, (v) => _days = v),
              ],
            ),
            const SizedBox(height: 6),
            const Text("Starts today, and today's workout counts.",
                style: TextStyle(color: kMuted)),
            gap,
            Text('Who is in?', style: title),
            const SizedBox(height: 6),
            for (final f in widget.friends)
              CheckboxListTile(
                value: _invited.contains(f.uid),
                onChanged: !_invited.contains(f.uid) &&
                        _invited.length >= kMaxChallengeFriends
                    ? null
                    : (on) => setState(() =>
                        on! ? _invited.add(f.uid) : _invited.remove(f.uid)),
                title: Text(f.name,
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                contentPadding: EdgeInsets.zero,
              ),
            const SizedBox(height: 6),
            const Text(
              'They each get an invitation. Everyone in the challenge can see '
              "each other's name and score, even if they aren't friends.",
              style: TextStyle(color: kMuted),
            ),
            const SizedBox(height: 22),
            FilledButton(
              onPressed: _busy || _invited.isEmpty ? null : _start,
              child: Text(_busy ? 'One moment...' : 'Start challenge'),
            ),
          ],
        ),
      ),
    );
  }
}
