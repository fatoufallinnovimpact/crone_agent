import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_profile_model.dart';
import 'kyc_intro_page.dart';

/// Étape 1 (tiret vert sur le 1er step) : Introduction & choix du type de pièce
/// d'identité (design identique à Crone).
class KycDocumentTypePage extends StatelessWidget {
  const KycDocumentTypePage({super.key, this.user});

  final UserProfileModel? user;

  static const int _currentStep = 0;
  static const int _totalSteps = 3;
  static const double _backBtnSize = 36;
  static const double _stepHeight = 6;
  static const double _sheetTopRadius = 28;
  static const double _iconBoxSize = 48;

  void _openCniStep(BuildContext context, String docTitle) {
    Navigator.of(context).push(
      AppRoutes.slide(KycIntroPage(docTitle: docTitle, user: user)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: Column(
        children: [
          _buildHeader(context, topPadding),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(_sheetTopRadius),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space24,
                  AppDimens.space16,
                  AppDimens.space16,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Text(
                        'kyc.choose_doc_type'.tr(),
                        textAlign: TextAlign.center,
                        style: AppTextStyles.h3.copyWith(
                          color: AppColors.textDark,
                          fontSize: 18,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppDimens.space24),
                    _DocTypeCard(
                      icon: Icons.badge_outlined,
                      iconBoxSize: _iconBoxSize,
                      label: 'kyc.cni'.tr(),
                      onTap: () => _openCniStep(context, 'kyc.cni'.tr()),
                    ),
                    const SizedBox(height: AppDimens.space12),
                    _DocTypeCard(
                      icon: Icons.menu_book_outlined,
                      iconBoxSize: _iconBoxSize,
                      label: 'kyc.passport'.tr(),
                      onTap: () => _openCniStep(context, 'kyc.passport'.tr()),
                    ),
                    const SizedBox(height: AppDimens.space12),
                    _DocTypeCard(
                      icon: Icons.credit_card_outlined,
                      iconBoxSize: _iconBoxSize,
                      label: 'kyc.consular'.tr(),
                      onTap: () => _openCniStep(context, 'kyc.consular'.tr()),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context, double topPadding) {
    return Container(
      width: double.infinity,
      color: AppColors.primary,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: 0,
            top: 0,
            child: Image.asset(AppAssets.intersect, fit: BoxFit.contain),
          ),
          Padding(
            padding: EdgeInsets.only(
              top: topPadding + AppDimens.space12,
              left: AppDimens.space16,
              right: AppDimens.space16,
              bottom: AppDimens.space20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: _backBtnSize,
                        height: _backBtnSize,
                        decoration: BoxDecoration(
                          color: AppColors.whiteBg10,
                          borderRadius:
                              BorderRadius.circular(AppDimens.radius10),
                        ),
                        child: const Icon(
                          Icons.arrow_back,
                          color: AppColors.white,
                          size: AppDimens.icon20,
                        ),
                      ),
                    ),
                    const SizedBox(width: AppDimens.space12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'kyc.doc_type_title'.tr(),
                            style: AppTextStyles.tileTitle.copyWith(
                              color: AppColors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            'kyc.subtitle'.tr(),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.grey,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space16),
                Row(
                  children: List.generate(_totalSteps, (i) {
                    final isActive = i <= _currentStep;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: i < _totalSteps - 1 ? AppDimens.space8 : 0,
                        ),
                        child: Container(
                          height: _stepHeight,
                          decoration: BoxDecoration(
                            color:
                                isActive ? AppColors.green : AppColors.greyLight,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radiusFull),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DocTypeCard extends StatelessWidget {
  const _DocTypeCard({
    required this.icon,
    required this.iconBoxSize,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final double iconBoxSize;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppDimens.radius16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimens.space16,
            vertical: AppDimens.space14,
          ),
          child: Row(
            children: [
              Container(
                width: iconBoxSize,
                height: iconBoxSize,
                decoration: BoxDecoration(
                  color: AppColors.kycIconBg,
                  borderRadius: BorderRadius.circular(AppDimens.radius10),
                ),
                child: Icon(
                  icon,
                  color: AppColors.kycIconBlue,
                  size: AppDimens.icon24,
                ),
              ),
              const SizedBox(width: AppDimens.space14),
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.body.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: AppColors.grey,
                size: AppDimens.icon20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
