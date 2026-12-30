import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';

/// Cards that lie on top of each other, like those of a rotary file. Swiping up
/// rolls the next one over the open one, which sinks to the back.
///
/// A card that is longer than the screen scrolls to its end first. All of it is
/// one long scroll view, so a single swipe can do both.
class CardWheel extends StatefulWidget {
  const CardWheel({super.key, required this.cards, required this.footer});

  /// They need a key. A card that is added at the end is opened.
  final List<Widget> cards;

  /// Shown below the last card.
  final Widget footer;

  @override
  State<CardWheel> createState() => _CardWheelState();
}

class _CardWheelState extends State<CardWheel> {
  final _scroll = ScrollController();
  final _places = _Places();

  /// The card on top.
  final _open = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_findOpen);
  }

  void _findOpen() {
    if (_places.count == 0) return;
    final (card, rolled) = _places.at(_scroll.position.pixels);
    _open.value = rolled < 0.5 ? card : card + 1;
  }

  @override
  void didUpdateWidget(CardWheel old) {
    super.didUpdateWidget(old);
    final added = widget.cards.length > old.cards.length &&
        old.cards.isNotEmpty &&
        widget.cards.last.key != old.cards.last.key;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      _findOpen(); // another one may be on top after deleting one
      if (added) _roll(widget.cards.length - 1);
    });
  }

  void _roll(int card) => _scroll.animateTo(_places.tops[card],
      duration: const Duration(milliseconds: 350), curve: Curves.easeOutCubic);

  /// A mouse wheel rolls whole cards too. Otherwise it would stop halfway.
  void _onSignal(PointerSignalEvent event) {
    if (event is! PointerScrollEvent || _places.count < 2) return;
    final by = event.scrollDelta.dy;
    if (by == 0) return;
    GestureBinding.instance.pointerSignalResolver.register(event, (_) {
      if (_scroll.position.isScrollingNotifier.value) return;
      final at = _scroll.position.pixels;
      final (card, _) = _places.at(at);
      final top = _places.tops[card], end = _places.endOf(card);
      if (by > 0 ? at < end - 1 : at > top + 1) {
        _scroll.position.pointerScroll((at + by).clamp(top, end) - at);
      } else if (by > 0 && card < _places.count - 1) {
        _roll(card + 1);
      } else if (by < 0 && card > 0) {
        _roll(card - 1);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _open.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          controller: _scroll,
          physics: _WheelPhysics(_places),
          child: Listener(
            onPointerSignal: _onSignal,
            child: Builder(
              builder: (context) => _Wheel(
                position: Scrollable.of(context).position,
                height: box.maxHeight,
                places: _places,
                children: [
                  for (final (i, card) in widget.cards.indexed)
                    RepaintBoundary(
                      key: card.key,
                      child: ValueListenableBuilder(
                        valueListenable: _open,
                        // Of the next card only the title shows. Tapping that
                        // opens it, and can't delete anything.
                        builder: (context, open, child) => GestureDetector(
                          onTap: i > open ? () => _roll(i) : null,
                          child: AbsorbPointer(
                              absorbing: i > open, child: child),
                        ),
                        child: card,
                      ),
                    ),
                  widget.footer,
                ],
              ),
            ),
          ),
        ),
      );
}

/// Where the cards are in the scroll view.
class _Places {
  /// Where each card starts, and where the last one ends.
  List<double> tops = const [0];

  /// How far it is to roll from the end of a card to the next one.
  double step = 1;

  /// How far it can be scrolled.
  double max = 0;

  int get count => tops.length - 1;

  /// How far [card] can be scrolled before the next one comes.
  double endOf(int card) => card == count - 1
      ? math.max(max, tops[card])
      : math.max(tops[card], tops[card + 1] - step);

  /// The card that is open at [pixels], and how far the next one has rolled
  /// over it, from 0 to 1.
  (int, double) at(double pixels) {
    for (var i = 0; i < count - 1; i++) {
      if (pixels >= tops[i + 1]) continue;
      return (i, ((pixels - endOf(i)) / step).clamp(0.0, 1.0));
    }
    return (count - 1, 0);
  }
}

/// Always stops with one card open.
class _WheelPhysics extends ScrollPhysics {
  const _WheelPhysics(this.places, {super.parent});

  final _Places places;

  @override
  _WheelPhysics applyTo(ScrollPhysics? ancestor) =>
      _WheelPhysics(places, parent: buildParent(ancestor));

  /// Quick, because nothing can be tapped until it has stopped.
  @override
  SpringDescription get spring => SpringDescription.withDampingRatio(
      mass: 0.5, stiffness: 220, ratio: 1);

  @override
  Simulation? createBallisticSimulation(
      ScrollMetrics position, double velocity) {
    final x = position.pixels;
    if (places.count < 2 ||
        x < position.minScrollExtent ||
        x > position.maxScrollExtent) {
      return super.createBallisticSimulation(position, velocity);
    }
    final (card, rolled) = places.at(x);
    final last = places.count - 1;
    // Only a really fast swipe rolls past several.
    final steps = velocity.abs() < 4500 ? 1 : (velocity.abs() < 6500 ? 2 : 3);
    double next() => places.tops[math.min(card + steps, last)];
    double back(int steps) => places.endOf(math.max(card - steps, 0));

    final double target;
    if (rolled > 0) {
      target = velocity > 50
          ? next()
          : velocity < -50
              ? back(steps - 1)
              : rolled < 0.5
                  ? places.endOf(card)
                  : places.tops[card + 1];
    } else {
      final top = places.tops[card], end = places.endOf(card);
      final to = velocity.abs() < 50
          ? x
          : FrictionSimulation(0.135, x, velocity).finalX;
      if (to >= top && to <= end) {
        return super.createBallisticSimulation(position, velocity);
      }
      // A long card stops at its end first.
      target = velocity > 0
          ? (end - x > 1 ? end : next())
          : (x - top > 1 ? top : back(steps));
    }
    final to = target.clamp(position.minScrollExtent, position.maxScrollExtent);
    if (to == x) return null;
    return ScrollSpringSimulation(spring, x, to, velocity,
        tolerance: toleranceFor(position));
  }
}

class _Wheel extends MultiChildRenderObjectWidget {
  const _Wheel(
      {required this.position,
      required this.height,
      required this.places,
      required super.children});

  final ScrollPosition position;
  final double height;
  final _Places places;

  @override
  _RenderWheel createRenderObject(BuildContext context) =>
      _RenderWheel(position, height, places);

  @override
  void updateRenderObject(BuildContext context, _RenderWheel wheel) => wheel
    ..position = position
    ..height = height;
}

class _WheelParentData extends ContainerBoxParentData<RenderBox> {}

/// Lays the cards out below each other, each at least as high as the screen. It
/// only paints them on top of each other, depending on how far it is scrolled.
class _RenderWheel extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _WheelParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _WheelParentData> {
  _RenderWheel(this.position, this._height, this.places);

  ScrollPosition position;
  final _Places places;

  double _height;
  set height(double value) {
    if (value == _height) return;
    _height = value;
    markNeedsLayout();
  }

  /// Above the open card, where the ones behind it stick out.
  static const _behind = 12.0;

  /// How much of the next card shows at the bottom.
  double get _peek => _height < 420 ? 0 : 90;

  static const _radius = Radius.circular(22);
  static const _side = 16.0; // the empty space next to a card

  List<RenderBox> _cards = const [];

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _WheelParentData) {
      child.parentData = _WheelParentData();
    }
  }

  @override
  void performLayout() {
    final width = constraints.maxWidth;
    final wide = BoxConstraints.tightFor(width: width);
    final footer = lastChild!..layout(wide, parentUsesSize: true);
    final cards = getChildrenAsList()..removeLast();

    // What is open now has to stay where it is, also when the keyboard makes
    // the screen smaller or a card before it goes away.
    final before = _cards;
    final pixels = position.hasPixels ? position.pixels : 0.0;
    var open = 0, rolled = 0.0, inside = 0.0;
    if (before.isNotEmpty) {
      (open, rolled) = places.at(pixels);
      inside = pixels - places.tops[open];
      final still = cards.indexOf(before[open]);
      if (still >= 0) open = still;
    }

    final step = math.max(120.0, _height - _peek);
    var top = 0.0;
    final tops = [top];
    for (final (i, card) in cards.indexed) {
      final least = cards.length == 1
          ? 0.0
          : i == cards.length - 1
              ? _height - footer.size.height
              : step;
      card.layout(wide.copyWith(minHeight: math.max(0, least - _behind)),
          parentUsesSize: true);
      (card.parentData! as _WheelParentData).offset = Offset(0, top + _behind);
      tops.add(top += card.size.height + _behind);
    }
    (footer.parentData! as _WheelParentData).offset = Offset(0, top);
    size = constraints.constrain(Size(width, top + footer.size.height));
    places
      ..tops = tops
      ..step = step
      ..max = math.max(0, size.height - _height);
    _cards = cards;

    if (before.isEmpty || cards.isEmpty) return;
    open = math.min(open, cards.length - 1);
    final end = places.endOf(open);
    final to = pixels < 0
        ? pixels
        : rolled > 0
            ? end + rolled * step
            : (places.tops[open] + inside).clamp(places.tops[open], end);
    if (to != pixels) position.correctBy(to - pixels);
  }

  Offset _offsetOf(RenderBox child) =>
      (child.parentData! as _WheelParentData).offset;

  /// How many cards lie on top of card [i], or below zero how many it is from
  /// being open. In between while rolling.
  double _depthOf(int i) {
    final (open, rolled) = places.at(position.pixels);
    return open + rolled - i;
  }

  /// Where the top of card [i] is on the screen.
  double _topOf(int i) {
    final depth = _depthOf(i);
    if (depth <= -1) {
      // The title of the next one always shows, and an edge of the one after.
      final next = _behind + places.step;
      return next + (_height - 9 - next) * math.min(-depth - 1, 1);
    }
    if (depth <= 0) return _offsetOf(_cards[i]).dy - position.pixels;
    // From the end of the card to an edge at the top.
    final end = places.tops[i] - places.endOf(i) + _behind;
    return depth <= 1
        ? end + (_behind / 2 - end) * depth * depth * depth
        : _behind / 2 * (2 - math.min(depth, 2));
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    if (_cards.isEmpty) return;
    context.paintChild(lastChild!, offset + _offsetOf(lastChild!));
    if (_cards.length == 1) {
      return context.paintChild(_cards.single, offset + _offsetOf(_cards.single));
    }
    final (open, _) = places.at(position.pixels);
    final screen = offset.translate(0, position.pixels); // its top left
    final last = math.min(_cards.length - 1, open + 2);
    for (var i = math.max(0, open - 2); i <= last; i++) {
      final depth = _depthOf(i), top = _topOf(i);
      if (depth >= 2.5 || top >= _height) continue;
      // The one on top of it hides the rest.
      final bottom = i == _cards.length - 1 || depth <= -1
          ? _height
          : math.max(_topOf(i + 1), _behind) + _radius.y;
      if (depth == 0) {
        _paintCard(context, screen, i, top, bottom);
      } else {
        _paintCard(context, screen, i, top, bottom,
            narrower: 7 * math.min(depth.abs(), 2),
            dim: depth > 0 ? math.min(0.7, 0.4 * depth) : 0);
      }
    }
  }

  /// Paints it as far as [bottom]. The edges are cut off to make it [narrower]:
  /// drawing the text in another size for every frame is too slow on phones.
  void _paintCard(PaintingContext context, Offset screen, int i, double top,
      double bottom,
      {double narrower = 0, double dim = 0}) {
    final card = _cards[i];
    final box = RRect.fromLTRBR(_side + narrower, top,
        size.width - _side - narrower, top + card.size.height - 14, _radius);
    final canvas = context.canvas;
    // A soft edge, so that it stands out from the one below.
    for (final (width, alpha) in const [(14.0, 0.12), (8.0, 0.16)]) {
      canvas.drawRRect(
          box.shift(screen).inflate(width / 2),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = width
            ..color = Colors.black.withValues(alpha: alpha));
    }
    void paint(PaintingContext context, Offset screen) {
      context.paintChild(card, screen.translate(0, top));
      final shown = box.shift(screen);
      context.canvas.drawRRect(
          shown.deflate(0.5),
          Paint()
            ..style = PaintingStyle.stroke
            ..color = kLine);
      if (dim > 0) {
        context.canvas.drawRRect(
            shown, Paint()..color = kBackground.withValues(alpha: dim));
      }
    }

    context.pushClipRect(
      needsCompositing,
      screen,
      Rect.fromLTRB(0, 0, size.width, bottom),
      narrower == 0
          ? paint
          : (context, screen) => context.pushClipRRect(
              needsCompositing, screen, box.outerRect, box, paint),
    );
  }

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) {
    // Where they are painted. The ones behind the open card can't be touched.
    final pixels = this.position.pixels;
    final open = _cards.isEmpty ? 0 : places.at(pixels).$1;
    final last = math.min(_cards.length - 1, open + 2);
    for (final (child, offset) in [
      for (var i = last; i >= open; i--)
        (
          _cards[i],
          _cards.length == 1
              ? _offsetOf(_cards[i])
              : Offset(0, _topOf(i) + pixels)
        ),
      (lastChild!, _offsetOf(lastChild!)),
    ]) {
      final hit = result.addWithPaintOffset(
        offset: offset,
        position: position,
        hitTest: (result, at) => child.hitTest(result, position: at),
      );
      if (hit) return true;
    }
    return false;
  }
}
