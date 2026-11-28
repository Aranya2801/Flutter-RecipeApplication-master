import 'package:flutter_recipe_app/engine/text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('tokenize', () {
    test('lowercases, folds accents and drops stop words', () {
      expect(tokenize('Soufflé au Chocolat'), ['souffle', 'chocolat']);
    });

    test('drops numbers and kitchen filler words', () {
      expect(tokenize('2 large fresh tomatoes, finely diced'), ['tomato', 'finely']);
    });

    test('splits on punctuation', () {
      expect(tokenize('Parmigiano-Reggiano'), ['parmigiano', 'reggiano']);
    });
  });

  group('stem', () {
    test('handles the common ingredient plurals', () {
      expect(stem('tomatoes'), 'tomato');
      expect(stem('berries'), 'berry');
      expect(stem('eggs'), 'egg');
      expect(stem('noodles'), 'noodle');
    });

    test('leaves short words and -ss words alone', () {
      expect(stem('gas'), 'gas');
      expect(stem('glass'), 'glass');
    });
  });

  group('boundedEditDistance', () {
    test('counts single edits', () {
      expect(boundedEditDistance('risoto', 'risotto', 2), 1);
      expect(boundedEditDistance('croisant', 'croissant', 2), 1);
      expect(boundedEditDistance('ramen', 'ramen', 2), 0);
    });

    test('gives up past the bound', () {
      expect(boundedEditDistance('curry', 'chicken', 1), 2);
      expect(boundedEditDistance('a', 'abcdef', 2), 3);
    });
  });
}
