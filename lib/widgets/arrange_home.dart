import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../data/app_store.dart';
import '../models/home_layout.dart';
import '../theme.dart';
import 'ui.dart';

IconData sectionIcon(HomeSection section) => switch (section) {
      HomeSection.workout => Icons.play_arrow_rounded,
      HomeSection.challenges => Icons.casino,
      HomeSection.goal => Icons.local_fire_department,
      HomeSection.week => Icons.bar_chart,
      HomeSection.lifted => Icons.scale,
      HomeSection.water => Icons.water_drop,
      HomeSection.trophies => Icons.emoji_events,
      HomeSection.muscles => Icons.accessibility_new,
    };

/// Moves the sections of Home around. While one is being dragged, [layout] is
/// how it would become. It is saved when the finger lets go.
class HomeArranger extends ChangeNotifier {
  bool _isOpen = false;
  HomeSection? _dragged;
  HomeLayout? _preview;
  bool _overMenu = false;

  /// Where on the dragged card the finger is.
  Alignment _grip = Alignment.center;

  /// Whether [ArrangeHome] is showing.
  bool get isOpen => _isOpen;

  /// The section under the finger.
  HomeSection? get dragged => _dragged;

  /// Whether the finger is on the menu button.
  bool get isOverMenu => _overMenu;

  HomeLayout get layout => _preview ?? AppStore.instance.homeLayout;

  void open() {
    _isOpen = true;
    notifyListeners();
  }

  void close() {
    _isOpen = false;
    notifyListeners();
  }

  void startDrag(HomeSection section) {
    if (_dragged == null) {
      // What the drag started on may be gone when it ends, so that can't be
      // asked to tell.
      GestureBinding.instance.pointerRouter.addGlobalRoute(_onPointer);
    }
    _preview = AppStore.instance.homeLayout;
    _dragged = section;
    open();
  }

  /// Moves the dragged section, see [HomeLayout.move].
  void dragTo(int to) => _show((layout, dragged) => layout.move(dragged, to));

  void dragToMenu() => _show(
      (layout, dragged) =>
          layout.menu.contains(dragged) ? layout : layout.toMenu(dragged),
      overMenu: true);

  void leaveMenu() {
    _overMenu = false;
    notifyListeners();
  }

  void _show(HomeLayout Function(HomeLayout, HomeSection) change,
      {bool overMenu = false}) {
    final dragged = _dragged;
    if (dragged == null) return;
    final changed = change(layout, dragged);
    if (changed == layout && overMenu == _overMenu) return;
    _preview = changed;
    _overMenu = overMenu;
    notifyListeners();
  }

  void _onPointer(PointerEvent event) {
    if (event is! PointerUpEvent && event is! PointerCancelEvent) return;
    GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    final layout = this.layout;
    _dragged = null;
    _preview = null;
    _overMenu = false;
    if (layout != AppStore.instance.homeLayout) {
      AppStore.instance.setHomeLayout(layout);
    }
    notifyListeners();
  }

  @override
  void dispose() {
    if (_dragged != null) {
      GestureBinding.instance.pointerRouter.removeGlobalRoute(_onPointer);
    }
    super.dispose();
  }
}

/// Lets [section] be picked up by holding the [child], or right away with
/// [immediately]. What moves with the finger is always a small card.
class SectionDrag extends StatelessWidget {
  const SectionDrag(this.section,
      {super.key,
      required this.arranger,
      required this.child,
      this.delay = kLongPressTimeout,
      this.immediately = false,
      this.onStart});

  final HomeSection section;
  final HomeArranger arranger;
  final Widget child;
  final Duration delay;
  final bool immediately;
  final VoidCallback? onStart;

  void _start() {
    arranger.startDrag(section);
    onStart?.call();
  }

  @override
  Widget build(BuildContext context) {
    final screen = MediaQuery.widthOf(context);
    final size = Size(math.min(screen, 640) - 32, _cardHeight(context));
    final feedback = ListenableBuilder(
      listenable: arranger,
      // Smaller on the menu button, which it would hide otherwise.
      builder: (_, card) => AnimatedScale(
        scale: arranger.isOverMenu ? 0.3 : 1.03,
        alignment: arranger._grip,
        duration: const Duration(milliseconds: 150),
        child: card,
      ),
      child: SizedBox.fromSize(size: size, child: _Card(section, lifted: true)),
    );
    // Straight above where the cards are, with the finger in the middle.
    Offset anchor(Object _, BuildContext _, Offset finger) {
      final x = finger.dx - (screen - size.width) / 2;
      arranger._grip = Alignment(x / size.width * 2 - 1, 0);
      return Offset(x, size.height / 2);
    }

    return immediately
        ? Draggable(
            data: section,
            feedback: feedback,
            dragAnchorStrategy: anchor,
            onDragStarted: _start,
            child: child,
          )
        : LongPressDraggable(
            data: section,
            delay: delay,
            feedback: feedback,
            dragAnchorStrategy: anchor,
            onDragStarted: _start,
            child: child,
          );
  }
}

