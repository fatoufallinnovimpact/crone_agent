import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';

/// Page de succès / en attente après soumission KYC (fond blanc).
class KycSuccessPage extends StatelessWidget {
  const KycSuccessPage({super.key});

  static const double _outerCircleSize = 120;
  static const double _innerCircleSize = 80;
  static const double _clockIconSize = 36;

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

    return Scaffold(
      backgroundColor: AppColors.white,
      body: SafeArea(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            AppDimens.space48,
            AppDimens.pagePadding,
            bottomPadding + AppDimens.pagePadding,
          ),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: _outerCircleSize,
                height: _outerCircleSize,
                decoration: const BoxDecoration(
                  color: AppColors.greenBg15,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Container(
                    width: _innerCircleSize,
                    height: _innerCircleSize,
                    decoration: const BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.access_time_rounded,
                        color: AppColors.white,
                        size: _clockIconSize,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppDimens.space32),
              Text(
                'kyc.pending_title'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.h2.copyWith(color: AppColors.textPrimary),
              ),
              const SizedBox(height: AppDimens.space16),
              RichText(
                textAlign: TextAlign.center,
                text: TextSpan(
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.greyMedium,
                    height: 1.5,
                  ),
                  children: [
                    TextSpan(text: 'kyc.pending_subtitle'.tr()),
                    TextSpan(
                      text: 'kyc.pending_delay'.tr(),
                      style: const TextStyle(
                        color: AppColors.greenDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.space24),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppDimens.space16),
                decoration: BoxDecoration(
                  color: AppColors.cardLight,
                  borderRadius: BorderRadius.circular(AppDimens.radius12),
                  border: Border.all(
                    color: AppColors.dividerLight,
                    width: AppDimens.borderThin,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.info_outline_rounded,
                          color: AppColors.primary,
                          size: AppDimens.space18,
                        ),
                        const SizedBox(width: AppDimens.space8),
                        Text(
                          'kyc.pending_access_title'.tr(),
                          style: AppTextStyles.bodySmall.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: AppDimens.space8),
                    Text(
                      'kyc.pending_access_desc'.tr(),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.greyMedium,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              SizedBox(
                width: double.infinity,
                height: AppDimens.buttonHeight,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  icon: const Icon(
                    Icons.person_outline_rounded,
                    color: AppColors.primary,
                    size: AppDimens.icon20,
                  ),
                  label: Text(
                    'kyc.pending_back_profile'.tr(),
                    style: AppTextStyles.button.copyWith(
                      color: AppColors.primary,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.green,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppDimens.radius12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
