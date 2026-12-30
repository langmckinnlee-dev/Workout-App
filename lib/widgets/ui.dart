import 'package:material_ui/material_ui.dart';

import '../theme.dart';

// Small building blocks shared by all the screens.

/// Keeps a page a comfortable width on tablets and computers.
class PageBody extends StatelessWidget {
  const PageBody({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: child,
        ),
      );
}

/// The bar at the top of a page. On wide screens the title is centered, in line
/// with [PageBody].
class PageAppBar extends StatelessWidget implements PreferredSizeWidget {
  const PageAppBar(this.title, {super.key, this.leading, this.actions});

  final String title;

  /// Replaces the back button.
  final Widget? leading;

  /// Buttons on the right.
  final List<Widget>? actions;

  @override
  Size get preferredSize => const Size.fromHeight(68);

  @override
  Widget build(BuildContext context) => AppBar(
        // Smaller rather than cut off, for a long name in the greeting.
        title: FittedBox(fit: BoxFit.scaleDown, child: Text(title)),
        leading: leading,
        titleSpacing: leading == null ? null : 4,
        actions: actions,
        actionsPadding: const EdgeInsets.only(right: 8),
        centerTitle: MediaQuery.widthOf(context) > 700,
      );
}

/// A rounded box that groups related things. Give it [onTap] to make the whole
/// panel a button.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(18),
    this.outline,
  });

  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsets padding;

  /// Draws a line in this color around the panel.
  final Color? outline;

  @override
  Widget build(BuildContext context) => Material(
        color: kSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: outline == null
              ? BorderSide.none
              : BorderSide(color: outline!, width: 3),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// An icon in a softly tinted square.
class IconBadge extends StatelessWidget {
  const IconBadge(this.icon, {super.key, this.color = kBlue, this.size = 44});

  final IconData icon;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon,
            // Dark colors are hard to see on their own tint.
            color: color.computeLuminance() < 0.15 ? asText(color) : color,
            size: size * 0.52),
      );
}

/// A big number with a small label under it.
class BigStat extends StatelessWidget {
  const BigStat(this.value, this.label, {super.key});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
            ),
          ),
          Text(label, style: const TextStyle(color: kMuted)),
        ],
      );
}
