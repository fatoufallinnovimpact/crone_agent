import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/numeric_keypad.dart';
import '../../domain/bloc/login_bloc.dart';
import '../widgets/phone_display_field.dart';
import 'login_pin_page.dart';

/// Étape 1 : saisie du numéro de téléphone agent (pas d'inscription).
class LoginPhonePage extends StatelessWidget {
  const LoginPhonePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocListener<LoginBloc, LoginState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == LoginStatus.phoneSubmitted) {
          Navigator.of(context).push(
            AppRoutes.slideUp(
              BlocProvider.value(
                value: context.read<LoginBloc>(),
                child: const LoginPinPage(allowBackToPhone: true),
              ),
            ),
          );
        }
      },
      child: PopScope(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (Navigator.of(context).canPop()) {
            Navigator.of(context).pop();
          } else {
            SystemNavigator.pop();
          }
        },
        child: Scaffold(
          backgroundColor: AppColors.white,
          appBar: AppBar(
            backgroundColor: AppColors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
              onPressed: () {
                if (Navigator.of(context).canPop()) {
                  Navigator.of(context).pop();
                } else {
                  SystemNavigator.pop();
                }
              },
            ),
          ),
          body: SafeArea(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.pagePadding,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: AppDimens.space16),
                  Image.asset(
                    AppAssets.logoFull,
                    height: AppDimens.logoLoginHeight,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: AppDimens.space24),
                  RichText(
                    text: TextSpan(
                      style: AppTextStyles.welcome,
                      children: [
                        TextSpan(text: 'login.welcome_prefix'.tr()),
                        TextSpan(
                          text: 'login.welcome_brand'.tr(),
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        TextSpan(text: 'login.welcome_suffix'.tr()),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppDimens.space24),
                  BlocBuilder<LoginBloc, LoginState>(
                    buildWhen: (prev, curr) => prev.phone != curr.phone,
                    builder: (context, state) =>
                        PhoneDisplayField(phone: state.phone),
                  ),
                  const Spacer(),
                  BlocBuilder<LoginBloc, LoginState>(
                    buildWhen: (prev, curr) =>
                        prev.isPhoneValid != curr.isPhoneValid ||
                        prev.isLoading != curr.isLoading,
                    builder: (context, state) => AppPrimaryButton(
                      label: 'login.continue'.tr(),
                      isLoading: state.isLoading,
                      onPressed: state.isPhoneValid
                          ? () => context
                              .read<LoginBloc>()
                              .add(const LoginPhoneSubmitted())
                          : null,
                    ),
                  ),
                  const SizedBox(height: AppDimens.space20),
                  NumericKeypad(
                    onKeyTap: (digit) => context
                        .read<LoginBloc>()
                        .add(LoginPhoneDigitPressed(digit)),
                    onDelete: () => context
                        .read<LoginBloc>()
                        .add(const LoginPhoneDeletePressed()),
                  ),
                  const SizedBox(height: AppDimens.space16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
