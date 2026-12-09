import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/numeric_keypad.dart';
import '../../../../core/widgets/pin_dots.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/bloc/forgot_pin_bloc.dart';
import '../widgets/otp_input_field.dart';

/// Page Code PIN oublié (design identique à Crone Marchand :
/// OTP 4 cases + SMS/WhatsApp → Nouveau PIN → Confirmation → Date de naissance).
class ForgotPinPage extends StatelessWidget {
  const ForgotPinPage({super.key, required this.phone});

  final String phone;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => ForgotPinBloc(
        localOrFullPhone: phone,
        authRepository: ctx.read<AuthRepository>(),
      )..add(const ForgotPinOtpRequested()),
      child: const _ForgotPinView(),
    );
  }
}

class _ForgotPinView extends StatefulWidget {
  const _ForgotPinView();

  @override
  State<_ForgotPinView> createState() => _ForgotPinViewState();
}

class _ForgotPinViewState extends State<_ForgotPinView> {
  static const int _initialSeconds = 57;
  static const double _backBtnSize = 40;
  static const double _iconCircleSize = 64;
  static const double _channelIconSize = 22;

  String _otp = '';
  String? _pinInlineError;
  DateTime? _selectedDob;
  Timer? _timer;
  int _seconds = _initialSeconds;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _seconds = _initialSeconds);
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted || _seconds <= 0) {
        t.cancel();
      } else {
        setState(() => _seconds--);
      }
    });
  }

  String _maskedPhone(String fullPhone) {
    final clean = fullPhone.replaceAll(' ', '');
    if (clean.length <= 6) return clean;
    final prefix = clean.substring(0, clean.length - 6);
    return '$prefix •••• ••';
  }

  Future<void> _pickDob(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDob ?? DateTime(1995, 1, 1),
      firstDate: DateTime(1920),
      lastDate: DateTime(now.year - 10, now.month, now.day),
      helpText: 'forgot_pin.dob_title'.tr(),
      cancelText: 'common.cancel'.tr(),
      confirmText: 'common.confirm'.tr(),
      builder: (ctx, child) => Theme(
        data: Theme.of(ctx).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: AppColors.white,
            onSurface: AppColors.textPrimary,
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && context.mounted) {
      setState(() => _selectedDob = picked);
      context
          .read<ForgotPinBloc>()
          .add(ForgotPinDobSelected(Formatters.apiDate(picked)));
    }
  }

  void _handleBack(BuildContext context, ForgotPinState state) {
    if (state.step == ForgotPinStep.otp) {
      Navigator.of(context).pop();
    } else {
      setState(() => _pinInlineError = null);
      context.read<ForgotPinBloc>().add(const ForgotPinStepBackPressed());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ForgotPinBloc, ForgotPinState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == ForgotPinStatus.otpSent) {
          _startTimer();
        } else if (state.status == ForgotPinStatus.pinMismatch) {
          setState(() => _pinInlineError = 'forgot_pin.pin_mismatch_inline'.tr());
        } else if (state.status == ForgotPinStatus.success) {
          HapticFeedback.mediumImpact();
        } else if (state.status == ForgotPinStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.white,
          resizeToAvoidBottomInset: state.step == ForgotPinStep.otp,
          body: SafeArea(
            child: switch (state.step) {
              ForgotPinStep.otp => _buildOtpStep(context, state),
              ForgotPinStep.success => _buildSuccessStep(context),
              ForgotPinStep.newPin ||
              ForgotPinStep.confirmPin ||
              ForgotPinStep.dateOfBirth =>
                _buildPinOrDobStep(context, state),
            },
          ),
        );
      },
    );
  }

  Widget _buildBackButton(BuildContext context, ForgotPinState state) {
    return GestureDetector(
      onTap: () => _handleBack(context, state),
      child: Container(
        width: _backBtnSize,
        height: _backBtnSize,
        decoration: const BoxDecoration(
          color: AppColors.greyLight,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.arrow_back,
          size: AppDimens.icon20,
          color: AppColors.textPrimary,
        ),
      ),
    );
  }

  Widget _buildOtpStep(BuildContext context, ForgotPinState state) {
    final canVerify = _otp.length == AppConfig.pinLength && !state.isLoading;

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.pagePadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: AppDimens.space16),
          _buildBackButton(context, state),
          const SizedBox(height: AppDimens.space32),
          Text(
            state.isWhatsApp
                ? 'forgot_pin.otp_wa_title'.tr()
                : 'forgot_pin.otp_sms_title'.tr(),
            style: AppTextStyles.h2.copyWith(color: AppColors.primary),
          ),
          const SizedBox(height: AppDimens.space8),
          Text(
            '${'forgot_pin.otp_subtitle'.tr()}${_maskedPhone(state.fullPhone)}',
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.greyMedium),
          ),
          const SizedBox(height: AppDimens.space32),
          OtpInputField(
            onChanged: (val) => setState(() => _otp = val),
            onCompleted: (otp) {
              setState(() => _otp = otp);
              context.read<ForgotPinBloc>().add(ForgotPinOtpSubmitted(otp));
            },
          ),
          const SizedBox(height: AppDimens.space32),
          SizedBox(
            width: double.infinity,
            height: AppDimens.buttonHeight,
            child: ElevatedButton(
              onPressed: canVerify
                  ? () => context
                      .read<ForgotPinBloc>()
                      .add(ForgotPinOtpSubmitted(_otp))
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                disabledBackgroundColor: AppColors.greyLight,
                disabledForegroundColor: AppColors.grey,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                elevation: 0,
              ),
              child: state.isLoading
                  ? const SizedBox(
                      width: AppDimens.icon22,
                      height: AppDimens.icon22,
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      'forgot_pin.verify_btn'.tr(),
                      style: AppTextStyles.button.copyWith(
                        color: canVerify ? AppColors.primary : AppColors.grey,
                      ),
                    ),
            ),
          ),
          const SizedBox(height: AppDimens.space24),
          Center(
            child: Column(
              children: [
                Text(
                  state.isWhatsApp
                      ? 'forgot_pin.no_wa'.tr()
                      : 'forgot_pin.no_sms'.tr(),
                  style: AppTextStyles.bodySmall.copyWith(
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: AppDimens.space4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GestureDetector(
                      onTap: _seconds == 0 && !state.isLoading
                          ? () => context.read<ForgotPinBloc>().add(
                                ForgotPinOtpRequested(
                                  isWhatsApp: state.isWhatsApp,
                                ),
                              )
                          : null,
                      child: Text(
                        state.isWhatsApp
                            ? 'forgot_pin.resend_wa'.tr()
                            : 'forgot_pin.resend_sms'.tr(),
                        style: AppTextStyles.bodySmall.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.navyLight,
                        ),
                      ),
                    ),
                    if (_seconds > 0)
                      Text(
                        ' ${'forgot_pin.resend_in'.tr(namedArgs: {'s': '$_seconds'})}',
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textDark,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: AppDimens.space16),
                Row(
                  children: [
                    const Expanded(
                      child: Divider(
                        color: AppColors.dividerLight,
                        thickness: AppDimens.borderThin,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppDimens.space12,
                      ),
                      child: Text(
                        'forgot_pin.or'.tr(),
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.textHint,
                        ),
                      ),
                    ),
                    const Expanded(
                      child: Divider(
                        color: AppColors.dividerLight,
                        thickness: AppDimens.borderThin,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimens.space12),
                GestureDetector(
                  onTap: !state.isLoading
                      ? () => context.read<ForgotPinBloc>().add(
                            ForgotPinOtpRequested(
                              isWhatsApp: !state.isWhatsApp,
                            ),
                          )
                      : null,
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.space24,
                      vertical: AppDimens.space14,
                    ),
                    decoration: BoxDecoration(
                      color: state.isWhatsApp
                          ? AppColors.smsButtonBg
                          : AppColors.waButtonBg,
                      borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                      border: Border.all(
                        color: state.isWhatsApp
                            ? AppColors.smsButtonBorder
                            : AppColors.waButtonBorder,
                        width: AppDimens.borderThin,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Image.asset(
                          state.isWhatsApp
                              ? AppAssets.smsIcon
                              : AppAssets.whatsappIcon,
                          width: _channelIconSize,
                          height: _channelIconSize,
                        ),
                        const SizedBox(width: AppDimens.space8),
                        Text(
                          state.isWhatsApp
                              ? 'forgot_pin.switch_sms'.tr()
                              : 'forgot_pin.switch_wa'.tr(),
                          style: AppTextStyles.body.copyWith(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.space24),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPinOrDobStep(BuildContext context, ForgotPinState state) {
    final isNew = state.step == ForgotPinStep.newPin;
    final isConfirm = state.step == ForgotPinStep.confirmPin;
    final isDob = state.step == ForgotPinStep.dateOfBirth;

    final title = isNew
        ? 'forgot_pin.new_pin_title'.tr()
        : (isConfirm
            ? 'forgot_pin.confirm_pin_title'.tr()
            : 'forgot_pin.dob_title'.tr());
    final subtitle = isNew
        ? 'forgot_pin.new_pin_subtitle'.tr()
        : (isConfirm
            ? 'forgot_pin.confirm_pin_subtitle'.tr()
            : 'forgot_pin.dob_subtitle'.tr());
    final filled = isConfirm ? state.confirmPin.length : state.newPin.length;

    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: IntrinsicHeight(
            child: Column(
              children: [
                const SizedBox(height: AppDimens.space16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.space16,
                    ),
                    child: _buildBackButton(context, state),
                  ),
                ),
                const SizedBox(height: AppDimens.space24),
                Container(
                  width: _iconCircleSize,
                  height: _iconCircleSize,
                  decoration: const BoxDecoration(
                    color: AppColors.greyLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.lock_reset_rounded,
                      size: AppDimens.icon32,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.space16),
                Text(title, style: AppTextStyles.h2),
                const SizedBox(height: AppDimens.space8),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.space32,
                  ),
                  child: Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.greyMedium,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.space24),
                if (!isDob) ...[
                  PinDots(filledCount: filled),
                  const SizedBox(height: AppDimens.space16),
                  if (_pinInlineError != null)
                    Text(
                      _pinInlineError!,
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.danger,
                        fontWeight: FontWeight.w500,
                      ),
                    )
                  else
                    const SizedBox(height: AppDimens.space18),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.pagePadding,
                    ),
                    child: NumericKeypad(
                      onKeyTap: (d) {
                        if (_pinInlineError != null) {
                          setState(() => _pinInlineError = null);
                        }
                        context
                            .read<ForgotPinBloc>()
                            .add(ForgotPinDigitPressed(d));
                      },
                      onDelete: () {
                        if (_pinInlineError != null) {
                          setState(() => _pinInlineError = null);
                        }
                        context
                            .read<ForgotPinBloc>()
                            .add(const ForgotPinDeletePressed());
                      },
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.pagePadding,
                    ),
                    child: Column(
                      children: [
                        const SizedBox(height: AppDimens.space16),
                        GestureDetector(
                          onTap: () => _pickDob(context),
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppDimens.space16,
                              vertical: AppDimens.space16,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.white,
                              borderRadius: BorderRadius.circular(
                                AppDimens.radius12,
                              ),
                              border: Border.all(
                                color: AppColors.greyLight,
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  color: AppColors.primary,
                                  size: AppDimens.icon20,
                                ),
                                const SizedBox(width: AppDimens.space10),
                                Expanded(
                                  child: Text(
                                    _selectedDob != null
                                        ? Formatters.displayDate(_selectedDob!)
                                        : 'forgot_pin.dob_hint'.tr(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.body.copyWith(
                                      fontSize: 14,
                                      color: _selectedDob != null
                                          ? AppColors.textPrimary
                                          : AppColors.textHint,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: AppDimens.space8),
                                const Icon(
                                  Icons.arrow_drop_down,
                                  color: AppColors.greyMedium,
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: AppDimens.space32),
                        SizedBox(
                          width: double.infinity,
                          height: AppDimens.buttonHeight,
                          child: ElevatedButton(
                            onPressed: state.isLoading
                                ? null
                                : () => context
                                    .read<ForgotPinBloc>()
                                    .add(const ForgotPinResetSubmitted()),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: AppColors.primary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(
                                  AppDimens.radiusPill,
                                ),
                              ),
                              elevation: 0,
                            ),
                            child: state.isLoading
                                ? const SizedBox(
                                    width: AppDimens.icon22,
                                    height: AppDimens.icon22,
                                    child: CircularProgressIndicator(
                                      color: AppColors.primary,
                                      strokeWidth: 2,
                                    ),
                                  )
                                : Text(
                                    'forgot_pin.confirm_reset_btn'.tr(),
                                    style: AppTextStyles.button.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                ],
                const SizedBox(height: AppDimens.space32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessStep(BuildContext context) {
    const double successCircleSize = 88;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppDimens.pagePadding),
      child: Column(
        children: [
          const Spacer(),
          Container(
            width: successCircleSize,
            height: successCircleSize,
            decoration: const BoxDecoration(
              color: AppColors.greenBg15,
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Icon(
                Icons.check_circle_outline_rounded,
                color: AppColors.green,
                size: AppDimens.icon48,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space24),
          Text(
            'forgot_pin.success_title'.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.h2.copyWith(color: AppColors.textDark),
          ),
          const SizedBox(height: AppDimens.space12),
          Text(
            'forgot_pin.success_subtitle'.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.greyMedium,
              height: 1.5,
            ),
          ),
          const Spacer(),
          SizedBox(
            width: double.infinity,
            height: AppDimens.buttonHeight,
            child: ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusPill),
                ),
                elevation: 0,
              ),
              child: Text(
                'forgot_pin.back_to_login'.tr(),
                style: AppTextStyles.button.copyWith(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space32),
        ],
      ),
    );
  }
}
