import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'ui.dart';

/// Asks before something is deleted. True only if the user taps [action].
/// [item] shows what it is about, e.g. a [DeleteItem].
Future<bool> confirmDelete(
  BuildContext context, {
  required String title,
  required String message,
  String action = 'Delete',
  Widget? item,
  IconData icon = Icons.delete_outline,
}) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) {
      Widget button(String label, Color color, Color textColor, bool result) =>
          Expanded(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: textColor,
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
              onPressed: () => Navigator.pop(ctx, result),
              child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
            ),
          );

      return AlertDialog(
        insetPadding: const EdgeInsets.all(24),
        constraints: const BoxConstraints(maxWidth: 380),
        scrollable: true,
        icon: Center(child: IconBadge(icon, color: kRed, size: 56)),
        title: Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (item != null) ...[item, const SizedBox(height: 14)],
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: kMuted, fontSize: 15, height: 1.4),
            ),
          ],
        ),
        actionsPadding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        actions: [
          Row(
            children: [
              button('Cancel', kSurfaceHigh, Colors.white, false),
              const SizedBox(width: 12),
              button(action, kRed, Colors.black, true),
            ],
          ),
        ],
      );
    },
  );
  return ok ?? false;
}

/// The thing that would be deleted, in a red box so it stands out.
class DeleteItem extends StatelessWidget {
  const DeleteItem({
    super.key,
    required this.icon,
    required this.color,
    required this.name,
    required this.details,
  });

  final IconData icon;
  final Color color;
  final String name;
  final String details;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Color.alphaBlend(kRed.withValues(alpha: 0.12), kSurface),
          border: Border.all(color: kRed, width: 2),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          children: [
            IconBadge(icon, color: color, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name,
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 2),
                  Text(details,
                      style: const TextStyle(color: Color(0xFFDDE3EA))),
                ],
              ),
            ),
          ],
        ),
      );
}
