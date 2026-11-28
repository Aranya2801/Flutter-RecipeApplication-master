import 'package:flutter_recipe_app/core/utils/quantity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('fractionString', () {
    test('rounds to kitchen fractions', () {
      expect(fractionString(0.25), '¼');
      expect(fractionString(0.3), '⅓');
      expect(fractionString(1.5), '1½');
      expect(fractionString(1.33), '1⅓');
      expect(fractionString(2.67), '2⅔');
      expect(fractionString(1.9), '2');
      expect(fractionString(3), '3');
    });

    test('halves only when asked', () {
      expect(fractionString(2.67, allowQuarters: false, allowThirds: false), '2½');
      expect(fractionString(1.2, allowQuarters: false, allowThirds: false), '1');
    });

    test('never shows zero for a tiny amount', () {
      expect(fractionString(0.05), '¼');
      expect(fractionString(0.05, allowQuarters: false), '½');
    });
  });

  group('formatQuantity', () {
    test('metric', () {
      expect(formatQuantity(400, 'g'), '400 g');
      expect(formatQuantity(57.5, 'g'), '58 g');
      expect(formatQuantity(102, 'g'), '100 g');
      expect(formatQuantity(7, 'g'), '7 g');
      expect(formatQuantity(1234, 'g'), '1.23 kg');
      expect(formatQuantity(1, 'kg'), '1 kg');
      expect(formatQuantity(1500, 'ml'), '1.5 l');
    });

    test('spoons and counts', () {
      expect(formatQuantity(0.25, 'tsp'), '¼ tsp');
      expect(formatQuantity(1.5, 'tbsp'), '1½ tbsp');
      expect(formatQuantity(6, 'eggs'), '6 eggs');
      expect(formatQuantity(2.67, 'eggs'), '2½ eggs');
      expect(formatQuantity(1, 'pinch'), '1 pinch');
    });

    test('singular for one or less', () {
      expect(formatQuantity(1, 'lemons'), '1 lemon');
      expect(formatQuantity(0.5, 'bunches'), '½ bunch');
      expect(formatQuantity(1, 'packets (100g each)'), '1 packet (100g each)');
      expect(formatQuantity(1, 'leaves'), '1 leaf');
      expect(formatQuantity(1, 'cloves'), '1 clove');
    });

    test('to taste', () {
      expect(formatQuantity(1, 'to taste'), 'to taste');
    });
  });

  test('spoon volumes pick tsp or tbsp', () {
    expect(formatSpoonVolume(5), '1 tsp');
    expect(formatSpoonVolume(45), '3 tbsp');
    expect(formatSpoonVolume(120), '120 ml');
  });
}
