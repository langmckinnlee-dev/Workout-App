/// Compares a total to something heavy, e.g. "About 13 elephants". Null until
/// there's enough weight for the smallest comparison.
String? heavyComparison(double lb) {
  const things = [
    (300000, 'blue whale'),
    (12000, 'elephant'),
    (4000, 'car'),
    (1000, 'grand piano'),
  ];
  for (final (weight, name) in things) {
    if (lb < weight) continue;
    final n = (lb / weight).round();
    return 'About $n $name${n == 1 ? '' : 's'}';
  }
  return null;
}