double _cardHeight(BuildContext context) =>
    math.max(54, MediaQuery.textScalerOf(context).scale(17) * 1.4 + 16);

/// All sections as small cards, first those on Home and then those in the menu.
class ArrangeHome extends StatefulWidget {
  const ArrangeHome(this.arranger, {super.key});

  final HomeArranger arranger;

  @override
  State<ArrangeHome> createState() => _ArrangeHomeState();
}

class _ArrangeHomeState extends State<ArrangeHome> {
  static const _gap = 8.0;

  final _list = GlobalKey();
  Offset? _finger;
  EdgeDraggingAutoScroller? _scroller;

  HomeArranger get _arranger => widget.arranger;

  @override
  void initState() {
    super.initState();
    _arranger.addListener(_changed);
  }

  void _changed() {
    if (_arranger.dragged != null) return;
    _scroller?.stopAutoScroll();
    _finger = null;
  }

  @override
  void dispose() {
    _arranger.removeListener(_changed);
    _scroller?.stopAutoScroll();
    super.dispose();
  }

  /// How high one of [HomeLayout.all] is, with the space below it.
  double _heightOf(HomeSection? section) => section == null
      ? MediaQuery.textScalerOf(context).scale(38) * 1.4 + 26
      : _cardHeight(context) + _gap;

  /// Makes room where the card is held. [topLeft] is its corner on the screen.
  void _onMove(Offset topLeft) {
    _finger = topLeft;
    _makeRoom();
    if (_list.currentContext case final list?) {
      _scroller ??= EdgeDraggingAutoScroller(Scrollable.of(list),
          velocityScalar: 20, onScrollViewScrolled: _makeRoom);
      _scroller!.startAutoScrollIfNecessary(
          topLeft & Size(1, _cardHeight(context)));
    }
  }

  void _makeRoom() {
    final box = _list.currentContext?.findRenderObject() as RenderBox?;
    final finger = _finger;
    if (box == null || finger == null) return;
    final y = box.globalToLocal(finger).dy;
    var to = 0, top = 0.0;
    for (final section in _arranger.layout.all) {
      if (section == _arranger.dragged) continue;
      final height = _heightOf(section);
      if (y < top + height / 2) break;
      top += height;
      to++;
    }
    _arranger.dragTo(to);
  }

  @override
  Widget build(BuildContext context) => Material(
        color: kBackground,
        child: GestureDetector(
          // So that a swipe doesn't change to another tab.
          onHorizontalDragStart: (_) {},
          child: DragTarget<HomeSection>(
            onMove: (card) => _onMove(card.offset),
            builder: (context, _, _) => PageBody(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                child: ListenableBuilder(
                  listenable:
                      Listenable.merge([_arranger, AppStore.instance]),
                  builder: (context, _) => _cards(_arranger.layout),
                ),
              ),
            ),
          ),
        ),
      );

  Widget _cards(HomeLayout layout) {
    var top = 0.0;
    final cards = <Widget>[];
    for (final (i, section) in layout.all.indexed) {
      final height = _heightOf(section);
      cards.add(AnimatedPositioned(
        key: ValueKey(section),
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        left: 0,
        right: 0,
        top: top,
        height: section == null ? height : height - _gap,
        child: section == null
            ? _MenuTitle(isEmpty: layout.menu.isEmpty)
            : _card(layout, section, i),
      ));
      top += height;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Drag the sections into the order you like, or down into the menu.',
          style: TextStyle(color: kMuted),
        ),
        const SizedBox(height: 12),
        SizedBox(
          key: _list,
          height: top,
          child: Stack(children: _paintOrder(cards)),
        ),
      ],
    );
  }

  /// Always the same order, because only where they are should change.
  List<Widget> _paintOrder(List<Widget> cards) => cards
    ..sort((a, b) => _number(a.key).compareTo(_number(b.key)));

  static int _number(Key? key) =>
      (key! as ValueKey<HomeSection?>).value?.index ?? -1;

  Widget _card(HomeLayout layout, HomeSection section, int i) {
    if (section == _arranger.dragged) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: kBlue.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: kBlue, width: 2),
        ),
      );
    }
    final store = AppStore.instance;
    final onHome = layout.home.contains(section);
    void move(int to) => store.setHomeLayout(layout.move(section, to));
    return Semantics(
      container: true,
      customSemanticsActions: {
        if (i > 0)
          const CustomSemanticsAction(label: 'Move up'): () => move(i - 1),
        if (i < layout.all.length - 1)
          const CustomSemanticsAction(label: 'Move down'): () => move(i + 1),
      },
      child: SectionDrag(
        section,
        arranger: _arranger,
        // Shorter than usual, but long enough to still scroll.
        delay: const Duration(milliseconds: 180),
        child: _Card(
          section,
          button: IconButton(
            icon: Icon(onHome ? Icons.remove_circle : Icons.add_circle,
                color: onHome ? kRed : kGreen),
            tooltip: onHome
                ? 'Move ${section.title} to the menu'
                : 'Put ${section.title} on Home',
            onPressed: () => store.setHomeLayout(
                onHome ? layout.toMenu(section) : layout.toHome(section)),
          ),
          handle: SectionDrag(
            section,
            arranger: _arranger,
            immediately: true,
            child: const _Handle(),
          ),
        ),
      ),
    );
  }
}

