import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/biometric/biometric_service.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/domain/bloc/login_bloc.dart';
import '../../../auth/presentation/pages/login_phone_page.dart';
import '../../data/repositories/agent_repository.dart';
import '../../domain/bloc/security_bloc.dart';

/// Page Changement de numéro reproduisant le design exact de Crone Marchand
/// (`POST /auth/users/me/phone/initiate` & `POST /auth/users/me/phone/confirm`).
class ChangePhonePage extends StatelessWidget {
  const ChangePhonePage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => SecurityBloc(authRepository: ctx.read<AuthRepository>()),
      child: const _ChangePhoneView(),
    );
  }
}

class _ChangePhoneView extends StatefulWidget {
  const _ChangePhoneView();

  @override
  State<_ChangePhoneView> createState() => _ChangePhoneViewState();
}

class _ChangePhoneViewState extends State<_ChangePhoneView> {
  final _pinCtrl = TextEditingController();
  final _newPhoneCtrl = TextEditingController();
  final _oldOtpCtrl = TextEditingController();
  final _newOtpCtrl = TextEditingController();

  int _step = 0; // 0 = Nouveau numéro + PIN, 1 = Double OTP
  String _currentPhone = '';
  bool _obscurePin = true;
  String? _errorBanner;

  @override
  void initState() {
    super.initState();
    _loadCurrentPhone();
  }

  Future<void> _loadCurrentPhone() async {
    final phone = await context.read<AuthRepository>().getSavedPhone();
    if (mounted && phone != null && phone.isNotEmpty) {
      setState(() => _currentPhone = phone);
    }
  }

  @override
  void dispose() {
    _pinCtrl.dispose();
    _newPhoneCtrl.dispose();
    _oldOtpCtrl.dispose();
    _newOtpCtrl.dispose();
    super.dispose();
  }

  void _submitInitiate() {
    FocusScope.of(context).unfocus();
    final phone = _newPhoneCtrl.text.trim();
    final pin = _pinCtrl.text.trim();

    if (phone.length != AppConfig.phoneLength) {
      setState(() => _errorBanner = 'security.change_phone_invalid_number'.tr());
      return;
    }
    if (_currentPhone.isNotEmpty &&
        Formatters.fullPhone(phone) == _currentPhone) {
      setState(() => _errorBanner = 'security.change_phone_same_number'.tr());
      return;
    }
    if (pin.length != AppConfig.pinLength) {
      setState(() => _errorBanner = 'security.change_phone_pin_required'.tr());
      return;
    }

    setState(() => _errorBanner = null);
    context.read<SecurityBloc>().add(
          SecurityPhoneInitiateRequested(pin: pin, newLocalPhone: phone),
        );
  }

  void _submitConfirm() {
    FocusScope.of(context).unfocus();
    final oldOtp = _oldOtpCtrl.text.trim();
    final newOtp = _newOtpCtrl.text.trim();
    if (oldOtp.length < 4 || newOtp.length < 4) {
      setState(() => _errorBanner = 'security.change_phone_otp_required'.tr());
      return;
    }
    setState(() => _errorBanner = null);
    context.read<SecurityBloc>().add(
          SecurityPhoneConfirmRequested(
            newLocalPhone: _newPhoneCtrl.text.trim(),
            oldPhoneOtp: oldOtp,
            newPhoneOtp: newOtp,
          ),
        );
  }

