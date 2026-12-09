import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Modal de changement de langue identique à Crone Marchand (drapeaux FR / UK).
class LanguagePickerModal extends StatefulWidget {
  const LanguagePickerModal({
    super.key,
    required this.initialCode,
    required this.onSelected,
  });

  final String initialCode;
  final ValueChanged<String> onSelected;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => LanguagePickerModal(
        initialCode: context.locale.languageCode,
        onSelected: onSelected,
      ),
    );
  }

  @override
  State<LanguagePickerModal> createState() => _LanguagePickerModalState();
}

class _LanguagePickerModalState extends State<LanguagePickerModal> {
  late String _selected = widget.initialCode;

  void _pick(String code) {
    setState(() => _selected = code);
    widget.onSelected(code);
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radius20),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.space20,
        AppDimens.space12,
        AppDimens.space20,
        bottomPadding + AppDimens.space24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              width: AppDimens.sheetHandleWidth,
              height: AppDimens.sheetHandleHeight,
              decoration: BoxDecoration(
                color: AppColors.keyboardBorder,
                borderRadius: BorderRadius.circular(AppDimens.space2),
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'profile.language_modal_title'.tr(),
                style: AppTextStyles.h3.copyWith(color: AppColors.textPrimary),
              ),
              GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: const Icon(
                  Icons.close,
                  color: AppColors.textPrimary,
                  size: AppDimens.icon22,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppDimens.space20),
          _LanguageCard(
            flagPath: AppAssets.flagFrance,
            label: 'profile.language_fr'.tr(),
            isSelected: _selected == 'fr',
            onTap: () => _pick('fr'),
          ),
          const SizedBox(height: AppDimens.space12),
          _LanguageCard(
            flagPath: AppAssets.flagUk,
            label: 'profile.language_en'.tr(),
            isSelected: _selected == 'en',
            onTap: () => _pick('en'),
          ),
        ],
      ),
    );
  }
}

class _LanguageCard extends StatelessWidget {
  const _LanguageCard({
    required this.flagPath,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String flagPath;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space16,
          vertical: AppDimens.space14,
        ),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.selectedCardBg : AppColors.cardLight,
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          border: Border.all(
            color: isSelected ? AppColors.green : AppColors.transparent,
            width: AppDimens.space2,
          ),
        ),
        child: Row(
          children: [
            Image.asset(
              flagPath,
              width: AppDimens.icon28,
              height: AppDimens.icon28,
            ),
            const SizedBox(width: AppDimens.space12),
            Expanded(child: Text(label, style: AppTextStyles.body)),
            Container(
              width: AppDimens.icon24,
              height: AppDimens.icon24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isSelected ? AppColors.green : AppColors.cardLight,
                border: isSelected
                    ? null
                    : Border.all(
                        color: AppColors.pinBorder,
                        width: AppDimens.strokeLoader,
                      ),
              ),
              child: isSelected
                  ? const Icon(
                      Icons.check,
                      color: AppColors.white,
                      size: AppDimens.font14,
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
