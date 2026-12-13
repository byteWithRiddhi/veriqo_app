import 'package:flutter_test/flutter_test.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/repositories/mock_product_repository.dart';
import 'package:veriqo_app/repositories/product_repository.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/services/suitability_service.dart';

void main() {
  group('MockProductRepository', () {
    late MockProductRepository repository;

    setUp(() {
      repository = MockProductRepository();
    });

    test('contains 20 products across 4 categories (5 each)', () async {
      final all = await repository.getAllProducts();
      final phones = await repository.getProductsByCategory(
        ProductCategory.smartphones,
      );
      final headphones = await repository.getProductsByCategory(
        ProductCategory.headphones,
      );
      final watches = await repository.getProductsByCategory(
        ProductCategory.smartwatches,
      );
      final laptops = await repository.getProductsByCategory(
        ProductCategory.laptops,
      );

      expect(all.length, 20);
      expect(phones.length, 5);
      expect(headphones.length, 5);
      expect(watches.length, 5);
      expect(laptops.length, 5);
      expect(all.every((p) => p.isDemonstrationData), isTrue);
    });

    test(
      'each product includes all canonical category-specific aspects',
      () async {
        final all = await repository.getAllProducts();
        for (final product in all) {
          final expectedKeys = product.category.aspectDefinitions
              .map((a) => a.key)
              .toSet();
          final actualKeys = product.aspectSentiments
              .map((a) => a.aspectKey)
              .toSet();
          expect(
            actualKeys,
            expectedKeys,
            reason: 'Check aspects for ${product.name}',
          );
        }
      },
    );

    test('searchAndFilter filters by category, brand, and max price', () async {
      final filtered = await repository.searchAndFilter(
        const ProductFilter(
          category: ProductCategory.headphones,
          brand: 'JBL',
          maxPriceInr: 10000,
        ),
      );
      expect(filtered.length, 1);
      expect(filtered.first.name, 'JBL Tune 760NC');
    });

    test('formats Indian Rupee prices cleanly', () {
      expect(Product.formatInr(72900), '₹72,900');
      expect(Product.formatInr(149900), '₹1,49,900');
      expect(Product.formatInr(5499), '₹5,499');
      expect(Product.formatInr(1499), '₹1,499');
    });
  });

  group('SuitabilityService', () {
    test('normalizes weights and evaluates score', () async {
      final repository = MockProductRepository();
      final phone = await repository.getProductById('sp_01');
      expect(phone, isNotNull);

      final result = SuitabilityService.evaluate(
        product: phone!,
        rawWeights: {'camera': 50, 'battery': 30, 'performance': 20},
      );

      expect(result.hasSufficientEvidence, isTrue);
      expect(result.score, isNotNull);
      expect(result.score! > 0, isTrue);
      expect(result.explanation.contains('Camera'), isTrue);
    });

    test('triggers safeguard when review coverage is below 40%', () async {
      final repository = MockProductRepository();
      final boat = await repository.getProductById('hp_05');
      expect(boat, isNotNull);
      expect(boat!.hasSufficientEvidence, isFalse);

      final result = SuitabilityService.evaluate(
        product: boat,
        rawWeights: {'sound_quality': 50},
      );

      expect(result.hasSufficientEvidence, isFalse);
      expect(result.score, isNull);
      expect(result.explanation.contains('Insufficient evidence'), isTrue);
    });
  });

  group('AppState Comparison Rules', () {
    test(
      'enforces same-category and maximum 3 products in comparison',
      () async {
        final state = AppState(repository: MockProductRepository());
        await state.loadProducts();

        // Add two phones
        expect(state.toggleCompare('sp_01'), isNull);
        expect(state.toggleCompare('sp_02'), isNull);

        // Try adding a headphone -> should reject because different category!
        final diffCatError = state.toggleCompare('hp_01');
        expect(diffCatError, isNotNull);
        expect(diffCatError!.contains('same category'), isTrue);

        // Add third phone -> should succeed
        expect(state.toggleCompare('sp_03'), isNull);
        expect(state.compareIds.length, 3);

        // Try adding fourth phone -> should reject due to limit of 3
        final limitError = state.toggleCompare('sp_04');
        expect(limitError, isNotNull);
        expect(limitError!.contains('up to 3 products'), isTrue);
      },
    );
  });
}