  Future<void> _showSuccessDialog() async {
    final authRepo = context.read<AuthRepository>();
    final bioService = context.read<BiometricService>();
    final agentRepo = context.read<AgentRepository>();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius20),
        ),
        contentPadding: const EdgeInsets.fromLTRB(
          AppDimens.pagePadding,
          AppDimens.space24,
          AppDimens.pagePadding,
          AppDimens.space20,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: AppDimens.emptyIcon,
              height: AppDimens.emptyIcon,
              decoration: const BoxDecoration(
                color: AppColors.greenBg15,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check_circle_rounded,
                color: AppColors.greenDark,
                size: AppDimens.icon32,
              ),
            ),
            const SizedBox(height: AppDimens.space16),
            Text(
              'security.change_phone_success_title'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.h3,
            ),
            const SizedBox(height: AppDimens.space10),
            Text(
              'security.change_phone_success_desc'.tr(),
              textAlign: TextAlign.center,
              style: AppTextStyles.bodySmall,
            ),
            const SizedBox(height: AppDimens.space20),
            AppPrimaryButton(
              label: 'security.change_phone_reconnect_btn'.tr(),
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                final loginBloc = LoginBloc(
                  authRepository: authRepo,
                  biometricService: bioService,
                  agentRepository: agentRepo,
                )..add(const LoginStarted());
                Navigator.of(context, rootNavigator: true).pushAndRemoveUntil(
                  AppRoutes.slideUp(
                    BlocProvider.value(
                      value: loginBloc,
                      child: const LoginPhonePage(),
                    ),
                  ),
                  (_) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return BlocConsumer<SecurityBloc, SecurityState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == SecurityStatus.phoneOtpSent) {
          setState(() {
            _step = 1;
            _errorBanner = null;
          });
          AppSnackbar.show(
            context,
            'security.phone_otp_sent'.tr(),
            type: SnackType.success,
          );
        } else if (state.status == SecurityStatus.phoneChanged) {
          _showSuccessDialog();
        } else if (state.status == SecurityStatus.failure &&
            state.error != null) {
          setState(() => _errorBanner = AppSnackbar.resolve(state.error!));
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.primary,
          body: GestureDetector(
            onTap: () => FocusScope.of(context).unfocus(),
            behavior: HitTestBehavior.translucent,
            child: Column(
              children: [
                _buildHeader(context, topPadding, state.isBusy),
                Expanded(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.vertical(
                        top: Radius.circular(AppDimens.radius24),
                      ),
                    ),
                    child: SingleChildScrollView(
                      padding: EdgeInsets.fromLTRB(
                        AppDimens.space20,
                        AppDimens.space20,
                        AppDimens.space20,
                        bottomPadding + AppDimens.space24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildStepIndicator(),
                          const SizedBox(height: AppDimens.space20),
                          if (_errorBanner != null) _buildErrorBanner(_errorBanner!),
                          if (_step == 0)
                            _buildStep1(state.isBusy)
                          else
                            _buildStep2(state.isBusy),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, double topPadding, bool isBusy) {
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
              left: AppDimens.space20,
              right: AppDimens.space20,
              bottom: AppDimens.space24,
            ),
            child: Row(
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {
                    if (_step == 1 && !isBusy) {
                      setState(() {
                        _step = 0;
                        _errorBanner = null;
                      });
                    } else {
                      Navigator.of(context).pop();
                    }
                  },
                  child: Container(
                    width: AppDimens.iconButton,
                    height: AppDimens.iconButton,
                    decoration: BoxDecoration(
                      color: AppColors.whiteBg10,
                      borderRadius: BorderRadius.circular(AppDimens.radius10),
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      color: AppColors.white,
                      size: AppDimens.icon20,
                    ),
                  ),
                ),
                const SizedBox(width: AppDimens.space14),
                Expanded(
                  child: Text(
                    'security.change_phone_title'.tr(),
                    style: AppTextStyles.h2.copyWith(color: AppColors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Row(
      children: [
        Expanded(
          child: Container(
            height: AppDimens.space4,
            decoration: BoxDecoration(
              color: AppColors.green,
              borderRadius: BorderRadius.circular(AppDimens.space2),
            ),
          ),
        ),
        const SizedBox(width: AppDimens.space8),
        Expanded(
          child: Container(
            height: AppDimens.space4,
            decoration: BoxDecoration(
              color: _step >= 1 ? AppColors.green : AppColors.dividerLight,
              borderRadius: BorderRadius.circular(AppDimens.space2),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildErrorBanner(String message) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppDimens.space14,
        vertical: AppDimens.space12,
      ),
      margin: const EdgeInsets.only(bottom: AppDimens.space16),
      decoration: BoxDecoration(
        color: AppColors.dangerBg8,
        borderRadius: BorderRadius.circular(AppDimens.radius12),
        border: Border.all(color: AppColors.danger),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            color: AppColors.danger,
            size: AppDimens.icon20,
          ),
          const SizedBox(width: AppDimens.space10),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.danger,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStep1(bool isBusy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppDimens.space16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppDimens.radius16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('security.change_phone_step1_title'.tr(),
                  style: AppTextStyles.h3),
              const SizedBox(height: AppDimens.space6),
              Text('security.change_phone_desc'.tr(),
                  style: AppTextStyles.bodySmall),
              if (_currentPhone.isNotEmpty) ...[
                const SizedBox(height: AppDimens.space16),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.space14,
                    vertical: AppDimens.space12,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(AppDimens.radius12),
                    border: Border.all(color: AppColors.dividerLight),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.phone_iphone_rounded,
                        size: AppDimens.icon20,
                        color: AppColors.primary,
                      ),
                      const SizedBox(width: AppDimens.space10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'security.change_phone_current_label'.tr(),
                            style: AppTextStyles.caption,
                          ),
                          const SizedBox(height: AppDimens.space2),
                          Text(_currentPhone, style: AppTextStyles.tileTitle),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: AppDimens.space16),
              Text('security.new_phone_label'.tr(),
                  style: AppTextStyles.tileTitle),
              const SizedBox(height: AppDimens.space8),
              Container(
                height: AppDimens.inputHeight,
                decoration: BoxDecoration(
                  color: AppColors.cardLight,
                  borderRadius: BorderRadius.circular(AppDimens.radius12),
                  border: Border.all(color: AppColors.dividerLight),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: AppDimens.space14),
                child: Row(
                  children: [
                    const Text(
                      AppConfig.countryFlag,
                      style: TextStyle(fontSize: AppDimens.flagFont),
                    ),
                    const SizedBox(width: AppDimens.space8),
                    Text(
                      AppConfig.dialCode,
                      style: AppTextStyles.body
                          .copyWith(color: AppColors.dialCode),
                    ),
                    const SizedBox(width: AppDimens.space10),
                    Container(
                      width: AppDimens.divider,
                      height: AppDimens.dialDivider,
                      color: AppColors.pinBorder,
                    ),
                    const SizedBox(width: AppDimens.space10),
                    Expanded(
                      child: TextField(
                        controller: _newPhoneCtrl,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(
                              AppConfig.phoneLength),
                        ],
                        style: AppTextStyles.body,
                        decoration: InputDecoration(
                          border: InputBorder.none,
                          hintText: 'login.phone_hint'.tr(),
                          hintStyle: AppTextStyles.body
                              .copyWith(color: AppColors.grey),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.space16),
              Text('security.current_pin_label'.tr(),
                  style: AppTextStyles.tileTitle),
              const SizedBox(height: AppDimens.space8),
              TextField(
                controller: _pinCtrl,
                obscureText: _obscurePin,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(AppConfig.pinLength),
                ],
                style: AppTextStyles.body,
                decoration: InputDecoration(
                  hintText: '••••',
                  filled: true,
                  fillColor: AppColors.cardLight,
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePin
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.textHint,
                      size: AppDimens.icon20,
                    ),
                    onPressed: () =>
                        setState(() => _obscurePin = !_obscurePin),
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radius12),
                    borderSide: const BorderSide(color: AppColors.dividerLight),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppDimens.radius12),
                    borderSide: const BorderSide(color: AppColors.dividerLight),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.space20),
        AppPrimaryButton(
          label: 'login.continue'.tr(),
          isLoading: isBusy,
          onPressed: _submitInitiate,
        ),
      ],
    );
  }

  Widget _buildStep2(bool isBusy) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(AppDimens.space16),
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(AppDimens.radius16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('security.change_phone_step2_title'.tr(),
                  style: AppTextStyles.h3),
              const SizedBox(height: AppDimens.space6),
              Text('security.double_otp_desc'.tr(),
                  style: AppTextStyles.bodySmall),
              const SizedBox(height: AppDimens.space16),
              _OtpField(
                controller: _oldOtpCtrl,
                label: 'security.old_phone_otp_label'.tr(),
              ),
              const SizedBox(height: AppDimens.space14),
              _OtpField(
                controller: _newOtpCtrl,
                label: 'security.new_phone_otp_label'.tr(),
              ),
              const SizedBox(height: AppDimens.space12),
              Center(
                child: TextButton(
                  onPressed: isBusy ? null : _submitInitiate,
                  child: Text(
                    'forgot_pin.resend'.tr(),
                    style: AppTextStyles.bodySmall.copyWith(
                      color: AppColors.navyLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppDimens.space20),
        AppPrimaryButton(
          label: 'common.confirm'.tr(),
          isLoading: isBusy,
          onPressed: _submitConfirm,
        ),
      ],
    );
  }
}

class _OtpField extends StatelessWidget {
  const _OtpField({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ],
      style: AppTextStyles.body,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.cardLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          borderSide: const BorderSide(color: AppColors.dividerLight),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          borderSide: const BorderSide(color: AppColors.dividerLight),
        ),
      ),
    );
  }
}
