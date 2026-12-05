import 'package:flutter/material.dart';
import '../utils/app_theme.dart';

/// Colored segmented bar displaying Carbs / Protein / Fat percentages.
class MacroSegmentBar extends StatelessWidget {
  final int carbsPercent;
  final int proteinPercent;
  final int fatPercent;

  const MacroSegmentBar({
    super.key,
    required this.carbsPercent,
    required this.proteinPercent,
    required this.fatPercent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor =
        isDark ? const Color(0xFF2A2A33) : const Color(0xFFE9E6DF);

    final total = carbsPercent + proteinPercent + fatPercent;

    return Container(
      height: 10,
      width: double.infinity,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(9),
      ),
      clipBehavior: Clip.antiAlias,
      child: total == 0
          ? Container(color: trackColor)
          : Row(
              children: [
                if (carbsPercent > 0)
                  Expanded(
                    flex: carbsPercent,
                    child: Container(color: AppTheme.lime),
                  ),
                if (proteinPercent > 0)
                  Expanded(
                    flex: proteinPercent,
                    child: Container(color: const Color(0xFFA78BFA)),
                  ),
                if (fatPercent > 0)
                  Expanded(
                    flex: fatPercent,
                    child: Container(color: const Color(0xFFFF9B71)),
                  ),
              ],
            ),
    );
  }
}
