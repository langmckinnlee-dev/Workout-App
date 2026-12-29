import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../models/muscle_group.dart';
import 'body_art.dart';

/// The size of the space the body is drawn in.
const Size kBodySize = Size(640, 1265);

/// One side of the body (front or back), as shapes that can be painted.
class BodyShapes {
  BodyShapes._(this.outline, this.other, this.muscles);

  final Path outline;

  /// Head, hands, knees and feet.
  final List<Path> other;

  final Map<MuscleGroup, List<Path>> muscles;

  static final BodyShapes front = BodyShapes._(
    _parse(kFrontOutline),
    kFrontOther.map(_parse).toList(),
    {
      ..._parseAll(kFrontMuscles),
      ..._split(
        kFrontChest,
        MuscleGroup.upperChest,
        MuscleGroup.lowerChest,
        area: 'M 340 262 Q 262 262 190 306 L 190 150 L 340 150 Z',
        inward: const Offset(0, -1),
        mirror: 638,
      ),
      ..._split(
        kFrontDelts,
        MuscleGroup.frontDelts,
        MuscleGroup.sideDelts,
        area: 'M 206 205 Q 168 250 184 322 L 300 322 L 300 205 Z',
        inward: const Offset(1, 0),
        mirror: 638,
      ),
    },
  );

  static final BodyShapes back = BodyShapes._(
    _parse(kBackOutline),
    kBackOther.map(_parse).toList(),
    {
      ..._parseAll(kBackMuscles),
      ..._split(
        kBackDelts,
        MuscleGroup.rearDelts,
        MuscleGroup.sideDelts,
        area: 'M 190 212 Q 164 248 163 325 L 300 325 L 300 212 Z',
        inward: const Offset(1, 0),
        mirror: 629,
      ),
    },
  );

  static BodyShapes of({required bool front}) => front ? BodyShapes.front : back;

  /// The muscle at [p], or the closest one within a fingertip of [reach].
  MuscleGroup? hitTest(Offset p, {double reach = 0}) {
    MuscleGroup? at(Offset p) {
      for (final MapEntry(key: muscle, value: paths) in muscles.entries) {
        if (paths.any((path) => path.contains(p))) return muscle;
      }
      return null;
    }

    final exact = at(p);
    if (exact != null) return exact;
    for (var r = reach / 4; r > 0 && r <= reach; r += reach / 4) {
      for (var i = 0; i < 8; i++) {
        final near = at(p + Offset.fromDirection(i * math.pi / 4, r));
        if (near != null) return near;
      }
    }
    return null;
  }

  static Map<MuscleGroup, List<Path>> _parseAll(
          Map<MuscleGroup, List<String>> art) =>
      art.map((m, shapes) => MapEntry(m, shapes.map(_parse).toList()));

  /// Cuts a left and right shape in two. The part inside [area] becomes
  /// [inside], with a small gap to the rest. [area] and [inward] (the way into
  /// it) are for the first shape. For the second, x becomes [mirror] - x.
  static Map<MuscleGroup, List<Path>> _split(
    List<String> shapes,
    MuscleGroup inside,
    MuscleGroup outside, {
    required String area,
    required Offset inward,
    required double mirror,
  }) {
    final flip = Float64List.fromList(
        [-1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, mirror, 0, 0, 1]);
    final result = <MuscleGroup, List<Path>>{inside: [], outside: []};
    for (final (i, d) in shapes.indexed) {
      Path areaMoved(double by) {
        final moved = _parse(area).shift(inward * by);
        return i == 0 ? moved : moved.transform(flip);
      }

      final shape = _parse(d);
      result[inside]!
          .add(Path.combine(PathOperation.intersect, shape, areaMoved(3.5)));
      result[outside]!
          .add(Path.combine(PathOperation.difference, shape, areaMoved(-3.5)));
    }
    return result;
  }

  static Path _parse(String d) {
    final path = Path();
    final parts = d.split(' ');
    var i = 0;
    double next() => double.parse(parts[++i]);
    for (; i < parts.length; i++) {
      switch (parts[i]) {
        case 'M':
          path.moveTo(next(), next());
        case 'L':
          path.lineTo(next(), next());
        case 'Q':
          path.quadraticBezierTo(next(), next(), next(), next());
        case 'C':
          path.cubicTo(next(), next(), next(), next(), next(), next());
        case 'Z':
          path.close();
      }
    }
    return path;
  }
}
