// Outline data for the front and back body diagrams, plus the code that turns
// it into smooth Paths. The numbers live in a 200 x 420 drawing space.
import 'dart:math' as math;
import 'dart:ui';

import '../models/muscle.dart';

const double kBodyW = 200;
const double kBodyH = 420;
const double _cx = 100; // centre line of the body

/// pair = drawn on both sides of the centre line (points are distance-from-centre, y)
/// sym  = one shape mirrored across the centre line (right-side outline, top to bottom)
/// oval = [centre x, centre y, radius x, radius y]
enum _Kind { pair, sym, oval }

class _Shape {
  const _Shape(this.kind, this.pts);

  final _Kind kind;
  final List<double> pts;

  List<Path> build() {
    switch (kind) {
      case _Kind.pair:
        final left = <Offset>[];
        final right = <Offset>[];
        for (var i = 0; i < pts.length; i += 2) {
          left.add(Offset(_cx - pts[i], pts[i + 1]));
          right.add(Offset(_cx + pts[i], pts[i + 1]));
        }
        return [_smooth(left), _smooth(right)];
      case _Kind.sym:
        final right = <Offset>[];
        final left = <Offset>[];
        for (var i = 0; i < pts.length; i += 2) {
          right.add(Offset(_cx + pts[i], pts[i + 1]));
          if (pts[i] != 0) left.insert(0, Offset(_cx - pts[i], pts[i + 1]));
        }
        return [_smooth([...right, ...left])];
      case _Kind.oval:
        final points = [
          for (var a = 0; a < 16; a++)
            Offset(
              pts[0] + pts[2] * 1.05 * math.cos(a * math.pi / 8),
              pts[1] + pts[3] * 1.05 * math.sin(a * math.pi / 8),
            ),
        ];
        return [_smooth(points)];
    }
  }
}

/// Closed, rounded outline that flows through the midpoints of the points.
Path _smooth(List<Offset> p) {
  Offset mid(Offset a, Offset b) =>
      Offset((a.dx + b.dx) / 2, (a.dy + b.dy) / 2);
  final path = Path();
  final start = mid(p.last, p.first);
  path.moveTo(start.dx, start.dy);
  for (var i = 0; i < p.length; i++) {
    final cur = p[i];
    final m = mid(cur, p[(i + 1) % p.length]);
    path.quadraticBezierTo(cur.dx, cur.dy, m.dx, m.dy);
  }
  path.close();
  return path;
}

class BodyShapes {
  BodyShapes._();

  static final List<Path> silhouette = [
    for (final s in _silhouette) ...s.build(),
  ];
  static final Map<MuscleGroup, List<Path>> front = _buildMap(_frontMuscles);
  static final Map<MuscleGroup, List<Path>> back = _buildMap(_backMuscles);

  static Map<MuscleGroup, List<Path>> of(bool isFront) => isFront ? front : back;

  static Map<MuscleGroup, List<Path>> _buildMap(
          Map<MuscleGroup, List<_Shape>> src) =>
      {
        for (final e in src.entries)
          e.key: [for (final s in e.value) ...s.build()],
      };

  /// Which muscle (if any) is at [p], given in the 200 x 420 drawing space.
  static MuscleGroup? hitTest(bool isFront, Offset p) {
    for (final e in of(isFront).entries.toList().reversed) {
      for (final path in e.value) {
        if (path.contains(p)) return e.key;
      }
    }
    return null;
  }
}

// ---- body data ------------------------------------------------------------

const _silhouette = <_Shape>[
  _Shape(_Kind.oval, [100.0, 30.0, 17.0, 21.0]),
  _Shape(_Kind.sym, [0.0, 46.0, 9.0, 48.0, 10.0, 64.0, 0.0, 66.0]),
  _Shape(_Kind.sym, [0.0, 62.0, 16.0, 63.0, 40.0, 69.0, 50.0, 78.0, 46.0, 100.0, 40.0, 130.0, 34.0, 160.0, 36.0, 192.0, 42.0, 212.0, 0.0, 218.0]),
  _Shape(_Kind.pair, [46.0, 74.0, 60.0, 74.0, 69.0, 90.0, 70.0, 125.0, 65.0, 146.0, 52.0, 148.0, 48.0, 120.0, 44.0, 95.0]),
  _Shape(_Kind.pair, [52.0, 146.0, 66.0, 146.0, 77.0, 184.0, 82.0, 212.0, 72.0, 218.0, 66.0, 212.0, 56.0, 184.0]),
  _Shape(_Kind.pair, [70.0, 212.0, 82.0, 212.0, 86.0, 232.0, 80.0, 246.0, 72.0, 242.0, 68.0, 228.0]),
  _Shape(_Kind.pair, [2.0, 212.0, 42.0, 202.0, 50.0, 230.0, 42.0, 282.0, 38.0, 298.0, 10.0, 298.0, 8.0, 262.0, 4.0, 236.0]),
  _Shape(_Kind.pair, [12.0, 294.0, 38.0, 294.0, 40.0, 326.0, 34.0, 370.0, 28.0, 394.0, 14.0, 394.0, 10.0, 350.0]),
  _Shape(_Kind.pair, [12.0, 390.0, 30.0, 390.0, 38.0, 406.0, 36.0, 414.0, 8.0, 414.0, 8.0, 402.0]),
];

