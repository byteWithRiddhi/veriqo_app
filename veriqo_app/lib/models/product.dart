import 'package:material_ui/material_ui.dart';

/// Product categories supported by Veriqo.
enum ProductCategory {
  smartphones(
    id: 'smartphones',
    label: 'Smartphones',
    shortLabel: 'Phones',
    icon: Icons.smartphone_rounded,
  ),
  headphones(
    id: 'headphones',
    label: 'Wireless Headphones',
    shortLabel: 'Audio',
    icon: Icons.headphones_rounded,
  ),
  smartwatches(
    id: 'smartwatches',
    label: 'Smartwatches',
    shortLabel: 'Watches',
    icon: Icons.watch_rounded,
  ),
  laptops(
    id: 'laptops',
    label: 'Laptops',
    shortLabel: 'Laptops',
    icon: Icons.laptop_mac_rounded,
  ),
  skincare(
    id: 'skincare',
    label: 'Skincare & Beauty',
    shortLabel: 'Skincare',
    icon: Icons.spa_rounded,
  );

  const ProductCategory({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.icon,
  });

  final String id;
  final String label;
  final String shortLabel;
  final IconData icon;

  /// Subfolder under assets/images/products/ for this category.
  String get imageFolder {
    switch (this) {
      case ProductCategory.smartphones:
        return 'smartphones';
      case ProductCategory.headphones:
        return 'audio';
      case ProductCategory.smartwatches:
        return 'watches';
      case ProductCategory.laptops:
        return 'laptops';
      case ProductCategory.skincare:
        return 'skincare';
    }
  }

  static ProductCategory fromId(String id) {
    for (final category in ProductCategory.values) {
      if (category.id == id) return category;
    }
    return ProductCategory.smartphones;
  }

  /// Canonical product aspects analysed for each category.
  List<AspectDefinition> get aspectDefinitions {
    switch (this) {
      case ProductCategory.smartphones:
        return const [
          AspectDefinition(key: 'camera', label: 'Camera'),
          AspectDefinition(key: 'battery', label: 'Battery'),
          AspectDefinition(key: 'display', label: 'Display'),
          AspectDefinition(key: 'performance', label: 'Performance'),
          AspectDefinition(key: 'design', label: 'Design'),
          AspectDefinition(key: 'build_quality', label: 'Build Quality'),
          AspectDefinition(key: 'price', label: 'Price / Value'),
        ];
      case ProductCategory.headphones:
        return const [
          AspectDefinition(key: 'sound_quality', label: 'Sound Quality'),
          AspectDefinition(key: 'comfort', label: 'Comfort'),
          AspectDefinition(key: 'battery', label: 'Battery'),
          AspectDefinition(key: 'connectivity', label: 'Connectivity'),
          AspectDefinition(
            key: 'noise_cancellation',
            label: 'Noise Cancellation',
          ),
          AspectDefinition(key: 'build_quality', label: 'Build Quality'),
          AspectDefinition(key: 'price', label: 'Price / Value'),
        ];
      case ProductCategory.smartwatches:
        return const [
          AspectDefinition(key: 'display', label: 'Display'),
          AspectDefinition(key: 'battery', label: 'Battery'),
          AspectDefinition(key: 'fitness_tracking', label: 'Fitness Tracking'),
          AspectDefinition(key: 'comfort', label: 'Comfort'),
          AspectDefinition(key: 'connectivity', label: 'Connectivity'),
          AspectDefinition(key: 'build_quality', label: 'Build Quality'),
          AspectDefinition(key: 'price', label: 'Price / Value'),
        ];
      case ProductCategory.laptops:
        return const [
          AspectDefinition(key: 'performance', label: 'Performance'),
          AspectDefinition(key: 'display', label: 'Display'),
          AspectDefinition(key: 'battery', label: 'Battery'),
          AspectDefinition(
            key: 'keyboard_trackpad',
            label: 'Keyboard & Trackpad',
          ),
          AspectDefinition(key: 'thermals', label: 'Thermals'),
          AspectDefinition(key: 'build_quality', label: 'Build Quality'),
          AspectDefinition(key: 'price', label: 'Price / Value'),
        ];
      case ProductCategory.skincare:
        return const [
          AspectDefinition(key: 'texture', label: 'Texture'),
          AspectDefinition(key: 'absorption', label: 'Absorption'),
          AspectDefinition(key: 'hydration', label: 'Hydration'),
          AspectDefinition(key: 'moisturization', label: 'Moisturization'),
          AspectDefinition(key: 'fragrance', label: 'Fragrance'),
          AspectDefinition(key: 'skin_feel', label: 'Skin Feel'),
          AspectDefinition(
            key: 'irritation_experience',
            label: 'Irritation Experience',
          ),
          AspectDefinition(key: 'acne_experience', label: 'Acne Experience'),
          AspectDefinition(key: 'packaging', label: 'Packaging'),
          AspectDefinition(
            key: 'ingredient_experience',
            label: 'Ingredient Experience',
          ),
          AspectDefinition(key: 'value_for_money', label: 'Value for Money'),
        ];
    }
  }
}

