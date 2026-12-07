import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../agent/data/repositories/agent_repository.dart';
import '../../../onboarding/presentation/pages/landing_page.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/bloc/login_bloc.dart';
import '../../domain/bloc/splash_bloc.dart';
import 'login_pin_page.dart';

/// Splash screen identique à Crone Marchand :
/// préchauffe les images puis dirige vers LoginPinPage (si session/téléphone
/// mémorisé) ou LandingPage.
class SplashPage extends StatelessWidget {
  const SplashPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => SplashBloc(authRepository: ctx.read<AuthRepository>())
        ..add(const SplashStarted()),
      child: const _SplashView(),
    );
  }
}

class _SplashView extends StatefulWidget {
  const _SplashView();

  @override
  State<_SplashView> createState() => _SplashViewState();
}

class _SplashViewState extends State<_SplashView> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    precacheImage(const AssetImage(AppAssets.female), context);
    precacheImage(const AssetImage(AppAssets.logoFull), context);
    precacheImage(const AssetImage(AppAssets.orabank), context);
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SplashBloc, SplashState>(
      listener: (context, state) {
        if (state.destination == SplashDestination.pending) return;

        final Widget target;
        if (state.destination == SplashDestination.pin) {
          final loginBloc = LoginBloc(
            authRepository: context.read<AuthRepository>(),
            biometricService: context.read<BiometricService>(),
            agentRepository: context.read<AgentRepository>(),
          )..add(
              LoginStarted(
                autoTriggerBiometric: true,
                biometricReason: 'biometric.reason_login_generic'.tr(),
              ),
            );
          target = BlocProvider.value(
            value: loginBloc,
            child: const LoginPinPage(allowBackToPhone: false),
          );
        } else {
          target = const LandingPage();
        }

        Navigator.of(context).pushReplacement(AppRoutes.fade(target));
      },
      child: PopScope(
        canPop: false,
        child: Scaffold(
          backgroundColor: AppColors.white,
          body: Center(
            child: Image.asset(
              AppAssets.logoFull,
              width: AppDimens.logoSplashWidth,
              fit: BoxFit.contain,
            ),
          ),
        ),
      ),
    );
  }
}
