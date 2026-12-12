import 'package:flutter_test/flutter_test.dart';
import 'package:vaultly/core/database/app_database.dart';
import 'package:vaultly/core/domain/enums.dart';
import 'package:vaultly/features/sms/domain/merchant_categorizer.dart';

MerchantMappingRow _mapping(
  String key,
  String categoryId, {
  double confidence = 1.0,
  MerchantSource source = MerchantSource.builtIn,
  int useCount = 0,
}) =>
    MerchantMappingRow(
      id: 'merchant_$key',
      merchantKey: key,
      displayName: key,
      categoryId: categoryId,
      source: source,
      confidence: confidence,
      useCount: useCount,
      createdAt: 0,
      updatedAt: 0,
    );

void main() {
  final mappings = [
    _mapping('swiggy', 'cat_food'),
    _mapping('big basket', 'cat_groceries'),
    _mapping('netflix', 'cat_subscriptions', confidence: 0.8),
  ];
  const categorizer = MerchantCategorizer();

  test('normalises merchant names for exact matching', () {
    final suggestion = categorizer.suggest('SWIGGY LTD', mappings);
    expect(suggestion.categoryId, 'cat_food');
    expect(suggestion.isCertain, isTrue);
  });

  test('matches a normalised multi-word key', () {
    final suggestion = categorizer.suggest('BigBasket', mappings);
    expect(suggestion.categoryId, 'cat_groceries');
  });

  test('returns no suggestion for unknown merchants', () {
    final suggestion = categorizer.suggest('Unknown Shop', mappings);
    expect(suggestion.hasSuggestion, isFalse);
    expect(suggestion.isCertain, isFalse);
  });

  test('low-confidence mappings are not certain', () {
    final suggestion = categorizer.suggest('Netflix', mappings);
    expect(suggestion.categoryId, 'cat_subscriptions');
    expect(suggestion.isCertain, isFalse);
  });

  test('fuzzy matches suggest a category but stay uncertain', () {
    final suggestion = categorizer.suggest('Swigy', mappings);
    expect(suggestion.categoryId, 'cat_food');
    expect(suggestion.matchKind, MerchantMatchKind.fuzzy);
    expect(suggestion.isCertain, isFalse);
  });

  test('learned mappings gain confidence', () {
    final learned = [
      _mapping('netflix', 'cat_subscriptions',
          confidence: 0.8, source: MerchantSource.learned),
    ];
    final suggestion = categorizer.suggest('Netflix', learned);
    expect(suggestion.categoryId, 'cat_subscriptions');
    expect(suggestion.isCertain, isTrue);
  });

  test('word order does not break matching', () {
    final suggestion = categorizer.suggest('Basket Big', mappings);
    expect(suggestion.categoryId, 'cat_groceries');
  });
}
