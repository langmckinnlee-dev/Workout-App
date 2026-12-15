import 'package:flutter_application_1/data/app_store.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

class WaterPage extends StatelessWidget {
  const WaterPage({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppStore.instance;
    final today = DateTime.now();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Water',
            style: TextStyle(color: kBlue, fontWeight: FontWeight.bold)),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final glasses = store.waterFor(today);
          final progress = (glasses / store.waterGoal).clamp(0.0, 1.0);

          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 180,
                    height: 180,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CircularProgressIndicator(
                          value: progress,
                          strokeWidth: 12,
                          color: kBlue,
                          backgroundColor: Colors.white12,
                        ),
                        Center(
                          child: Text(
                            '$glasses / ${store.waterGoal}',
                            style: Theme.of(context)
                                .textTheme
                                .headlineMedium
                                ?.copyWith(color: kGreen),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text('glasses today',
                      style: TextStyle(color: Colors.white54)),
                  const SizedBox(height: 32),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton.outlined(
                        iconSize: 32,
                        onPressed: () => store.addWater(today, -1),
                        icon: const Icon(Icons.remove),
                      ),
                      const SizedBox(width: 24),
                      IconButton.filled(
                        iconSize: 32,
                        style: IconButton.styleFrom(
                          backgroundColor: kBlue,
                          foregroundColor: Colors.black,
                        ),
                        onPressed: () => store.addWater(today, 1),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
