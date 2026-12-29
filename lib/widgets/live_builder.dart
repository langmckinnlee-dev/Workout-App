import 'package:material_ui/material_ui.dart';

/// Tells the [LiveBuilder]s of a tab whether it's on screen.
class LiveScope extends InheritedWidget {
  const LiveScope({super.key, required this.live, required super.child});

  final ValueNotifier<bool> live;

  @override
  bool updateShouldNotify(LiveScope old) => live != old.live;
}

/// A [ListenableBuilder] that doesn't work while its tab is hidden. If something
/// changed in the meantime, it catches up when the tab comes back.
class LiveBuilder extends StatefulWidget {
  const LiveBuilder({super.key, required this.listenable, required this.builder});

  final Listenable listenable;
  final WidgetBuilder builder;

  @override
  State<LiveBuilder> createState() => _LiveBuilderState();
}

class _LiveBuilderState extends State<LiveBuilder> {
  ValueNotifier<bool>? _live; // null outside of the tabs
  bool _behind = false;

  void _changed() {
    if (_live?.value ?? true) {
      setState(() {});
    } else {
      _behind = true;
    }
  }

  void _liveChanged() {
    if (_behind && _live!.value) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    widget.listenable.addListener(_changed);
  }

  @override
  void didUpdateWidget(LiveBuilder old) {
    super.didUpdateWidget(old);
    if (widget.listenable == old.listenable) return;
    old.listenable.removeListener(_changed);
    widget.listenable.addListener(_changed);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final live =
        context.dependOnInheritedWidgetOfExactType<LiveScope>()?.live;
    if (live == _live) return;
    _live?.removeListener(_liveChanged);
    _live = live?..addListener(_liveChanged);
  }

  @override
  void dispose() {
    widget.listenable.removeListener(_changed);
    _live?.removeListener(_liveChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _behind = false;
    return widget.builder(context);
  }
}
