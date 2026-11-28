import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

/// Network image with disk cache and a quiet placeholder. Image.network
/// re-downloaded every photo on every scroll and showed nothing on failure.
class RecipeImage extends StatelessWidget {
  const RecipeImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.iconSize = 32,
  });

  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      color: AppTheme.brandPrimary.withValues(alpha: 0.08),
      alignment: Alignment.center,
      child: Icon(
        Icons.restaurant_menu_rounded,
        color: AppTheme.brandPrimary.withValues(alpha: 0.6),
        size: iconSize,
      ),
    );
    if (url.isEmpty) return fallback;

    // Decode at roughly the size it is shown, not the full 800px source.
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final cacheWidth =
        (width != null && width!.isFinite) ? (width! * dpr).round() : null;

    return CachedNetworkImage(
      imageUrl: url,
      width: width,
      height: height,
      fit: fit,
      memCacheWidth: cacheWidth,
      fadeInDuration: const Duration(milliseconds: 200),
      placeholder: (_, __) => Container(
        width: width,
        height: height,
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      errorWidget: (_, __, ___) => fallback,
    );
  }
}
