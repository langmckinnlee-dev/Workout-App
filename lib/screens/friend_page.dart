import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../data/friends_store.dart';
import '../models/challenge.dart';
import '../models/history.dart';
import '../models/shared_workout.dart';
import '../models/workout.dart';
import '../models/workout_summary.dart';
import '../theme.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/friend_actions.dart';
import '../widgets/ui.dart';

/// A friend's last workouts, next to the user's own week.
class FriendPage extends StatefulWidget {
  const FriendPage({super.key, required this.friend, this.load});

  final Friend friend;

  /// Gets their workouts. Left out, they come from the server.
  final Future<Map<DateTime, List<Exercise>>> Function()? load;

  @override
  State<FriendPage> createState() => _FriendPageState();
}

class _FriendPageState extends State<FriendPage> {
  late Future<Map<DateTime, List<Exercise>>> _workouts = _load();

  Future<Map<DateTime, List<Exercise>>> _load() =>
      widget.load?.call() ?? FriendsStore.instance.workoutsOf(widget.friend);

  Future<void> _remove() async {
    final name = widget.friend.name;
    final ok = await confirmDelete(
      context,
      title: 'Remove $name?',
      message: "You won't see each other's workouts anymore. Challenges you "
          'are both in keep going.',
      action: 'Remove',
    );
    if (!ok || !mounted) return;
    if (await doWithFriends(
            context, () => FriendsStore.instance.remove(widget.friend)) &&
        mounted) {
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: PageAppBar(widget.friend.name, actions: [
          IconButton(
            icon: const Icon(Icons.person_remove_outlined, color: kMuted),
            tooltip: 'Remove friend',
            onPressed: _remove,
          ),
        ]),
        body: PageBody(
          child: FutureBuilder(
            future: _workouts,
            builder: (context, snapshot) {
              if (snapshot.hasError) return _failed();
              final workouts = snapshot.data;
              if (workouts == null) {
                return const Center(child: CircularProgressIndicator());
              }
              final days = workouts.keys.toList()
                ..sort((a, b) => b.compareTo(a));
              return ListView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                children: [
                  _week(workouts),
                  const SizedBox(height: 22),
                  Text('Last $kSharedDays days',
                      style: Theme.of(context).textTheme.titleLarge),
                  if (days.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 10),
                      child: Text('No workouts yet.',
                          style: TextStyle(color: kMuted)),
                    ),
                  for (final day in days) ...[
                    const SizedBox(height: 12),
                    _day(day, workouts[day]!),
                  ],
                ],
              );
            },
          ),
        ),
      );

  Widget _failed() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                "Their workouts couldn't be loaded. Check your internet "
                'connection. They may also have removed you as a friend.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => setState(() {
                  _workouts = _load();
                }),
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );

  /// Both people's last 7 days, side by side.
  Widget _week(Map<DateTime, List<Exercise>> theirs) {
    final now = DateTime.now();
    final first = DateTime(now.year, now.month, now.day - 6);
    List<List<Exercise>> lastWeek(Map<DateTime, List<Exercise>> workouts) => [
          for (final MapEntry(key: day, value: exercises) in workouts.entries)
            if (!day.isBefore(first) && exercises.any((e) => e.isDone))
              exercises,
        ];
    final mine = lastWeek(AppStore.instance.workouts);
    final other = lastWeek(theirs);

    Widget row(String label, String Function(List<List<Exercise>>) value) =>
        MergeSemantics(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Row(
              children: [
                Expanded(
                    child: Text(label, style: const TextStyle(color: kMuted))),
                for (final days in [mine, other])
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(value(days),
                          style: const TextStyle(
                              fontSize: 17, fontWeight: FontWeight.w800)),
                    ),
                  ),
              ],
            ),
          ),
        );
    Iterable<Exercise> all(List<List<Exercise>> days) => days.expand((d) => d);
    final cardio = cardioSeconds(all(mine)) + cardioSeconds(all(other)) > 0;

    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('Last 7 days',
                    style: Theme.of(context).textTheme.titleMedium),
              ),
              for (final (name, color) in [
                ('You', kBlue),
                (widget.friend.name, Colors.white),
              ])
                Expanded(
                  child: Text(name,
                      textAlign: TextAlign.right,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(color: color, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
          row('Workouts', (d) => '${d.length}'),
          row('Sets', (d) => '${finishedSets(all(d))}'),
          row('Weight', (d) => '${formatNumber(liftedWeight(all(d)))} lb'),
          if (cardio)
            row('Cardio', (d) => formatMinutes(cardioSeconds(all(d)))),
          const SizedBox(height: 12),
          const Text("Body weight isn't counted.",
              style: TextStyle(color: kMuted, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _day(DateTime day, List<Exercise> exercises) {
    final types = workoutTypes(exercises);
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 14,
                height: 14,
                decoration: BoxDecoration(
                    color: typeColor(types.first), shape: BoxShape.circle),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(typeLabel(types),
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              Text(shortDate(day), style: const TextStyle(color: kMuted)),
            ],
          ),
          for (final e in exercises) ...[
            const SizedBox(height: 12),
            Text(
              [e.name, ?e.equipmentName].join(' · '),
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
            ),
            Text(setsText(e, e.sets), style: const TextStyle(color: kMuted)),
          ],
        ],
      ),
    );
  }
}
