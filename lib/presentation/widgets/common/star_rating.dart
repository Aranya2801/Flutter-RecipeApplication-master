import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';

class StarRating extends StatelessWidget {
  const StarRating({super.key, required this.rating, this.size = 14});

  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '${rating.toStringAsFixed(1)} out of 5 stars',
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 1; i <= 5; i++)
              Icon(
                rating >= i
                    ? Icons.star_rounded
                    : (rating >= i - 0.5
                        ? Icons.star_half_rounded
                        : Icons.star_outline_rounded),
                size: size,
                color: AppTheme.brandGold,
              ),
          ],
        ),
      ),
    );
  }
}
