import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../agent/data/repositories/agent_repository.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/domain/bloc/login_bloc.dart';
import '../../../auth/presentation/pages/login_phone_page.dart';

/// Écran d'accueil / onboarding identique à Crone Marchand,
/// avec uniquement le bouton "Se connecter" (pas d'inscription agent).
class LandingPage extends StatelessWidget {
  const LandingPage({super.key});

  void _openLogin(BuildContext context) {
    final loginBloc = LoginBloc(
      authRepository: context.read<AuthRepository>(),
      biometricService: context.read<BiometricService>(),
      agentRepository: context.read<AgentRepository>(),
    )..add(const LoginStarted());

    Navigator.of(context).push(
      AppRoutes.slideUp(
        BlocProvider.value(
          value: loginBloc,
          child: const LoginPhonePage(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final imgH = size.height * AppDimens.landingImageHeightFactor;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        SystemNavigator.pop();
      },
      child: Scaffold(
        backgroundColor: AppColors.white,
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: AppDimens.space32),

              // Carré vert incliné + photo dame (identique à Crone Marchand)
              Expanded(
                child: SizedBox(
                  width: double.infinity,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned(
                        bottom: 0,
                        child: Transform.rotate(
                          angle: AppDimens.landingCardAngle,
                          child: Container(
                            width: imgH * AppDimens.landingCardWidthFactor,
                            height: imgH * AppDimens.landingCardHeightFactor,
                            decoration: BoxDecoration(
                              color: AppColors.green,
                              borderRadius: BorderRadius.circular(
                                AppDimens.radiusLandingCard,
                              ),
                            ),
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        child: Image.asset(
                          AppAssets.female,
                          height: imgH,
                          fit: BoxFit.contain,
                          gaplessPlayback: true,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: AppDimens.space32),

              // Titre
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.landingTitlePadding,
                ),
                child: Text(
                  'landing.title'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.landingTitle,
                ),
              ),

              const SizedBox(height: AppDimens.space32),

              // Bouton Se connecter (vert)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space20,
                ),
                child: SizedBox(
                  width: double.infinity,
                  height: AppDimens.landingButtonHeight,
                  child: ElevatedButton(
                    onPressed: () => _openLogin(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.green,
                      foregroundColor: AppColors.primary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppDimens.radiusLandingButton,
                        ),
                      ),
                    ),
                    child: Text(
                      'landing.login'.tr(),
                      style: AppTextStyles.headerTitle.copyWith(
                        color: AppColors.primary,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: AppDimens.space20),

              // En partenariat avec Orabank
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('landing.partner'.tr(), style: AppTextStyles.caption),
                  const SizedBox(width: AppDimens.space6),
                  Image.asset(
                    AppAssets.orabank,
                    height: AppDimens.orabankLogoHeight,
                    fit: BoxFit.contain,
                  ),
                ],
              ),

              SizedBox(height: bottomPadding + AppDimens.space12),
            ],
          ),
        ),
      ),
    );
  }
}