/// Metadata definition for a single product aspect.
class AspectDefinition {
  const AspectDefinition({required this.key, required this.label});

  final String key;
  final String label;
}

/// Aggregated sentiment counts for one product aspect.
class AspectSentiment {
  const AspectSentiment({
    required this.aspectKey,
    required this.aspectLabel,
    required this.positiveCount,
    required this.neutralCount,
    required this.negativeCount,
  });

  factory AspectSentiment.fromJson(Map<String, dynamic> json) {
    return AspectSentiment(
      aspectKey: json['aspectKey'] as String? ?? '',
      aspectLabel: json['aspectLabel'] as String? ?? '',
      positiveCount: (json['positiveCount'] as num?)?.toInt() ?? 0,
      neutralCount: (json['neutralCount'] as num?)?.toInt() ?? 0,
      negativeCount: (json['negativeCount'] as num?)?.toInt() ?? 0,
    );
  }

  final String aspectKey;
  final String aspectLabel;
  final int positiveCount;
  final int neutralCount;
  final int negativeCount;

  Map<String, dynamic> toJson() => {
    'aspectKey': aspectKey,
    'aspectLabel': aspectLabel,
    'positiveCount': positiveCount,
    'neutralCount': neutralCount,
    'negativeCount': negativeCount,
  };

  int get totalMentions => positiveCount + neutralCount + negativeCount;

  double get positiveShare =>
      totalMentions == 0 ? 0.0 : positiveCount / totalMentions;

  double get neutralShare =>
      totalMentions == 0 ? 0.0 : neutralCount / totalMentions;

  double get negativeShare =>
      totalMentions == 0 ? 0.0 : negativeCount / totalMentions;

  /// Interpretable 0-100 aspect sentiment index:
  /// positive = 1.0, neutral = 0.5, negative = 0.0.
  double get scoreOutOf100 {
    if (totalMentions == 0) return 0.0;
    final weighted = (positiveCount * 1.0) + (neutralCount * 0.5);
    return (weighted / totalMentions) * 100.0;
  }
}

/// Sample demonstration review excerpt with provenance metadata.
class DemoReviewExcerpt {
  const DemoReviewExcerpt({
    required this.reviewId,
    required this.aspectKey,
    required this.sentimentLabel,
    required this.excerpt,
    required this.sourceLabel,
    required this.reviewDate,
    this.isSynthetic = true,
  });

  factory DemoReviewExcerpt.fromJson(Map<String, dynamic> json) {
    return DemoReviewExcerpt(
      reviewId: json['reviewId'] as String? ?? '',
      aspectKey: json['aspectKey'] as String? ?? '',
      sentimentLabel: json['sentimentLabel'] as String? ?? 'Neutral',
      excerpt: json['excerpt'] as String? ?? '',
      sourceLabel: json['sourceLabel'] as String? ?? 'Synthetic Demo Sample',
      reviewDate: json['reviewDate'] as String? ?? '',
      isSynthetic: json['isSynthetic'] as bool? ?? true,
    );
  }

