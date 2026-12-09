import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/numeric_keypad.dart';
import '../../../../core/widgets/pin_dots.dart';
import '../../../agent/presentation/pages/agent_shell_page.dart';
import '../../domain/bloc/login_bloc.dart';
import '../widgets/access_denied_dialog.dart';
import '../widgets/biometric_opt_in_sheet.dart';
import '../widgets/biometric_ui.dart';
import 'forgot_pin_page.dart';
import 'login_phone_page.dart';

/// Étape 2 : saisie du PIN (4 chiffres) ou connexion biométrique.
class LoginPinPage extends StatelessWidget {
  const LoginPinPage({super.key, required this.allowBackToPhone});

  final bool allowBackToPhone;

  void _openPhonePage(BuildContext context) {
    final bloc = context.read<LoginBloc>();
    bloc.add(const LoginPhoneEditRequested());
    if (allowBackToPhone && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).pushReplacement(
        AppRoutes.slide(
          BlocProvider.value(
            value: bloc,
            child: const LoginPhonePage(),
          ),
          begin: const Offset(-1, 0),
        ),
      );
    }
  }

  Future<void> _onStateChanged(BuildContext context, LoginState state) async {
    switch (state.status) {
      case LoginStatus.biometricOptIn:
        final accepted =
            await BiometricOptInSheet.show(context, state.biometricType);
        if (context.mounted) {
          context
              .read<LoginBloc>()
              .add(LoginBiometricOptInAnswered(accepted: accepted));
        }
      case LoginStatus.success:
        Navigator.of(context).pushAndRemoveUntil(
          AppRoutes.fade(
            AgentShellPage(initialHomeState: state.preloadedHome),
          ),
          (_) => false,
        );
      case LoginStatus.accessDenied:
        await AccessDeniedDialog.show(context);
      case LoginStatus.failure:
        if (state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      case LoginStatus.biometricInfo:
        if (state.infoKey != null) {
          AppSnackbar.show(context, state.infoKey!.tr());
        }
      case LoginStatus.editing:
      case LoginStatus.phoneSubmitted:
      case LoginStatus.loading:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LoginBloc, LoginState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: _onStateChanged,
      builder: (context, state) {
        final greeting = state.agentName.isNotEmpty
            ? '${'auth.hello'.tr()} ${state.agentName}'
            : 'auth.hello_agent'.tr();

        return PopScope(
          canPop: false,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && allowBackToPhone) _openPhonePage(context);
          },
          child: Scaffold(
            backgroundColor: AppColors.white,
            resizeToAvoidBottomInset: false,
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.pagePadding,
                        ),
                        child: Column(
                  children: [
                    const SizedBox(height: AppDimens.space12),
                    Row(
                      children: [
                        if (allowBackToPhone)
                          Material(
                            color: AppColors.greyLight,
                            shape: const CircleBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _openPhonePage(context),
                              child: const SizedBox(
                                width: AppDimens.iconButton,
                                height: AppDimens.iconButton,
                                child: Icon(
                                  Icons.arrow_back,
                                  size: AppDimens.icon20,
                                  color: AppColors.textPrimary,
                                ),
                              ),
                            ),
                          )
                        else
                          const SizedBox(
                            width: AppDimens.iconButton,
                            height: AppDimens.iconButton,
                          ),
                        const Spacer(),
                        Image.asset(
                          AppAssets.logoFull,
                          height: AppDimens.logoPinHeight,
                          fit: BoxFit.contain,
                        ),
                        const Spacer(),
                        const SizedBox(width: AppDimens.iconButton),
                      ],
                    ),
                    const Spacer(),
                    Text(
                      greeting,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h1,
                    ),
                    const SizedBox(height: AppDimens.space8),
                    Text(
                      'auth.enter_pin'.tr(),
                      textAlign: TextAlign.center,
                      style: AppTextStyles.hint,
                    ),
                    const SizedBox(height: AppDimens.space24),
                    PinDots(filledCount: state.pin.length),
                    const SizedBox(height: AppDimens.space24),
                    SizedBox(
                      height: AppDimens.space24,
                      child: AnimatedSwitcher(
                        duration: AppConfig.switcherDuration,
                        child: state.isLoading
                            ? Row(
                                key: const ValueKey('pin_loading'),
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: AppDimens.loaderSmall,
                                    height: AppDimens.loaderSmall,
                                    child: CircularProgressIndicator(
                                      strokeWidth: AppDimens.strokeLoader,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  const SizedBox(width: AppDimens.space10),
                                  Text(
                                    'auth.connecting'.tr(),
                                    style: AppTextStyles.tileTitle.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              )
                            : const SizedBox.shrink(key: ValueKey('pin_idle')),
                      ),
                    ),
                    const Spacer(),
                    IgnorePointer(
                      ignoring: state.isLocked,
                      child: NumericKeypad(
                        onKeyTap: (digit) => context
                            .read<LoginBloc>()
                            .add(LoginPinDigitPressed(digit)),
                        onDelete: () => context
                            .read<LoginBloc>()
                            .add(const LoginPinDeletePressed()),
                        leading: Icon(
                          state.biometricType.icon,
                          color: AppColors.textPrimary,
                          size: AppDimens.icon28,
                        ),
                        onLeadingTap: () => context.read<LoginBloc>().add(
                              LoginBiometricRequested(
                                state.biometricType.loginReasonKey.tr(),
                              ),
                            ),
                      ),
                    ),
                    const SizedBox(height: AppDimens.space12),
                    TextButton(
                      onPressed: state.isLocked || state.phone.isEmpty
                          ? null
                          : () => Navigator.of(context).push(
                                AppRoutes.slide(
                                  ForgotPinPage(phone: state.phone),
                                ),
                              ),
                      child: Text(
                        'auth.forgot_pin'.tr(),
                        style: AppTextStyles.link,
                      ),
                    ),
                    TextButton(
                      onPressed: state.isLocked
                          ? null
                          : () => _openPhonePage(context),
                      child: Text(
                        'auth.change_phone'.tr(),
                        style: AppTextStyles.link,
                      ),
                    ),
                    const SizedBox(height: AppDimens.space8),
                  ],
                ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
