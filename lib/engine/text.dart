/// Text helpers shared by search and recommendations.
///
/// Kept deliberately simple: lowercase, strip accents, split on anything that
/// is not a letter or digit, drop stop words and a few kitchen-only words,
/// then a light plural stemmer. Good enough for recipe titles and
/// ingredient names, and easy to reason about in tests.
library;

const _accents = {
  'à': 'a', 'á': 'a', 'â': 'a', 'ä': 'a', 'ã': 'a', 'å': 'a',
  'ç': 'c',
  'è': 'e', 'é': 'e', 'ê': 'e', 'ë': 'e',
  'ì': 'i', 'í': 'i', 'î': 'i', 'ï': 'i',
  'ñ': 'n',
  'ò': 'o', 'ó': 'o', 'ô': 'o', 'ö': 'o', 'õ': 'o',
  'ù': 'u', 'ú': 'u', 'û': 'u', 'ü': 'u',
  'ý': 'y', 'ÿ': 'y',
  'œ': 'oe', 'æ': 'ae', 'ß': 'ss',
};

const stopWords = {
  'a', 'an', 'and', 'or', 'the', 'of', 'with', 'in', 'on', 'for', 'to',
  'from', 'au', 'de', 'la', 'le', 'du', 'et', 'al', 'e',
  // words that show up in many ingredient lines but say nothing about the dish
  'fresh', 'freshly', 'large', 'small', 'medium', 'chopped', 'sliced',
  'diced', 'minced', 'ground', 'whole', 'extra', 'virgin', 'taste',
  'optional', 'mix', 'cut', 'into',
};

String foldAccents(String input) {
  final sb = StringBuffer();
  for (final ch in input.split('')) {
    sb.write(_accents[ch] ?? ch);
  }
  return sb.toString();
}

final _splitter = RegExp(r'[^a-z0-9]+');

/// Very light stemmer: handles the plurals that matter for ingredients
/// (tomatoes -> tomato, berries -> berry, eggs -> egg). Leaves short words
/// and words ending in "ss" alone.
String stem(String word) {
  if (word.length <= 3 || word.endsWith('ss')) return word;
  if (word.endsWith('ies') && word.length > 4) {
    return '${word.substring(0, word.length - 3)}y';
  }
  if (word.endsWith('oes')) return word.substring(0, word.length - 2);
  if (word.endsWith('s')) return word.substring(0, word.length - 1);
  return word;
}

List<String> tokenize(String text, {bool dropStopWords = true}) {
  final cleaned = foldAccents(text.toLowerCase());
  return [
    for (final raw in cleaned.split(_splitter))
      if (raw.isNotEmpty &&
          !(dropStopWords && stopWords.contains(raw)) &&
          !_isNumber(raw))
        stem(raw),
  ];
}

bool _isNumber(String s) => int.tryParse(s) != null;

/// Levenshtein distance with an early exit once every cell in a row is
/// above [max]. Returns max + 1 in that case. Used for typo tolerance, so
/// [max] is always tiny (1 or 2) and this stays fast.
int boundedEditDistance(String a, String b, int max) {
  if ((a.length - b.length).abs() > max) return max + 1;
  if (a == b) return 0;

  var prev = List<int>.generate(b.length + 1, (i) => i);
  var curr = List<int>.filled(b.length + 1, 0);

  for (var i = 1; i <= a.length; i++) {
    curr[0] = i;
    var rowMin = curr[0];
    for (var j = 1; j <= b.length; j++) {
      final cost = a.codeUnitAt(i - 1) == b.codeUnitAt(j - 1) ? 0 : 1;
      final v = _min3(prev[j] + 1, curr[j - 1] + 1, prev[j - 1] + cost);
      curr[j] = v;
      if (v < rowMin) rowMin = v;
    }
    if (rowMin > max) return max + 1;
    final tmp = prev;
    prev = curr;
    curr = tmp;
  }
  return prev[b.length] > max ? max + 1 : prev[b.length];
}

int _min3(int a, int b, int c) {
  final ab = a < b ? a : b;
  return ab < c ? ab : c;
}
