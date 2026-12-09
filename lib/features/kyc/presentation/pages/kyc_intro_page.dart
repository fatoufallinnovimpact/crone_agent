import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_profile_model.dart';
import '../../data/repositories/kyc_repository.dart';
import '../../domain/bloc/kyc_bloc.dart';
import 'kyc_scan_page.dart';
import 'kyc_selfie_page.dart';
import 'kyc_verification_page.dart';

/// Page d'introduction du parcours KYC CNI (design identique à Crone Marchand).
class KycIntroPage extends StatelessWidget {
  const KycIntroPage({super.key, this.docTitle, this.user});

  final String? docTitle;
  final UserProfileModel? user;

  static const int _currentStep = 1;
  static const int _totalSteps = 3;
  static const double _backBtnSize = 36;
  static const double _stepHeight = 6;
  static const double _sheetTopRadius = 28;

  void _navigateToRecto(BuildContext context) {
    Navigator.of(context).push(
      AppRoutes.slide(
        KycScanPage(
          side: KycScanSide.recto,
          onConfirm: (rectoPath) => _navigateToVerso(context, rectoPath),
        ),
      ),
    );
  }

  void _navigateToVerso(BuildContext context, String rectoPath) {
    Navigator.of(context).push(
      AppRoutes.slide(
        KycScanPage(
          side: KycScanSide.verso,
          onConfirm: (versoPath) =>
              _navigateToSelfie(context, rectoPath, versoPath),
        ),
      ),
    );
  }

  void _navigateToSelfie(
    BuildContext context,
    String rectoPath,
    String versoPath,
  ) {
    Navigator.of(context).push(
      AppRoutes.slide(
        KycSelfiePage(
          onConfirm: (selfiePath) => _navigateToVerification(
            context,
            rectoPath,
            versoPath,
            selfiePath,
          ),
        ),
      ),
    );
  }

  void _navigateToVerification(
    BuildContext context,
    String rectoPath,
    String versoPath,
    String selfiePath,
  ) {
    final kycRepo = context.read<KycRepository>();
    Navigator.of(context).push(
      AppRoutes.slide(
        BlocProvider(
          create: (_) => KycBloc(repository: kycRepo),
          child: KycVerificationPage(
            rectoPath: rectoPath,
            versoPath: versoPath,
            selfiePath: selfiePath,
            user: user,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;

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
                padding: EdgeInsets.fromLTRB(
                  AppDimens.space16,
                  AppDimens.space24,
                  AppDimens.space16,
                  bottomPadding + AppDimens.space16,
                ),
                child: Column(
                  children: [
                    Text(
                      'kyc.cni_instruction'.tr(),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h3.copyWith(
                        color: AppColors.textDark,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: AppDimens.space24),
                    Expanded(
                      child: Column(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius:
                                  BorderRadius.circular(AppDimens.radius12),
                              child: Image.asset(
                                AppAssets.cniRecto,
                                fit: BoxFit.contain,
                                width: double.infinity,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppDimens.space16),
                          Expanded(
                            child: SvgPicture.asset(
                              AppAssets.cniVerso,
                              fit: BoxFit.contain,
                              width: double.infinity,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppDimens.space24),
                    _buildButtons(context),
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
                            docTitle ?? 'kyc.doc_title'.tr(),
                            overflow: TextOverflow.ellipsis,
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

  Widget _buildButtons(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              height: AppDimens.buttonHeight,
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                border: Border.all(
                  color: AppColors.greyLight,
                  width: AppDimens.borderThin,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.arrow_back,
                    color: AppColors.primary,
                    size: AppDimens.space18,
                  ),
                  const SizedBox(width: AppDimens.space6),
                  Text(
                    'kyc.previous'.tr(),
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: AppDimens.space12),
        Expanded(
          child: GestureDetector(
            onTap: () => _navigateToRecto(context),
            child: Container(
              height: AppDimens.buttonHeight,
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(AppDimens.radiusFull),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'kyc.continue'.tr(),
                    style: AppTextStyles.body.copyWith(
                      color: AppColors.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: AppDimens.space6),
                  const Icon(
                    Icons.arrow_forward,
                    color: AppColors.primary,
                    size: AppDimens.space18,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}
