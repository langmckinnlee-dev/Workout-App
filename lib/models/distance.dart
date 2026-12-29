/// The units a distance can be typed in. It is always saved in meters.
enum DistanceUnit {
  miles('mi', 1609.344),
  kilometers('km', 1000),
  meters('m', 1),
  yards('yd', 0.9144);

  const DistanceUnit(this.label, this.inMeters);

  final String label;
  final double inMeters;

  /// True for the units used in a pool or on a rowing machine.
  bool get isShort => this == meters || this == yards;
}

/// The number for [meters] in [unit], e.g. "3.1" or "2000".
String distanceNumber(double meters, DistanceUnit unit) {
  final value = meters / unit.inMeters;
  if (unit.isShort) return value.round().toString();
  return value.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
}

/// "3.1 mi"
String formatDistance(double meters, DistanceUnit unit) =>
    '${distanceNumber(meters, unit)} ${unit.label}';