class _MenuTitle extends StatelessWidget {
  const _MenuTitle({required this.isEmpty});

  final bool isEmpty;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('In the menu',
                maxLines: 1, style: Theme.of(context).textTheme.titleLarge),
            Text(
              isEmpty
                  ? 'Drag something here to take it off Home.'
                  : 'The button at the top left opens it.',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: kMuted),
            ),
          ],
        ),
      );
}

class _Handle extends StatelessWidget {
  const _Handle();

  @override
  Widget build(BuildContext context) => const MouseRegion(
        cursor: SystemMouseCursors.grab,
        child: ColoredBox(
          color: Colors.transparent, // so that all of it can be touched
          child: SizedBox(
            width: 48,
            height: double.infinity,
            child: Icon(Icons.drag_handle, color: kMuted),
          ),
        ),
      );
}

class _Card extends StatelessWidget {
  const _Card(this.section,
      {this.button, this.handle = const _Handle(), this.lifted = false});

  final HomeSection section;
  final Widget? button;
  final Widget handle;

  /// Whether it is in the air, following the finger.
  final bool lifted;

  @override
  Widget build(BuildContext context) => Material(
        color: lifted ? kSurfaceHigh : kSurface,
        elevation: lifted ? 10 : 0,
        borderRadius: BorderRadius.circular(16),
        child: Row(
          children: [
            const SizedBox(width: 12),
            IconBadge(sectionIcon(section), size: 34),
            const SizedBox(width: 12),
            Expanded(
              child: Text(section.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            ?button,
            handle,
          ],
        ),
      );
}

/// The menu at the top left, with the sections that aren't on Home. It has to be
/// the drawer of a Scaffold: closing a page or a dialog would end the drag of a
/// section that is being pulled out of it.
class HomeMenu extends StatelessWidget {
  const HomeMenu({super.key, required this.arranger, required this.onOpen});

  final HomeArranger arranger;
  final ValueChanged<HomeSection> onOpen;

  @override
  Widget build(BuildContext context) {
    void close() => Scaffold.of(context).closeDrawer();
    return Drawer(
      backgroundColor: kSurface,
      child: SafeArea(
        child: ListenableBuilder(
          listenable: AppStore.instance,
          builder: (context, _) {
            final sections = AppStore.instance.homeLayout.menu;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 8, 24),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Menu',
                          style: Theme.of(context).textTheme.headlineMedium),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      tooltip: 'Close',
                      onPressed: close,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                if (sections.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(right: 8),
                    child: Text(
                      'Sections that you take off Home will be here. Hold one '
                      'on Home to pick it up.',
                      style: TextStyle(color: kMuted),
                    ),
                  ),
                for (final section in sections)
                  SectionDrag(
                    section,
                    key: ValueKey(section),
                    arranger: arranger,
                    onStart: close,
                    child: _MenuRow(
                      icon: sectionIcon(section),
                      title: section.title,
                      onTap: () {
                        close();
                        onOpen(section);
                      },
                    ),
                  ),
                const Padding(
                  padding: EdgeInsets.fromLTRB(0, 12, 8, 12),
                  child: Divider(),
                ),
                _MenuRow(
                  icon: Icons.swap_vert,
                  title: 'Arrange Home',
                  color: kOrange,
                  onTap: () {
                    close();
                    arranger.open();
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow(
      {required this.icon,
      required this.title,
      required this.onTap,
      this.color = kBlue});

  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final Color color;

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        leading: IconBadge(icon, color: color, size: 40),
        title: Text(title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        onTap: onTap,
      );
}
