import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/history.dart';
import '../models/muscle.dart';
import '../models/workout.dart';
import '../theme.dart';
import '../widgets/progress_sheet.dart';
import '../widgets/ui.dart';

/// Every exercise the user has done with its best, newest first. Tap one for
/// its progress chart.
class LiftsPage extends StatefulWidget {
  const LiftsPage({super.key});

  @override
  State<LiftsPage> createState() => _LiftsPageState();
}

class _LiftsPageState extends State<LiftsPage> {
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    return Scaffold(
      appBar: const PageAppBar('Your exercises'),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final all = exercisesDone(store.workouts);
          final words = _search.toLowerCase().split(' ');
          final shown = [
            for (final e in all)
              if (words.every('${e.name} ${e.equipmentName ?? ''}'
                  .toLowerCase()
                  .contains))
                e,
          ];
          return PageBody(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              itemCount: shown.length + 1,
              itemBuilder: (context, i) => i == 0
                  ? _top(all.isEmpty, shown.isEmpty)
                  : _row(context, shown[i - 1]),
            ),
          );
        },
      ),
    );
  }

  Widget _top(bool nothingDone, bool nothingFound) => nothingDone
      ? const Padding(
          padding: EdgeInsets.only(top: 24),
          child: Text('Log a set, and the exercise shows up here.',
              textAlign: TextAlign.center, style: TextStyle(color: kMuted)),
        )
      : Column(
          children: [
            TextField(
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search), hintText: 'Search'),
              onChanged: (v) => setState(() => _search = v.trim()),
            ),
            if (nothingFound)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Text('Nothing found.', style: TextStyle(color: kMuted)),
              ),
          ],
        );

  Widget _row(BuildContext context, Exercise e) {
    final sessions = AppStore.instance.sessionsOf(e);
    final best = AppStore.instance.personalBest(e);
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Panel(
        padding: const EdgeInsets.all(14),
        onTap: () => showProgressSheet(context, e, sessions),
        child: Row(
          children: [
            IconBadge(
              e.isTimed
                  ? Icons.directions_run
                  : e.hold
                      ? Icons.timer_outlined
                      : Icons.show_chart,
              color: e.isTimed
                  ? kCardioColor
                  : areaColor(targetOf(e)?.primary.firstOrNull, orElse: kBlue),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.name,
                      style: const TextStyle(
                          fontSize: 17, fontWeight: FontWeight.w800)),
                  if (best != null && !e.isTimed)
                    Text('Best: ${e.setText(best.weight, best.reps)}'),
                  Text(
                    [
                      ?e.equipmentName,
                      '${sessions.length} time${sessions.length == 1 ? '' : 's'}',
                      shortDate(sessions.last.day),
                    ].join(' · '),
                    style: const TextStyle(color: kMuted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: kMuted),
          ],
        ),
      ),
    );
  }
}