  final String reviewId;
  final String aspectKey;
  final String sentimentLabel;
  final String excerpt;
  final String sourceLabel;
  final String reviewDate;
  final bool isSynthetic;

  Map<String, dynamic> toJson() => {
    'reviewId': reviewId,
    'aspectKey': aspectKey,
    'sentimentLabel': sentimentLabel,
    'excerpt': excerpt,
    'sourceLabel': sourceLabel,
    'reviewDate': reviewDate,
    'isSynthetic': isSynthetic,
  };
}

/// Core product entity for Veriqo with JSON serialization ready for Flask API.
class Product {
  const Product({
    required this.id,
    required this.name,
    required this.brand,
    required this.category,
    required this.imageAsset,
    required this.imageGallery,
    required this.demoPriceInr,
    required this.demoRating,
    required this.demoReviewCount,
    required this.reviewCoverage,
    required this.shortSummary,
    required this.specifications,
    required this.aspectSentiments,
    required this.strengths,
    required this.weaknesses,
    required this.sampleExcerpts,
    this.subType,
    this.isFeatured = false,
    this.isTrending = false,
    this.dataSourceLabel = 'Synthetic Demo Dataset',
    this.isDemonstrationData = true,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final primaryImage = json['image'] as String? ?? '';
    final galleryRaw = (json['imageGallery'] as List<dynamic>?)
        ?.map((e) => e.toString())
        .where((e) => e.isNotEmpty)
        .toList();
    final gallery = (galleryRaw != null && galleryRaw.isNotEmpty)
        ? galleryRaw
        : (primaryImage.isNotEmpty ? [primaryImage] : <String>[]);

    final specsMap = <String, String>{};
    final rawSpecs = json['specifications'];
    if (rawSpecs is Map) {
      for (final entry in rawSpecs.entries) {
        specsMap[entry.key.toString()] = entry.value.toString();
      }
    }

    return Product(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      brand: json['brand'] as String? ?? '',
      category: ProductCategory.fromId(json['category'] as String? ?? ''),
      imageAsset: primaryImage,
      imageGallery: gallery,
      demoPriceInr: (json['price'] as num?)?.toInt() ?? 0,
      demoRating: (json['rating'] as num?)?.toDouble() ?? 0.0,
      demoReviewCount: (json['reviewCount'] as num?)?.toInt() ?? 0,
      reviewCoverage: (json['reviewCoverage'] as num?)?.toDouble() ?? 0.0,
      shortSummary: json['description'] as String? ?? '',
      specifications: specsMap,
      aspectSentiments:
          (json['aspectSentiments'] as List<dynamic>?)
              ?.map((e) => AspectSentiment.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
      strengths:
          (json['strengths'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      weaknesses:
          (json['weaknesses'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      sampleExcerpts:
          (json['reviewSamples'] as List<dynamic>?)
              ?.map(
                (e) => DemoReviewExcerpt.fromJson(e as Map<String, dynamic>),
              )
              .toList() ??
          const [],
      isFeatured: json['isFeatured'] as bool? ?? false,
      isTrending: json['isTrending'] as bool? ?? false,
      subType: json['sub_type'] as String?,
      dataSourceLabel:
          json['dataSourceLabel'] as String? ?? 'Synthetic Demo Dataset',
      isDemonstrationData: json['isDemonstrationData'] as bool? ?? true,
    );
  }

  final String id;
  final String name;
  final String brand;
  final ProductCategory category;
  final String? subType;
  final String imageAsset;
  final List<String> imageGallery;
  final int demoPriceInr;
  final double demoRating;
  final int demoReviewCount;
  final double reviewCoverage;
  final String shortSummary;
  final Map<String, String> specifications;
  final List<AspectSentiment> aspectSentiments;
  final List<String> strengths;
  final List<String> weaknesses;
  final List<DemoReviewExcerpt> sampleExcerpts;
  final bool isFeatured;
  final bool isTrending;
  final String dataSourceLabel;
  final bool isDemonstrationData;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'brand': brand,
    'category': category.id,
    'sub_type': subType,
    'image': imageAsset,
    'imageGallery': imageGallery,
    'price': demoPriceInr,
    'rating': demoRating,
    'reviewCount': demoReviewCount,
    'reviewCoverage': reviewCoverage,
    'description': shortSummary,
    'specifications': specifications,
    'aspectSentiments': aspectSentiments.map((a) => a.toJson()).toList(),
    'strengths': strengths,
    'weaknesses': weaknesses,
    'reviewSamples': sampleExcerpts.map((r) => r.toJson()).toList(),
    'isFeatured': isFeatured,
    'isTrending': isTrending,
    'dataSourceLabel': dataSourceLabel,
    'isDemonstrationData': isDemonstrationData,
  };

  int get overallPositiveCount =>
      aspectSentiments.fold(0, (sum, a) => sum + a.positiveCount);

  int get overallNeutralCount =>
      aspectSentiments.fold(0, (sum, a) => sum + a.neutralCount);

  int get overallNegativeCount =>
      aspectSentiments.fold(0, (sum, a) => sum + a.negativeCount);

  int get totalAspectMentions =>
      overallPositiveCount + overallNeutralCount + overallNegativeCount;

  /// Safeguard threshold: requires >= 40% review coverage before scoring.
  bool get hasSufficientEvidence => reviewCoverage >= 0.40;

  AspectSentiment? sentimentFor(String aspectKey) {
    for (final aspect in aspectSentiments) {
      if (aspect.aspectKey == aspectKey) return aspect;
    }
    return null;
  }

  String get formattedDemoPriceInr => formatInr(demoPriceInr);

  static String formatInr(int amount) {
    final raw = amount.toString();
    if (raw.length <= 3) return '₹$raw';
    final lastThree = raw.substring(raw.length - 3);
    var remaining = raw.substring(0, raw.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.insert(0, remaining);
    }
    return '₹${groups.join(',')},$lastThree';
  }
}

/// Persisted snapshot of a user comparison session.
class ComparisonRecord {
  const ComparisonRecord({
    required this.id,
    required this.category,
    required this.productIds,
    required this.savedAtIso,
  });

  factory ComparisonRecord.fromJson(Map<String, dynamic> json) {
    return ComparisonRecord(
      id: json['id'] as String? ?? '',
      category: ProductCategory.fromId(json['category'] as String? ?? ''),
      productIds:
          (json['productIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      savedAtIso: json['savedAtIso'] as String? ?? '',
    );
  }

  final String id;
  final ProductCategory category;
  final List<String> productIds;
  final String savedAtIso;

  Map<String, dynamic> toJson() => {
    'id': id,
    'category': category.id,
    'productIds': productIds,
    'savedAtIso': savedAtIso,
  };
}

/// Local demonstration user profile (no passwords or live auth tokens stored).
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.phone,
    required this.address,
  });

  factory UserProfile.demoDefault() => const UserProfile(
    name: 'Aarav Sharma (Demo)',
    email: 'aarav.demo@veriqo.local',
    phone: '+91 98765 00000',
    address: 'MCA Research Lab, Pune, Maharashtra',
  );

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      name: json['name'] as String? ?? 'Demo User',
      email: json['email'] as String? ?? 'demo@veriqo.local',
      phone: json['phone'] as String? ?? '',
      address: json['address'] as String? ?? '',
    );
  }

  final String name;
  final String email;
  final String phone;
  final String address;

  UserProfile copyWith({
    String? name,
    String? email,
    String? phone,
    String? address,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      address: address ?? this.address,
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'email': email,
    'phone': phone,
    'address': address,
  };
}
