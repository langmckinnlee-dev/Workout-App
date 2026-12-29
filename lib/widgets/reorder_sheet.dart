import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../theme.dart';

/// Slides up the exercises of [day] to drag into another order.
Future<void> showReorderSheet(BuildContext context, DateTime day) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      constraints: const BoxConstraints(maxWidth: 640),
      builder: (_) => _ReorderSheet(day),
    );

class _ReorderSheet extends StatelessWidget {
  const _ReorderSheet(this.day);

  final DateTime day;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final exercises = AppStore.instance.exercisesFor(day);
          return ConstrainedBox(
            constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.88),
            child: ReorderableListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
              buildDefaultDragHandles: false,
              header: Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Change the order',
                        style: Theme.of(context).textTheme.headlineMedium),
                    const Text('Drag an exercise up or down.',
                        style: TextStyle(color: kMuted)),
                  ],
                ),
              ),
              itemCount: exercises.length,
              onReorderItem: (from, to) =>
                  AppStore.instance.moveExercise(day, exercises[from].id, to),
              itemBuilder: (context, i) => ReorderableDragStartListener(
                key: ValueKey(exercises[i].id),
                index: i,
                child: Container(
                  margin: const EdgeInsets.only(top: 8),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kSurfaceHigh,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(exercises[i].name,
                            style: const TextStyle(
                                fontSize: 17, fontWeight: FontWeight.w700)),
                      ),
                      const Icon(Icons.drag_handle, color: kMuted),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      );
}
