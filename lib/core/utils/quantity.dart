/// Turns raw amounts into something you'd actually write on a recipe card:
/// "1½ tbsp", "2⅔ eggs" becomes "2½ eggs", "1,234 g" becomes "1.25 kg".
library;

enum UnitKind { mass, volume, spoon, count, toTaste }

const _spoonMl = {
  'tsp': 5.0,
  'teaspoon': 5.0,
  'teaspoons': 5.0,
  'tbsp': 15.0,
  'tablespoon': 15.0,
  'tablespoons': 15.0,
  'cup': 240.0,
  'cups': 240.0,
};

const _massG = {'g': 1.0, 'gram': 1.0, 'grams': 1.0, 'kg': 1000.0};
const _volumeMl = {'ml': 1.0, 'l': 1000.0, 'litre': 1000.0, 'liter': 1000.0};

UnitKind unitKind(String unit) {
  final u = unit.trim().toLowerCase();
  if (u.contains('taste')) return UnitKind.toTaste;
  if (_massG.containsKey(u)) return UnitKind.mass;
  if (_volumeMl.containsKey(u)) return UnitKind.volume;
  if (_spoonMl.containsKey(u)) return UnitKind.spoon;
  return UnitKind.count;
}

/// Grams for mass units, millilitres for volume and spoon units, otherwise
/// the amount unchanged.
double toBase(double amount, String unit) {
  final u = unit.trim().toLowerCase();
  return amount * (_massG[u] ?? _volumeMl[u] ?? _spoonMl[u] ?? 1.0);
}

// (value, glyph) pairs, smallest first.
const _fractions = [
  (0.0, ''),
  (0.25, '¼'),
  (1 / 3, '⅓'),
  (0.5, '½'),
  (2 / 3, '⅔'),
  (0.75, '¾'),
  (1.0, ''),
];

/// Rounds to the nearest kitchen fraction. Quarters and thirds can be turned
/// off for things like eggs, where "2¼ eggs" is silly.
String fractionString(
  double value, {
  bool allowQuarters = true,
  bool allowThirds = true,
}) {
  if (value <= 0) return '0';

  var whole = value.floor();
  final frac = value - whole;

  var bestValue = 0.0;
  var bestGlyph = '';
  for (final (v, glyph) in _fractions) {
    final isQuarter = v == 0.25 || v == 0.75;
    final isThird = glyph == '⅓' || glyph == '⅔';
    if (isQuarter && !allowQuarters) continue;
    if (isThird && !allowThirds) continue;
    if ((frac - v).abs() < (frac - bestValue).abs()) {
      bestValue = v;
      bestGlyph = glyph;
    }
  }
  if (bestValue == 1.0) {
    whole += 1;
    bestGlyph = '';
  }
  if (whole == 0 && bestGlyph.isEmpty) {
    // Never show "0" for something the recipe asks for.
    return allowQuarters ? '¼' : '½';
  }
  return whole == 0 ? bestGlyph : '$whole$bestGlyph';
}

String _trimDecimals(double v, int places) {
  var s = v.toStringAsFixed(places);
  if (s.contains('.')) {
    s = s.replaceFirst(RegExp(r'0+$'), '');
    if (s.endsWith('.')) s = s.substring(0, s.length - 1);
  }
  return s;
}

String _roundMetric(double v) {
  if (v < 10) return _trimDecimals(v, 1);
  if (v < 100) return v.round().toString();
  return ((v / 5).round() * 5).toString();
}

String formatGrams(double g) =>
    g >= 1000 ? '${_trimDecimals(g / 1000, 2)} kg' : '${_roundMetric(g)} g';

String formatMillilitres(double ml) =>
    ml >= 1000 ? '${_trimDecimals(ml / 1000, 2)} l' : '${_roundMetric(ml)} ml';

/// Formats an amount in the unit the recipe used.
String formatQuantity(double amount, String unit) {
  final u = unit.trim();
  return switch (unitKind(u)) {
    UnitKind.toTaste => 'to taste',
    UnitKind.mass => formatGrams(toBase(amount, u)),
    UnitKind.volume => formatMillilitres(toBase(amount, u)),
    UnitKind.spoon => '${fractionString(amount)} $u',
    UnitKind.count => _countString(amount, u),
  };
}

String _countString(double amount, String unit) {
  final n = fractionString(amount, allowQuarters: false, allowThirds: false);
  if (unit.isEmpty) return n;
  // "1 lemons" -> "1 lemon", "½ bunches" -> "½ bunch"
  final singular = (n == '1' || n == '½') ? singularUnit(unit) : unit;
  return '$n $singular';
}

/// Singular form of the first word of a unit ("packets (100g each)" ->
/// "packet (100g each)"). Only handles regular English plurals, which is
/// all the dataset uses.
String singularUnit(String unit) {
  final space = unit.indexOf(' ');
  final first = space == -1 ? unit : unit.substring(0, space);
  final rest = space == -1 ? '' : unit.substring(space);
  String s;
  if (first == 'leaves') {
    s = 'leaf';
  } else if (first.endsWith('ches') ||
      first.endsWith('shes') ||
      first.endsWith('xes')) {
    s = first.substring(0, first.length - 2);
  } else if (first.endsWith('ies') && first.length > 4) {
    s = '${first.substring(0, first.length - 3)}y';
  } else if (first.endsWith('s') && !first.endsWith('ss') && first.length > 3) {
    s = first.substring(0, first.length - 1);
  } else {
    s = first;
  }
  return '$s$rest';
}

/// Picks a friendly unit for a volume that came only from spoon measures.
String formatSpoonVolume(double ml) {
  if (ml < 15) return '${fractionString(ml / 5)} tsp';
  if (ml < 90) return '${fractionString(ml / 15)} tbsp';
  return formatMillilitres(ml);
}
