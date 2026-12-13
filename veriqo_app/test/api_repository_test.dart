import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/repositories/api_product_repository.dart';
import 'package:veriqo_app/services/api_client.dart';
import 'package:veriqo_app/services/backend_sync_service.dart';

void main() {
  test('ApiProductRepository parses skincare products and categories', () async {
    final mockClient = MockClient((req) async {
      if (req.url.path.endsWith('/categories')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'slug': 'skincare',
                  'category_name': 'Skincare & Beauty',
                  'short_label': 'Skincare',
                  'image_folder': 'skincare',
                  'aspects': [
                    {'aspect_key': 'texture', 'aspect_name': 'Texture'},
                    {'aspect_key': 'white_cast', 'aspect_name': 'White Cast'},
                  ],
                },
              ],
            },
          }),
          200,
        );
      }
      if (req.url.path.endsWith('/products')) {
        return http.Response(
          jsonEncode({
            'success': true,
            'data': {
              'items': [
                {
                  'id': 'sk_01',
                  'name': 'The Derma Co. 1% Hyaluronic Sunscreen Aqua Gel',
                  'brand': 'The Derma Co.',
                  'category': 'skincare',
                  'sub_type': 'sunscreen',
                  'price': 499,
                  'rating': 4.5,
                  'reviewCount': 42,
                  'reviewCoverage': 0.86,
                  'image': 'assets/images/products/skincare/sk_01.png',
                  'specifications': {'SPF / PA': 'SPF 50 PA++++'},
                  'aspectSentiments': [
                    {
                      'aspectKey': 'texture',
                      'aspectLabel': 'Texture',
                      'positiveCount': 30,
                      'neutralCount': 8,
                      'negativeCount': 4,
                    },
                  ],
                },
              ],
              'brands': ['The Derma Co.'],
            },
          }),
          200,
        );
      }
      return http.Response('{}', 404);
    });

    final repo = ApiProductRepository(apiClient: ApiClient(httpClient: mockClient));
    await repo.syncCategories();
    final products = await repo.getAllProducts();

    expect(products.length, 1);
    expect(products.first.category, ProductCategory.skincare);
    expect(products.first.subType, 'sunscreen');
    expect(products.first.demoPriceInr, 499);
  });

  test('BackendSyncService sends Bearer token for saved products', () async {
    String? seenAuth;
    final mockClient = MockClient((req) async {
      seenAuth = req.headers['Authorization'];
      return http.Response(
        jsonEncode({
          'success': true,
          'data': {
            'items': [
              {'id': 'sk_01'},
            ],
          },
        }),
        200,
      );
    });

    final sync = BackendSyncService(apiClient: ApiClient(httpClient: mockClient));
    final ids = await sync.fetchSavedIds('jwt_abc');
    expect(seenAuth, 'Bearer jwt_abc');
    expect(ids, {'sk_01'});
  });
}