const _frontMuscles = <MuscleGroup, List<_Shape>>{
  MuscleGroup.traps: [
    _Shape(_Kind.pair, [12.0, 62.0, 26.0, 66.0, 42.0, 72.0, 32.0, 80.0, 14.0, 72.0]),
  ],
  MuscleGroup.lowerChest: [
    _Shape(_Kind.pair, [3.0, 86.0, 22.0, 84.0, 40.0, 88.0, 42.0, 100.0, 34.0, 114.0, 16.0, 118.0, 3.0, 112.0]),
  ],
  MuscleGroup.sideDelts: [
    _Shape(_Kind.pair, [42.0, 74.0, 54.0, 72.0, 64.0, 80.0, 66.0, 96.0, 58.0, 108.0, 46.0, 104.0, 40.0, 88.0]),
  ],
  MuscleGroup.biceps: [
    _Shape(_Kind.pair, [56.0, 106.0, 66.0, 106.0, 68.0, 122.0, 64.0, 140.0, 56.0, 140.0, 54.0, 122.0]),
  ],
  MuscleGroup.forearms: [
    _Shape(_Kind.pair, [54.0, 152.0, 66.0, 152.0, 74.0, 184.0, 77.0, 206.0, 70.0, 208.0, 62.0, 186.0]),
  ],
  MuscleGroup.abs: [
    _Shape(_Kind.pair, [2.0, 122.0, 13.0, 122.0, 14.0, 140.0, 2.0, 141.0]),
    _Shape(_Kind.pair, [2.0, 144.0, 14.0, 144.0, 15.0, 162.0, 2.0, 163.0]),
    _Shape(_Kind.pair, [2.0, 166.0, 14.0, 166.0, 14.0, 183.0, 2.0, 184.0]),
    _Shape(_Kind.pair, [2.0, 187.0, 12.0, 187.0, 10.0, 200.0, 2.0, 201.0]),
    _Shape(_Kind.pair, [19.0, 126.0, 31.0, 130.0, 33.0, 168.0, 27.0, 190.0, 19.0, 176.0]),
  ],
  MuscleGroup.quads: [
    _Shape(_Kind.pair, [6.0, 218.0, 22.0, 213.0, 40.0, 216.0, 46.0, 236.0, 42.0, 270.0, 34.0, 290.0, 14.0, 290.0, 8.0, 262.0, 5.0, 238.0]),
  ],
  MuscleGroup.calves: [
    _Shape(_Kind.pair, [14.0, 302.0, 32.0, 302.0, 34.0, 325.0, 30.0, 360.0, 24.0, 380.0, 16.0, 380.0, 13.0, 340.0]),
  ],
};

const _backMuscles = <MuscleGroup, List<_Shape>>{
  MuscleGroup.traps: [
    _Shape(_Kind.sym, [0.0, 60.0, 16.0, 62.0, 40.0, 74.0, 30.0, 90.0, 10.0, 118.0, 0.0, 132.0]),
  ],
  MuscleGroup.sideDelts: [
    _Shape(_Kind.pair, [42.0, 74.0, 54.0, 72.0, 64.0, 80.0, 66.0, 96.0, 58.0, 108.0, 46.0, 104.0, 40.0, 88.0]),
  ],
  MuscleGroup.lats: [
    _Shape(_Kind.pair, [6.0, 112.0, 30.0, 94.0, 42.0, 104.0, 40.0, 132.0, 30.0, 156.0, 14.0, 166.0, 6.0, 150.0]),
  ],
  MuscleGroup.lowerBack: [
    _Shape(_Kind.pair, [2.0, 162.0, 14.0, 160.0, 17.0, 178.0, 10.0, 196.0, 2.0, 196.0]),
  ],
  MuscleGroup.triceps: [
    _Shape(_Kind.pair, [54.0, 106.0, 66.0, 106.0, 69.0, 122.0, 65.0, 140.0, 55.0, 140.0, 52.0, 122.0]),
  ],
  MuscleGroup.forearms: [
    _Shape(_Kind.pair, [54.0, 152.0, 66.0, 152.0, 74.0, 184.0, 77.0, 206.0, 70.0, 208.0, 62.0, 186.0]),
  ],
  MuscleGroup.glutes: [
    _Shape(_Kind.pair, [3.0, 200.0, 24.0, 196.0, 42.0, 206.0, 44.0, 226.0, 30.0, 240.0, 8.0, 238.0, 3.0, 222.0]),
  ],
  MuscleGroup.hamstrings: [
    _Shape(_Kind.pair, [6.0, 244.0, 30.0, 242.0, 42.0, 250.0, 42.0, 278.0, 34.0, 292.0, 12.0, 292.0, 8.0, 270.0]),
  ],
  MuscleGroup.calves: [
    _Shape(_Kind.pair, [13.0, 300.0, 34.0, 300.0, 38.0, 325.0, 33.0, 355.0, 26.0, 378.0, 16.0, 378.0, 11.0, 345.0]),
  ],
};