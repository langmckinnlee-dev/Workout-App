import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../theme.dart';

/// Shown while the workouts are on their way. It looks like the page in
/// web/index.html that shows before the app itself has started.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final problem = AppStore.instance.loadProblem;
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                children: [
                  Container(
                    width: 76,
                    height: 76,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(24),
                      gradient: const LinearGradient(colors: [kBlue, kGreen]),
                    ),
                    child: Icon(
                        problem ? Icons.cloud_off : Icons.fitness_center,
                        size: 42,
                        color: Colors.black),
                  ),
                  const SizedBox(height: 24),
                  const SizedBox(
                    width: 120,
                    child: LinearProgressIndicator(
                      minHeight: 4,
                      borderRadius: BorderRadius.all(Radius.circular(2)),
                      backgroundColor: kSurfaceHigh,
                      semanticsLabel: 'Loading',
                    ),
                  ),
                  if (problem) ...[
                    const SizedBox(height: 20),
                    const Text(
                      "Your workouts can't be reached right now. Check your "
                      "internet connection. They'll show up here by "
                      'themselves.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: kMuted, fontSize: 16),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
}
