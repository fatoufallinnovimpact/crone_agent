import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_dimens.dart';
import '../theme/app_text_styles.dart';

/// Clavier numérique Crone (téléphone, PIN, montants).
/// [leading] : touche optionnelle en bas à gauche (biométrie, etc.).
/// Utilise `Expanded` (et non `LayoutBuilder`) pour rester compatible avec `IntrinsicHeight`.
class NumericKeypad extends StatelessWidget {
  const NumericKeypad({
    super.key,
    required this.onKeyTap,
    required this.onDelete,
    this.leading,
    this.onLeadingTap,
  });

  final ValueChanged<String> onKeyTap;
  final VoidCallback onDelete;
  final Widget? leading;
  final VoidCallback? onLeadingTap;

  static const List<List<String>> _rows = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9'],
  ];

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in _rows) ...[
          Row(
            children: [
              for (var i = 0; i < row.length; i++) ...[
                if (i > 0) const SizedBox(width: AppDimens.keyGap),
                Expanded(
                  child: _Key(
                    onTap: () => onKeyTap(row[i]),
                    child: Text(row[i], style: AppTextStyles.key),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: AppDimens.keyGap),
        ],
        Row(
          children: [
            Expanded(
              child: leading != null && onLeadingTap != null
                  ? _Key(onTap: onLeadingTap!, child: leading!)
                  : const SizedBox(height: AppDimens.keyHeight),
            ),
            const SizedBox(width: AppDimens.keyGap),
            Expanded(
              child: _Key(
                onTap: () => onKeyTap('0'),
                child: const Text('0', style: AppTextStyles.key),
              ),
            ),
            const SizedBox(width: AppDimens.keyGap),
            Expanded(
              child: _Key(
                onTap: onDelete,
                child: const Icon(
                  Icons.backspace_outlined,
                  color: AppColors.danger,
                  size: AppDimens.icon22,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({required this.onTap, required this.child});

  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.keyBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimens.radius16),
        side: const BorderSide(
          color: AppColors.keyboardBorder,
          width: AppDimens.borderThin,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: AppDimens.keyHeight,
          child: Center(child: child),
        ),
      ),
    );
  }
}
