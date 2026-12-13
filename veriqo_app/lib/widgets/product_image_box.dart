import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/models/product.dart';
import 'package:veriqo_app/theme/app_colors.dart';

/// Displays a product image asset using [product.imageAsset] or convention-based
/// category folders (`assets/images/products/<category>/<id>.png`), falling back
/// cleanly to category placeholder PNGs (`assets/images/placeholders/<category>.png`)
/// or a crisp local vector placeholder.
class ProductImageBox extends StatefulWidget {
  const ProductImageBox({
    super.key,
    required this.product,
    this.height = 120,
    this.width,
    this.borderRadius = 14,
  });

  final Product product;
  final double height;
  final double? width;
  final double borderRadius;

  @override
  State<ProductImageBox> createState() => _ProductImageBoxState();
}

class _ProductImageBoxState extends State<ProductImageBox> {
  static Set<String>? _cachedAssetKeys;
  static Future<Set<String>>? _manifestFuture;

  String? _resolvedAsset;

  @override
  void initState() {
    super.initState();
    _resolveAsset();
  }

  @override
  void didUpdateWidget(covariant ProductImageBox oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.product.id != widget.product.id ||
        oldWidget.product.imageAsset != widget.product.imageAsset) {
      _resolveAsset();
    }
  }

  Future<void> _resolveAsset() async {
    final keys = await _loadManifestKeys();
    final product = widget.product;
    final folder = product.category.imageFolder;
    final rawBasename = product.imageAsset.split('/').last;

    final candidates = <String>[
      if (product.imageAsset.isNotEmpty) product.imageAsset,
      'assets/images/products/$folder/${product.id}.png',
      'assets/images/products/$folder/${product.id}.webp',
      'assets/images/products/$folder/${product.id}.jpg',
      if (rawBasename.isNotEmpty) 'assets/images/products/$folder/$rawBasename',
      'assets/images/placeholders/$folder.png',
    ];

    String? match;
    for (final path in candidates) {
      if (keys.contains(path)) {
        match = path;
        break;
      }
    }

    if (mounted && match != _resolvedAsset) {
      setState(() => _resolvedAsset = match);
    }
  }

  static Future<Set<String>> _loadManifestKeys() async {
    if (_cachedAssetKeys != null) return _cachedAssetKeys!;
    _manifestFuture ??= () async {
      try {
        final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
        final assets = manifest.listAssets().toSet();
        _cachedAssetKeys = assets;
        return assets;
      } catch (_) {
        _cachedAssetKeys = <String>{};
        return _cachedAssetKeys!;
      }
    }();
    return _manifestFuture!;
  }

  @override
  Widget build(BuildContext context) {
    final isLavenderBg =
        widget.product.category == ProductCategory.smartphones ||
        widget.product.category == ProductCategory.smartwatches;

    return ClipRRect(
      borderRadius: BorderRadius.circular(widget.borderRadius),
      child: Container(
        height: widget.height,
        width: widget.width,
        color: isLavenderBg ? AppColors.softLavender : AppColors.tealLight,
        child: _resolvedAsset != null
            ? Image.asset(
                _resolvedAsset!,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return _LocalPlaceholder(
                    product: widget.product,
                    height: widget.height,
                  );
                },
              )
            : _LocalPlaceholder(product: widget.product, height: widget.height),
      ),
    );
  }
}

class _LocalPlaceholder extends StatelessWidget {
  const _LocalPlaceholder({required this.product, required this.height});

  final Product product;
  final double height;

  @override
  Widget build(BuildContext context) {
    final isPhone = product.category == ProductCategory.smartphones;
    final iconColor = isPhone ? AppColors.deepNavy : AppColors.tealDark;

    return Padding(
      padding: const EdgeInsets.all(6),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              product.category.icon,
              size: height >= 140 ? 44 : 26,
              color: iconColor,
            ),
            const SizedBox(height: 4),
            Text(
              product.brand.toUpperCase(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.8,
                color: iconColor.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
