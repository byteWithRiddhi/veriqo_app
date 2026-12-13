import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/repositories/product_repository.dart';

/// Local demonstration implementation of [ProductRepository] containing
/// 20 products (5 smartphones, 5 headphones, 5 smartwatches, 5 laptops)
/// loaded from [assets/data/demo_catalogue.json] with an embedded fallback.
class MockProductRepository implements ProductRepository {
  MockProductRepository({this.assetPath = 'assets/data/demo_catalogue.json'});

  final String assetPath;
  List<Product>? _cachedProducts;

  Future<void> _ensureLoaded() async {
    if (_cachedProducts != null && _cachedProducts!.isNotEmpty) return;
    try {
      final jsonString = await rootBundle.loadString(assetPath);
      final dynamic decoded = jsonDecode(jsonString);
      if (decoded is List) {
        _cachedProducts = decoded
            .map((item) => Product.fromJson(item as Map<String, dynamic>))
            .toList();
        return;
      }
    } catch (_) {
      // Fallback if rootBundle isn't initialised (e.g. in standalone unit tests)
    }

    _cachedProducts = _fallbackProducts();
  }

  @override
  Future<List<Product>> getAllProducts() async {
    await _ensureLoaded();
    return List.unmodifiable(_cachedProducts!);
  }

  @override
  Future<List<Product>> getProductsByCategory(ProductCategory category) async {
    await _ensureLoaded();
    return _cachedProducts!.where((p) => p.category == category).toList();
  }

  @override
  Future<Product?> getProductById(String id) async {
    await _ensureLoaded();
    for (final product in _cachedProducts!) {
      if (product.id == id) return product;
    }
    return null;
  }

  @override
  Future<List<Product>> searchAndFilter(ProductFilter filter) async {
    await _ensureLoaded();
    final normalizedQuery = filter.query.trim().toLowerCase();
    return _cachedProducts!.where((product) {
      if (filter.category != null && product.category != filter.category) {
        return false;
      }
      if (filter.brand != null &&
          filter.brand!.isNotEmpty &&
          product.brand.toLowerCase() != filter.brand!.toLowerCase()) {
        return false;
      }
      if (filter.maxPriceInr != null &&
          product.demoPriceInr > filter.maxPriceInr!) {
        return false;
      }
      if (filter.minRating != null && product.demoRating < filter.minRating!) {
        return false;
      }
      if (normalizedQuery.isNotEmpty) {
        final searchable = [
          product.name,
          product.brand,
          product.category.label,
          product.shortSummary,
          ...product.specifications.values,
        ].join(' ').toLowerCase();
        if (!searchable.contains(normalizedQuery)) {
          return false;
        }
      }
      return true;
    }).toList();
  }

  @override
  Future<List<String>> getAvailableBrands({ProductCategory? category}) async {
    await _ensureLoaded();
    final brands = _cachedProducts!
        .where((p) => category == null || p.category == category)
        .map((p) => p.brand)
        .toSet()
        .toList();
    brands.sort();
    return brands;
  }

  static AspectSentiment _aspect(
    String key,
    String label,
    int pos,
    int neu,
    int neg,
  ) {
    return AspectSentiment(
      aspectKey: key,
      aspectLabel: label,
      positiveCount: pos,
      neutralCount: neu,
      negativeCount: neg,
    );
  }

