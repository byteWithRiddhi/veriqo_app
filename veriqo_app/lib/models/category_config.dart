import 'package:veriqo_app/models/product.dart';

/// Configurable category metadata and aspect definitions.
///
/// Allows new shopping categories (e.g. Fashion, Home Appliances, Kitchen)
/// to be registered from the backend API without rewriting UI widgets.
class CategoryConfig {
  const CategoryConfig({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.imageFolder,
    required this.placeholderAsset,
    required this.aspectDefinitions,
    required this.defaultWeights,
    this.extraAttributes = const [],
    this.subTypeAspects = const {},
  });

  factory CategoryConfig.fromJson(Map<String, dynamic> json) {
    final aspects =
        (json['aspects'] as List<dynamic>?)
            ?.map(
              (a) => AspectDefinition(
                key: a['aspect_key'] as String? ?? a['key'] as String? ?? '',
                label:
                    a['aspect_name'] as String? ?? a['label'] as String? ?? '',
              ),
            )
            .where((a) => a.key.isNotEmpty)
            .toList() ??
        const [];

    final rawWeights = <String, double>{};
    final weightsJson = json['default_weights'];
    if (weightsJson is Map) {
      for (final entry in weightsJson.entries) {
        if (entry.value is num) {
          rawWeights[entry.key.toString()] = (entry.value as num).toDouble();
        }
      }
    }

    final subTypes = <String, List<String>>{};
    final rawSub = json['sub_type_aspects'];
    if (rawSub is Map) {
      for (final entry in rawSub.entries) {
        if (entry.value is List) {
          subTypes[entry.key.toString()] = (entry.value as List)
              .map((e) => e.toString())
              .toList();
        }
      }
    }

    final id = json['slug'] as String? ?? json['id'] as String? ?? '';
    final folder =
        json['image_folder'] as String? ?? _defaultFolderForCategory(id);

    return CategoryConfig(
      id: id,
      label: json['category_name'] as String? ?? json['label'] as String? ?? id,
      shortLabel: json['short_label'] as String? ?? id,
      imageFolder: folder,
      placeholderAsset:
          json['placeholder_asset'] as String? ??
          'assets/images/placeholders/$folder.png',
      aspectDefinitions: aspects,
      defaultWeights: rawWeights,
      extraAttributes:
          (json['extra_attributes'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      subTypeAspects: subTypes,
    );
  }

  final String id;
  final String label;
  final String shortLabel;
  final String imageFolder;
  final String placeholderAsset;
  final List<AspectDefinition> aspectDefinitions;
  final Map<String, double> defaultWeights;
  final List<String> extraAttributes;
  final Map<String, List<String>> subTypeAspects;

  static String _defaultFolderForCategory(String id) {
    switch (id) {
      case 'headphones':
      case 'audio':
        return 'audio';
      case 'smartwatches':
      case 'watches':
        return 'watches';
      case 'smartphones':
      case 'laptops':
      case 'skincare':
        return id;
      default:
        return 'smartphones';
    }
  }
}

/// Central registry for product categories and configurable aspect schemas.
class CategoryRegistry {
  CategoryRegistry._();

  static final Map<String, CategoryConfig> _configs = {
    'smartphones': CategoryConfig(
      id: 'smartphones',
      label: 'Smartphones',
      shortLabel: 'Phones',
      imageFolder: 'smartphones',
      placeholderAsset: 'assets/images/placeholders/smartphones.png',
      aspectDefinitions: ProductCategory.smartphones.aspectDefinitions,
      defaultWeights: const {
        'camera': 30,
        'battery': 25,
        'display': 15,
        'performance': 15,
        'design': 5,
        'build_quality': 5,
        'price': 5,
      },
    ),
    'headphones': CategoryConfig(
      id: 'headphones',
      label: 'Wireless Headphones',
      shortLabel: 'Audio',
      imageFolder: 'audio',
      placeholderAsset: 'assets/images/placeholders/audio.png',
      aspectDefinitions: ProductCategory.headphones.aspectDefinitions,
      defaultWeights: const {
        'sound_quality': 30,
        'noise_cancellation': 25,
        'comfort': 15,
        'battery': 15,
        'connectivity': 5,
        'build_quality': 5,
        'price': 5,
      },
    ),
    'smartwatches': CategoryConfig(
      id: 'smartwatches',
      label: 'Smartwatches',
      shortLabel: 'Watches',
      imageFolder: 'watches',
      placeholderAsset: 'assets/images/placeholders/watches.png',
      aspectDefinitions: ProductCategory.smartwatches.aspectDefinitions,
      defaultWeights: const {
        'display': 25,
        'battery': 25,
        'fitness_tracking': 20,
        'comfort': 10,
        'connectivity': 10,
        'build_quality': 5,
        'price': 5,
      },
    ),
    'laptops': CategoryConfig(
      id: 'laptops',
      label: 'Laptops',
      shortLabel: 'Laptops',
      imageFolder: 'laptops',
      placeholderAsset: 'assets/images/placeholders/laptops.png',
      aspectDefinitions: ProductCategory.laptops.aspectDefinitions,
      defaultWeights: const {
        'performance': 30,
        'display': 20,
        'battery': 20,
        'keyboard_trackpad': 10,
        'thermals': 10,
        'build_quality': 5,
        'price': 5,
      },
      extraAttributes: const ['portability'],
    ),
    'skincare': CategoryConfig(
      id: 'skincare',
      label: 'Skincare & Beauty',
      shortLabel: 'Skincare',
      imageFolder: 'skincare',
      placeholderAsset: 'assets/images/placeholders/skincare.png',
      aspectDefinitions: ProductCategory.skincare.aspectDefinitions,
      defaultWeights: const {
        'texture': 15,
        'absorption': 15,
        'hydration': 15,
        'moisturization': 10,
        'fragrance': 10,
        'skin_feel': 10,
        'irritation_experience': 10,
        'acne_experience': 5,
        'packaging': 5,
        'ingredient_experience': 5,
        'value_for_money': 10,
      },
      extraAttributes: const [
        'white_cast',
        'greasiness',
        'sun_protection_experience',
        'eye_irritation_experience',
      ],
      subTypeAspects: const {
        'sunscreen': [
          'texture',
          'absorption',
          'white_cast',
          'greasiness',
          'sun_protection_experience',
          'eye_irritation_experience',
          'fragrance',
          'skin_feel',
          'irritation_experience',
          'packaging',
          'value_for_money',
        ],
        'serum': [
          'texture',
          'absorption',
          'hydration',
          'ingredient_experience',
          'irritation_experience',
          'acne_experience',
          'fragrance',
          'skin_feel',
          'packaging',
          'value_for_money',
        ],
        'moisturizer': [
          'texture',
          'absorption',
          'hydration',
          'moisturization',
          'skin_feel',
          'fragrance',
          'irritation_experience',
          'acne_experience',
          'packaging',
          'value_for_money',
        ],
        'cleanser': [
          'texture',
          'hydration',
          'fragrance',
          'skin_feel',
          'irritation_experience',
          'acne_experience',
          'packaging',
          'ingredient_experience',
          'value_for_money',
        ],
      },
    ),
  };

  static CategoryConfig forCategoryId(String id) {
    return _configs[id] ?? _configs['smartphones']!;
  }

  static CategoryConfig forCategory(ProductCategory category) {
    return forCategoryId(category.id);
  }

  static List<CategoryConfig> get all => List.unmodifiable(_configs.values);

  static void registerFromApi(List<CategoryConfig> remoteConfigs) {
    for (final cfg in remoteConfigs) {
      if (cfg.id.isNotEmpty) {
        _configs[cfg.id] = cfg;
      }
    }
  }
}
