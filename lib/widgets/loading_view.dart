import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../legal/legal_text.dart' show kContactEmail;
import '../theme.dart';

/// Shown while the workouts are on their way. It looks like the page in
/// web/index.html that shows before the app itself has started.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key});

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: AppStore.instance,
        builder: (context, _) {
          final store = AppStore.instance;
          final (icon, problem) = store.unreadable
              ? (
                  Icons.error_outline,
                  "Some of your workouts couldn't be read, so nothing is shown "
                      'to keep them safe. Close the app and open it again. If '
                      'that doesn\'t help, email $kContactEmail.',
                )
              : store.loadProblem
                  ? (
                      Icons.cloud_off,
                      "Your workouts can't be reached right now. Check your "
                          "internet connection. They'll show up here by "
                          'themselves.',
                    )
                  : (Icons.fitness_center, null);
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
                    child: Icon(icon, size: 42, color: Colors.black),
                  ),
                  if (!store.unreadable) ...[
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
                  ],
                  if (problem != null) ...[
                    const SizedBox(height: 20),
                    Text(
                      problem,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: kMuted, fontSize: 16),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      );
}