  static List<Product> _fallbackProducts() {
    return [
      // 5 Smartphones
      Product(
        id: 'sp_01',
        name: 'Apple iPhone 15',
        brand: 'Apple',
        category: ProductCategory.smartphones,
        imageAsset: 'assets/images/products/iphone_15.png',
        imageGallery: const ['assets/images/products/iphone_15.png'],
        demoPriceInr: 72900,
        demoRating: 4.6,
        demoReviewCount: 184,
        reviewCoverage: 0.91,
        isFeatured: true,
        isTrending: true,
        shortSummary: 'Compact flagship smartphone with dependable camera colour science.',
        specifications: const {
          'Display': '6.1-inch Super Retina XDR OLED (60 Hz)',
          'Processor': 'Apple A16 Bionic',
          'Rear Camera': '48 MP Main + 12 MP Ultra Wide',
          'Battery': 'All-day class (USB-C)',
          'Storage': '128 GB',
          'OS': 'iOS',
        },
        aspectSentiments: [
          _aspect('camera', 'Camera', 142, 18, 10),
          _aspect('battery', 'Battery', 96, 36, 28),
          _aspect('display', 'Display', 102, 34, 24),
          _aspect('performance', 'Performance', 138, 16, 8),
          _aspect('design', 'Design', 124, 20, 9),
          _aspect('build_quality', 'Build Quality', 131, 14, 7),
          _aspect('price', 'Price / Value', 48, 42, 68),
        ],
        strengths: const [
          'Daylight camera consistency',
          'Solid aluminium chassis',
        ],
        weaknesses: const [
          '60 Hz display refresh rate',
          'Slower charging speed',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sp_02',
        name: 'Samsung Galaxy S24',
        brand: 'Samsung',
        category: ProductCategory.smartphones,
        imageAsset: 'assets/images/products/galaxy_s24.png',
        imageGallery: const ['assets/images/products/galaxy_s24.png'],
        demoPriceInr: 74999,
        demoRating: 4.5,
        demoReviewCount: 162,
        reviewCoverage: 0.88,
        isFeatured: true,
        isTrending: false,
        shortSummary:
            'Bright 120 Hz AMOLED flagship with 3x optical telephoto camera.',
        specifications: const {
          'Display': '6.2-inch Dynamic AMOLED 2X, 120 Hz',
          'Processor': 'Exynos 2400',
          'Rear Camera': '50 MP + 10 MP Telephoto + 12 MP UW',
          'Battery': '4000 mAh class',
          'Storage': '128 GB / 256 GB',
          'OS': 'Android (One UI)',
        },
        aspectSentiments: [
          _aspect('camera', 'Camera', 112, 26, 14),
          _aspect('battery', 'Battery', 74, 38, 34),
          _aspect('display', 'Display', 138, 12, 6),
          _aspect('performance', 'Performance', 104, 30, 18),
          _aspect('design', 'Design', 126, 16, 8),
          _aspect('build_quality', 'Build Quality', 120, 18, 9),
          _aspect('price', 'Price / Value', 64, 38, 42),
        ],
        strengths: const [
          'Bright 120 Hz AMOLED panel',
          'Versatile 3x optical zoom',
        ],
        weaknesses: const ['Battery drains faster on 5G', '25 W charging rate'],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sp_03',
        name: 'Google Pixel 8',
        brand: 'Google',
        category: ProductCategory.smartphones,
        imageAsset: 'assets/images/products/pixel_8.png',
        imageGallery: const ['assets/images/products/pixel_8.png'],
        demoPriceInr: 62999,
        demoRating: 4.4,
        demoReviewCount: 148,
        reviewCoverage: 0.85,
        isFeatured: false,
        isTrending: true,
        shortSummary:
            'Computational photography leader with clean Pixel software.',
        specifications: const {
          'Display': '6.2-inch Actua OLED, 120 Hz',
          'Processor': 'Google Tensor G3',
          'Rear Camera': '50 MP Main + 12 MP Ultra Wide',
          'Battery': '4575 mAh',
          'Storage': '128 GB / 256 GB',
          'OS': 'Android (Pixel UI)',
        },
        aspectSentiments: [
          _aspect('camera', 'Camera', 132, 10, 6),
          _aspect('battery', 'Battery', 68, 35, 33),
          _aspect('display', 'Display', 110, 20, 10),
          _aspect('performance', 'Performance', 76, 36, 26),
          _aspect('design', 'Design', 108, 22, 8),
          _aspect('build_quality', 'Build Quality', 102, 24, 10),
          _aspect('price', 'Price / Value', 82, 30, 26),
        ],
        strengths: const [
          'Low-light still photography',
          'Clean Android experience',
        ],
        weaknesses: const [
          'Tensor G3 thermals under load',
          'No optical telephoto lens',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sp_04',
        name: 'OnePlus 12',
        brand: 'OnePlus',
        category: ProductCategory.smartphones,
        imageAsset: 'assets/images/products/oneplus_12.png',
        imageGallery: const ['assets/images/products/oneplus_12.png'],
        demoPriceInr: 64999,
        demoRating: 4.6,
        demoReviewCount: 175,
        reviewCoverage: 0.89,
        isFeatured: true,
        isTrending: true,
        shortSummary: 'Endurance and speed champion with 5400 mAh battery and 100 W charging.',
        specifications: const {
          'Display': '6.82-inch LTPO AMOLED, 120 Hz',
          'Processor': 'Snapdragon 8 Gen 3',
          'Rear Camera': '50 MP + 64 MP Periscope + 48 MP UW',
          'Battery': '5400 mAh + 100 W wired',
          'Storage': '256 GB',
          'OS': 'OxygenOS (Android)',
        },
        aspectSentiments: [
          _aspect('camera', 'Camera', 118, 28, 15),
          _aspect('battery', 'Battery', 150, 14, 6),
          _aspect('display', 'Display', 136, 18, 8),
          _aspect('performance', 'Performance', 152, 12, 5),
          _aspect('design', 'Design', 96, 36, 24),
          _aspect('build_quality', 'Build Quality', 124, 22, 10),
          _aspect('price', 'Price / Value', 128, 24, 12),
        ],
        strengths: const [
          'Excellent battery endurance',
          'Top-tier Snapdragon speed',
        ],
        weaknesses: const [
          'Large, heavier chassis',
          'Curved screen edge touches',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sp_05',
        name: 'Xiaomi 14',
        brand: 'Xiaomi',
        category: ProductCategory.smartphones,
        imageAsset: 'assets/images/products/xiaomi_14.png',
        imageGallery: const ['assets/images/products/xiaomi_14.png'],
        demoPriceInr: 69999,
        demoRating: 4.5,
        demoReviewCount: 132,
        reviewCoverage: 0.82,
        isFeatured: false,
        isTrending: false,
        shortSummary: 'Compact 6.36-inch flagship with triple 50 MP cameras.',
        specifications: const {
          'Display': '6.36-inch LTPO AMOLED, 120 Hz',
          'Processor': 'Snapdragon 8 Gen 3',
          'Rear Camera': '50 MP + 50 MP Telephoto + 50 MP UW',
          'Battery': '4610 mAh + 90 W wired',
          'Storage': '512 GB',
          'OS': 'HyperOS (Android)',
        },
        aspectSentiments: [
          _aspect('camera', 'Camera', 108, 14, 8),
          _aspect('battery', 'Battery', 88, 24, 14),
          _aspect('display', 'Display', 106, 14, 6),
          _aspect('performance', 'Performance', 112, 12, 6),
          _aspect('design', 'Design', 98, 18, 10),
          _aspect('build_quality', 'Build Quality', 100, 16, 8),
          _aspect('price', 'Price / Value', 76, 26, 22),
        ],
        strengths: const [
          'Versatile triple 50 MP system',
          'Compact one-handed grip',
        ],
        weaknesses: const [
          'HyperOS bloatware to remove',
          'Smaller battery capacity',
        ],
        sampleExcerpts: const [],
      ),

      // 5 Wireless Headphones
      Product(
        id: 'hp_01',
        name: 'Sony WH-1000XM5',
        brand: 'Sony',
        category: ProductCategory.headphones,
        imageAsset: 'assets/images/products/sony_wh1000xm5.png',
        imageGallery: const ['assets/images/products/sony_wh1000xm5.png'],
        demoPriceInr: 29990,
        demoRating: 4.7,
        demoReviewCount: 210,
        reviewCoverage: 0.93,
        isFeatured: true,
        isTrending: true,
        shortSummary: 'Industry-standard active noise cancelling headphones with lightweight comfort.',
        specifications: const {
          'Driver': '30 mm dynamic driver',
          'ANC': '8-mic Auto NC Optimizer',
          'Battery': 'Up to 30 hours (ANC on)',
          'Bluetooth': 'Bluetooth 5.2 (LDAC, AAC)',
          'Weight': '250 g',
          'Foldable': 'Swivel flat',
        },
        aspectSentiments: [
          _aspect('sound_quality', 'Sound Quality', 162, 28, 12),
          _aspect('comfort', 'Comfort', 148, 34, 20),
          _aspect('battery', 'Battery', 168, 22, 10),
          _aspect('connectivity', 'Connectivity', 154, 26, 14),
          _aspect('noise_cancellation', 'Noise Cancellation', 188, 14, 6),
          _aspect('build_quality', 'Build Quality', 120, 48, 30),
          _aspect('price', 'Price / Value', 98, 56, 44),
        ],
        strengths: const [
          'Class-leading noise cancellation',
          'Multipoint connectivity',
        ],
        weaknesses: const [
          'Ear cups do not fold inward',
          'Warm stock bass needs EQ',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'hp_02',
        name: 'Bose QuietComfort Ultra',
        brand: 'Bose',
        category: ProductCategory.headphones,
        imageAsset: 'assets/images/products/bose_qc_ultra.png',
        imageGallery: const ['assets/images/products/bose_qc_ultra.png'],
        demoPriceInr: 34900,
        demoRating: 4.6,
        demoReviewCount: 156,
        reviewCoverage: 0.87,
        isFeatured: true,
        isTrending: false,
        shortSummary: 'Plush comfort flagship ANC headphones with compact folding design.',
        specifications: const {
          'Driver': 'Custom transducer',
          'ANC': 'CustomTune ANC',
          'Battery': 'Up to 24 hours',
          'Bluetooth': 'Bluetooth 5.3',
          'Weight': '250 g',
          'Foldable': 'Yes, compact fold',
        },
        aspectSentiments: [
          _aspect('sound_quality', 'Sound Quality', 126, 20, 8),
          _aspect('comfort', 'Comfort', 142, 8, 4),
          _aspect('battery', 'Battery', 86, 38, 28),
          _aspect('connectivity', 'Connectivity', 102, 30, 20),
          _aspect('noise_cancellation', 'Noise Cancellation', 144, 8, 4),
          _aspect('build_quality', 'Build Quality', 122, 22, 10),
          _aspect('price', 'Price / Value', 62, 42, 48),
        ],
        strengths: const [
          'Superior ear cushion comfort',
          'Compact travel foldability',
        ],
        weaknesses: const [
          '24-hour battery is shorter than rivals',
          'Premium retail pricing',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'hp_03',
        name: 'JBL Tune 760NC',
        brand: 'JBL',
        category: ProductCategory.headphones,
        imageAsset: 'assets/images/products/jbl_tune_760nc.png',
        imageGallery: const ['assets/images/products/jbl_tune_760nc.png'],
        demoPriceInr: 5499,
        demoRating: 4.2,
        demoReviewCount: 135,
        reviewCoverage: 0.76,
        isFeatured: false,
        isTrending: false,
        shortSummary:
            'Budget-friendly over-ear ANC with punchy bass and long battery.',
        specifications: const {
          'Driver': '40 mm dynamic driver',
          'ANC': 'Active Noise Cancelling',
          'Battery': 'Up to 35 hours (ANC on)',
          'Bluetooth': 'Bluetooth 5.0 (multipoint)',
          'Weight': '220 g',
          'Foldable': 'Yes',
        },
        aspectSentiments: [
          _aspect('sound_quality', 'Sound Quality', 84, 32, 16),
          _aspect('comfort', 'Comfort', 64, 38, 30),
          _aspect('battery', 'Battery', 108, 18, 6),
          _aspect('connectivity', 'Connectivity', 82, 30, 18),
          _aspect('noise_cancellation', 'Noise Cancellation', 58, 44, 28),
          _aspect('build_quality', 'Build Quality', 70, 40, 22),
          _aspect('price', 'Price / Value', 112, 14, 6),
        ],
        strengths: const [
          'Affordable price with folding design',
          'Multipoint pairing support',
        ],
        weaknesses: const [
          'Smaller ear cups feel snug',
          'ANC only blocks low rumbles',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'hp_04',
        name: 'Sennheiser Momentum 4 Wireless',
        brand: 'Sennheiser',
        category: ProductCategory.headphones,
        imageAsset: 'assets/images/products/sennheiser_momentum_4.png',
        imageGallery: const [
          'assets/images/products/sennheiser_momentum_4.png',
        ],
        demoPriceInr: 26990,
        demoRating: 4.6,
        demoReviewCount: 152,
        reviewCoverage: 0.86,
        isFeatured: true,
        isTrending: true,
        shortSummary: 'Audiophile-tuned wireless headphones with massive 60-hour battery life.',
        specifications: const {
          'Driver': '42 mm dynamic transducer',
          'ANC': 'Adaptive Noise Cancellation',
          'Battery': 'Up to 60 hours',
          'Bluetooth': 'Bluetooth 5.2 (aptX Adaptive)',
          'Weight': '293 g',
          'Foldable': 'Swivel flat',
        },
        aspectSentiments: [
          _aspect('sound_quality', 'Sound Quality', 142, 8, 2),
          _aspect('comfort', 'Comfort', 118, 22, 10),
          _aspect('battery', 'Battery', 146, 4, 2),
          _aspect('connectivity', 'Connectivity', 108, 26, 14),
          _aspect('noise_cancellation', 'Noise Cancellation', 104, 32, 14),
          _aspect('build_quality', 'Build Quality', 112, 26, 10),
          _aspect('price', 'Price / Value', 114, 24, 12),
        ],
        strengths: const [
          'Clean detailed soundstage',
          'Exceptional 60-hour endurance',
        ],
        weaknesses: const [
          'ANC is milder than Sony XM5',
          'Sensitive touch panel',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'hp_05',
        name: 'boAt Rockerz 551ANC',
        brand: 'boAt',
        category: ProductCategory.headphones,
        imageAsset: 'assets/images/products/boat_rockerz_551anc.png',
        imageGallery: const ['assets/images/products/boat_rockerz_551anc.png'],
        demoPriceInr: 2999,
        demoRating: 4.1,
        demoReviewCount: 48,
        reviewCoverage: 0.34,
        isFeatured: false,
        isTrending: false,
        shortSummary: 'Ultra-budget ANC headphones; triggers insufficient-evidence safeguard.',
        specifications: const {
          'Driver': '40 mm dynamic driver',
          'ANC': 'Hybrid ANC',
          'Battery': 'Up to 70 hours (ANC on)',
          'Bluetooth': 'Bluetooth 5.2',
          'Weight': '240 g',
          'Charging': 'ASAP Fast Charge',
        },
        aspectSentiments: [
          _aspect('sound_quality', 'Sound Quality', 26, 12, 8),
          _aspect('comfort', 'Comfort', 24, 14, 8),
          _aspect('battery', 'Battery', 38, 6, 2),
          _aspect('connectivity', 'Connectivity', 28, 12, 6),
          _aspect('noise_cancellation', 'Noise Cancellation', 18, 16, 12),
          _aspect('build_quality', 'Build Quality', 20, 16, 10),
          _aspect('price', 'Price / Value', 36, 8, 4),
        ],
        strengths: const ['Low entry price point', 'Long battery runtime'],
        weaknesses: const ['Low demo review coverage (34%)', 'Plastic creaks'],
        sampleExcerpts: const [],
      ),

      // 5 Smartwatches
      Product(
        id: 'sw_01',
        name: 'Noise ColorFit Pro 5',
        brand: 'Noise',
        category: ProductCategory.smartwatches,
        imageAsset: 'assets/images/products/noise_colorfit_pro_5.png',
        imageGallery: const ['assets/images/products/noise_colorfit_pro_5.png'],
        demoPriceInr: 3999,
        demoRating: 4.3,
        demoReviewCount: 128,
        reviewCoverage: 0.78,
        isFeatured: false,
        isTrending: true,
        shortSummary: 'Budget AMOLED smartwatch with rotating crown and Bluetooth calling.',
        specifications: const {
          'Display': '1.85-inch AMOLED, 600 nits',
          'Battery': 'Up to 7 days',
          'Connectivity': 'Bluetooth 5.3 + BT Calling',
          'Sensors': 'Heart rate, SpO2, Sleep',
          'Water Resistance': 'IP68',
        },
        aspectSentiments: [
          _aspect('display', 'Display', 98, 18, 8),
          _aspect('battery', 'Battery', 90, 22, 12),
          _aspect('fitness_tracking', 'Fitness Tracking', 68, 34, 20),
          _aspect('comfort', 'Comfort', 92, 20, 10),
          _aspect('connectivity', 'Connectivity', 74, 28, 20),
          _aspect('build_quality', 'Build Quality', 82, 28, 12),
          _aspect('price', 'Price / Value', 104, 14, 6),
        ],
        strengths: const [
          'Vivid AMOLED display with crown',
          'Multi-day battery life',
        ],
        weaknesses: const [
          'Fitness tracking is approximate',
          'No standalone GPS',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sw_02',
        name: 'boAt Wave Sigma',
        brand: 'boAt',
        category: ProductCategory.smartwatches,
        imageAsset: 'assets/images/products/boat_wave_sigma.png',
        imageGallery: const ['assets/images/products/boat_wave_sigma.png'],
        demoPriceInr: 1499,
        demoRating: 4.0,
        demoReviewCount: 112,
        reviewCoverage: 0.72,
        isFeatured: false,
        isTrending: false,
        shortSummary: 'Large 2.01-inch HD screen budget smartwatch with Bluetooth calling.',
        specifications: const {
          'Display': '2.01-inch HD Display',
          'Battery': 'Up to 5 days',
          'Connectivity': 'Bluetooth Calling',
          'Sensors': 'Heart rate, SpO2',
          'Water Resistance': 'IP67',
        },
        aspectSentiments: [
          _aspect('display', 'Display', 62, 28, 20),
          _aspect('battery', 'Battery', 64, 26, 18),
          _aspect('fitness_tracking', 'Fitness Tracking', 46, 36, 26),
          _aspect('comfort', 'Comfort', 78, 22, 10),
          _aspect('connectivity', 'Connectivity', 60, 28, 20),
          _aspect('build_quality', 'Build Quality', 52, 34, 22),
          _aspect('price', 'Price / Value', 96, 10, 4),
        ],
        strengths: const ['Low entry price at ₹1,499', 'Large indoor screen'],
        weaknesses: const [
          'TFT panel washes out in sunlight',
          'Basic plastic case',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sw_03',
        name: 'Fastrack Revoltt FS1',
        brand: 'Fastrack',
        category: ProductCategory.smartwatches,
        imageAsset: 'assets/images/products/fastrack_revoltt_fs1.png',
        imageGallery: const ['assets/images/products/fastrack_revoltt_fs1.png'],
        demoPriceInr: 2495,
        demoRating: 4.2,
        demoReviewCount: 119,
        reviewCoverage: 0.75,
        isFeatured: false,
        isTrending: false,
        shortSummary:
            'Fast-charging everyday smartwatch with 1.83-inch display.',
        specifications: const {
          'Display': '1.83-inch UltraVU Display',
          'Battery': 'Up to 7 days + NitroFast',
          'Connectivity': 'SingleSync BT Calling',
          'Sensors': '24x7 HR, SpO2',
          'Water Resistance': 'IP68',
        },
        aspectSentiments: [
          _aspect('display', 'Display', 76, 24, 14),
          _aspect('battery', 'Battery', 84, 20, 10),
          _aspect('fitness_tracking', 'Fitness Tracking', 62, 32, 20),
          _aspect('comfort', 'Comfort', 86, 20, 8),
          _aspect('connectivity', 'Connectivity', 74, 24, 16),
          _aspect('build_quality', 'Build Quality', 78, 24, 12),
          _aspect('price', 'Price / Value', 92, 16, 6),
        ],
        strengths: const [
          'Reliable brand build finish',
          'Quick top-up charging',
        ],
        weaknesses: const ['LCD panel instead of AMOLED', 'No standalone GPS'],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sw_04',
        name: 'Samsung Galaxy Watch6',
        brand: 'Samsung',
        category: ProductCategory.smartwatches,
        imageAsset: 'assets/images/products/galaxy_watch6.png',
        imageGallery: const ['assets/images/products/galaxy_watch6.png'],
        demoPriceInr: 24999,
        demoRating: 4.5,
        demoReviewCount: 154,
        reviewCoverage: 0.87,
        isFeatured: true,
        isTrending: true,
        shortSummary: 'Full Wear OS smartwatch with sapphire crystal AMOLED and BIA body sensor.',
        specifications: const {
          'Display': '1.5-inch Sapphire Super AMOLED',
          'Battery': 'Up to 40 hours',
          'Connectivity': 'Wi-Fi, BT 5.3, NFC, GPS',
          'Sensors': 'BIA Body Composition, HR, ECG',
          'Water Resistance': '5ATM + IP68',
          'OS': 'Wear OS by Samsung',
        },
        aspectSentiments: [
          _aspect('display', 'Display', 138, 10, 4),
          _aspect('battery', 'Battery', 62, 42, 46),
          _aspect('fitness_tracking', 'Fitness Tracking', 122, 20, 8),
          _aspect('comfort', 'Comfort', 124, 18, 8),
          _aspect('connectivity', 'Connectivity', 130, 14, 6),
          _aspect('build_quality', 'Build Quality', 136, 12, 4),
          _aspect('price', 'Price / Value', 72, 40, 36),
        ],
        strengths: const [
          'Brilliant sapphire AMOLED screen',
          'Rich Wear OS app ecosystem',
        ],
        weaknesses: const [
          'Daily charging required (1.5 days max)',
          'Android only',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'sw_05',
        name: 'Amazfit GTR 4',
        brand: 'Amazfit',
        category: ProductCategory.smartwatches,
        imageAsset: 'assets/images/products/amazfit_gtr_4.png',
        imageGallery: const ['assets/images/products/amazfit_gtr_4.png'],
        demoPriceInr: 16999,
        demoRating: 4.5,
        demoReviewCount: 138,
        reviewCoverage: 0.83,
        isFeatured: false,
        isTrending: false,
        shortSummary: 'Dual-band GPS sports smartwatch boasting up to 14 days of battery life.',
        specifications: const {
          'Display': '1.43-inch AMOLED',
          'Battery': 'Up to 14 days',
          'Connectivity': 'Dual-band GPS, Bluetooth 5.0, Wi-Fi',
          'Sensors': 'BioTracker 4.0 PPG, Altimeter',
          'Water Resistance': '5ATM',
          'OS': 'Zepp OS',
        },
        aspectSentiments: [
          _aspect('display', 'Display', 112, 16, 6),
          _aspect('battery', 'Battery', 126, 8, 2),
          _aspect('fitness_tracking', 'Fitness Tracking', 114, 16, 6),
          _aspect('comfort', 'Comfort', 110, 18, 6),
          _aspect('connectivity', 'Connectivity', 100, 24, 10),
          _aspect('build_quality', 'Build Quality', 112, 18, 6),
          _aspect('price', 'Price / Value', 98, 24, 12),
        ],
        strengths: const [
          'Exceptional two-week battery life',
          'Accurate dual-band GPS mapping',
        ],
        weaknesses: const [
          'Fewer apps than Wear OS',
          'Limited notification replies',
        ],
        sampleExcerpts: const [],
      ),

      // 5 Laptops
      Product(
        id: 'lp_01',
        name: 'Dell Inspiron 15',
        brand: 'Dell',
        category: ProductCategory.laptops,
        imageAsset: 'assets/images/products/dell_inspiron_15.png',
        imageGallery: const ['assets/images/products/dell_inspiron_15.png'],
        demoPriceInr: 54990,
        demoRating: 4.3,
        demoReviewCount: 146,
        reviewCoverage: 0.81,
        isFeatured: false,
        isTrending: false,
        shortSummary: 'Solid everyday productivity laptop with 120 Hz screen and full keyboard.',
        specifications: const {
          'Display': '15.6-inch FHD 120 Hz WVA',
          'Processor': 'Intel Core i5 (13th Gen)',
          'Memory & Storage': '16 GB RAM / 512 GB SSD',
          'Battery': '41 Whr (~5-6 hrs)',
          'Weight': '1.65 kg',
          'OS': 'Windows 11 Home',
        },
        aspectSentiments: [
          _aspect('performance', 'Performance', 106, 24, 12),
          _aspect('display', 'Display', 74, 40, 28),
          _aspect('battery', 'Battery', 68, 42, 32),
          _aspect('keyboard_trackpad', 'Keyboard & Trackpad', 110, 22, 10),
          _aspect('thermals', 'Thermals', 90, 34, 18),
          _aspect('build_quality', 'Build Quality', 94, 32, 16),
          _aspect('price', 'Price / Value', 96, 28, 18),
        ],
        strengths: const [
          'Comfortable full keyboard with numpad',
          'Smooth 120 Hz screen',
        ],
        weaknesses: const [
          'Average 250-nit outdoor brightness',
          'Average battery runtime',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'lp_02',
        name: 'HP Pavilion 15',
        brand: 'HP',
        category: ProductCategory.laptops,
        imageAsset: 'assets/images/products/hp_pavilion_15.png',
        imageGallery: const ['assets/images/products/hp_pavilion_15.png'],
        demoPriceInr: 59990,
        demoRating: 4.4,
        demoReviewCount: 158,
        reviewCoverage: 0.84,
        isFeatured: true,
        isTrending: false,
        shortSummary: 'Sleek metal-lid thin-and-light laptop with B&O speakers and fast charge.',
        specifications: const {
          'Display': '15.6-inch FHD IPS Anti-Glare',
          'Processor': 'AMD Ryzen 5 / Core i5',
          'Memory & Storage': '16 GB RAM / 512 GB SSD',
          'Battery': '41 Whr + Fast Charge',
          'Weight': '1.75 kg',
          'OS': 'Windows 11 Home',
        },
        aspectSentiments: [
          _aspect('performance', 'Performance', 118, 24, 12),
          _aspect('display', 'Display', 96, 36, 22),
          _aspect('battery', 'Battery', 88, 38, 28),
          _aspect('keyboard_trackpad', 'Keyboard & Trackpad', 114, 28, 12),
          _aspect('thermals', 'Thermals', 92, 36, 24),
          _aspect('build_quality', 'Build Quality', 116, 26, 12),
          _aspect('price', 'Price / Value', 98, 32, 24),
        ],
        strengths: const [
          'Attractive metallic lid finish',
          'Fast 50% battery charging in 45 min',
        ],
        weaknesses: const [
          'Standard 60 Hz color gamut',
          'Audible fans under load',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'lp_03',
        name: 'ASUS Vivobook 16',
        brand: 'ASUS',
        category: ProductCategory.laptops,
        imageAsset: 'assets/images/products/asus_vivobook_16.png',
        imageGallery: const ['assets/images/products/asus_vivobook_16.png'],
        demoPriceInr: 56990,
        demoRating: 4.5,
        demoReviewCount: 149,
        reviewCoverage: 0.85,
        isFeatured: true,
        isTrending: true,
        shortSummary: 'Tall 16:10 productivity workspace laptop powered by Intel H-series silicon.',
        specifications: const {
          'Display': '16-inch FHD+ 16:10 IPS',
          'Processor': 'Intel Core i5 H-Series',
          'Memory & Storage': '16 GB RAM / 512 GB SSD',
          'Battery': '42 Whr',
          'Weight': '1.88 kg',
          'OS': 'Windows 11 Home',
        },
        aspectSentiments: [
          _aspect('performance', 'Performance', 124, 16, 6),
          _aspect('display', 'Display', 116, 20, 10),
          _aspect('battery', 'Battery', 76, 42, 28),
          _aspect('keyboard_trackpad', 'Keyboard & Trackpad', 116, 20, 10),
          _aspect('thermals', 'Thermals', 98, 32, 16),
          _aspect('build_quality', 'Build Quality', 104, 28, 14),
          _aspect('price', 'Price / Value', 118, 20, 8),
        ],
        strengths: const [
          'Roomy 16:10 aspect ratio for code',
          'Powerful H-series processor',
        ],
        weaknesses: const [
          'Battery life lasts around 5 hours',
          'Moderate speaker loudness',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'lp_04',
        name: 'Lenovo IdeaPad Slim 5',
        brand: 'Lenovo',
        category: ProductCategory.laptops,
        imageAsset: 'assets/images/products/lenovo_ideapad_slim_5.png',
        imageGallery: const [
          'assets/images/products/lenovo_ideapad_slim_5.png',
        ],
        demoPriceInr: 62990,
        demoRating: 4.6,
        demoReviewCount: 164,
        reviewCoverage: 0.89,
        isFeatured: true,
        isTrending: true,
        shortSummary: 'All-metal premium ultraportable with bright 16:10 screen and 9-hr battery.',
        specifications: const {
          'Display': '14-inch WUXGA 16:10 IPS (300 nits)',
          'Processor': 'AMD Ryzen 7 / Core Ultra 5',
          'Memory & Storage': '16 GB LPDDR5 / 512 GB SSD',
          'Battery': '56.6 Whr (~9 hrs)',
          'Weight': '1.46 kg',
          'OS': 'Windows 11 Home',
        },
        aspectSentiments: [
          _aspect('performance', 'Performance', 134, 20, 6),
          _aspect('display', 'Display', 128, 22, 10),
          _aspect('battery', 'Battery', 132, 20, 8),
          _aspect('keyboard_trackpad', 'Keyboard & Trackpad', 140, 14, 6),
          _aspect('thermals', 'Thermals', 122, 26, 12),
          _aspect('build_quality', 'Build Quality', 136, 18, 6),
          _aspect('price', 'Price / Value', 116, 28, 16),
        ],
        strengths: const [
          'Sturdy metal chassis and great keyboard',
          'Long 9-hour battery life',
        ],
        weaknesses: const [
          'Soldered non-upgradeable RAM',
          'Single standard USB-A port',
        ],
        sampleExcerpts: const [],
      ),
      Product(
        id: 'lp_05',
        name: 'Acer Aspire 5',
        brand: 'Acer',
        category: ProductCategory.laptops,
        imageAsset: 'assets/images/products/acer_aspire_5.png',
        imageGallery: const ['assets/images/products/acer_aspire_5.png'],
        demoPriceInr: 48990,
        demoRating: 4.2,
        demoReviewCount: 124,
        reviewCoverage: 0.77,
        isFeatured: false,
        isTrending: false,
        shortSummary: 'Budget productivity laptop with dual upgrade slots and Thunderbolt 4.',
        specifications: const {
          'Display': '15.6-inch FHD IPS',
          'Processor': 'Intel Core i5 (13th Gen)',
          'Memory & Storage': '16 GB RAM / 512 GB SSD',
          'Battery': '50 Whr',
          'Weight': '1.78 kg',
          'OS': 'Windows 11 Home',
        },
        aspectSentiments: [
          _aspect('performance', 'Performance', 88, 24, 10),
          _aspect('display', 'Display', 58, 38, 24),
          _aspect('battery', 'Battery', 72, 32, 18),
          _aspect('keyboard_trackpad', 'Keyboard & Trackpad', 78, 28, 14),
          _aspect('thermals', 'Thermals', 76, 30, 16),
          _aspect('build_quality', 'Build Quality', 70, 34, 18),
          _aspect('price', 'Price / Value', 102, 14, 6),
        ],
        strengths: const [
          'Excellent port selection with Thunderbolt 4',
          'Upgradeable RAM & SSD',
        ],
        weaknesses: const [
          '45% NTSC screen colours are plain',
          'Plastic lower casing',
        ],
        sampleExcerpts: const [],
      ),
    ];
  }
}
