import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../domain/bloc/security_bloc.dart';

/// Modal bottom sheet de changement de code PIN à 3 étapes
/// (design identique à Crone Marchand).
class ChangePinModal extends StatefulWidget {
  const ChangePinModal({super.key});

  static Future<bool?> show(BuildContext context) {
    final bloc = context.read<SecurityBloc>();
    return showModalBottomSheet<bool>(
      context: context,
      backgroundColor: AppColors.transparent,
      isScrollControlled: true,
      barrierColor: AppColors.overlayDark,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: const ChangePinModal(),
      ),
    );
  }

  @override
  State<ChangePinModal> createState() => _ChangePinModalState();
}

enum _PinStep { oldPin, newPin, confirmPin, success }

class _ChangePinModalState extends State<ChangePinModal> {
  static const double _handleWidth = 40;
  static const double _handleHeight = 4;
  static const double _dotSize = 16;
  static const double _keyHeight = 56;
  static const double _progressActiveWidth = 24;
  static const double _progressInactiveWidth = 8;
  static const double _progressHeight = 6;

  _PinStep _step = _PinStep.oldPin;
  String _currentInput = '';
  String _oldPin = '';
  String _newPin = '';
  String? _errorMessage;

  void _onKeyTap(String digit, bool isBusy) {
    if (isBusy || _step == _PinStep.success) return;
    if (_currentInput.length >= AppConfig.pinLength) return;

    setState(() {
      _errorMessage = null;
      _currentInput += digit;
    });

    if (_currentInput.length == AppConfig.pinLength) {
      _handlePinEntered(_currentInput);
    }
  }

  void _onDelete(bool isBusy) {
    if (isBusy || _step == _PinStep.success) return;
    if (_currentInput.isNotEmpty) {
      setState(() {
        _errorMessage = null;
        _currentInput = _currentInput.substring(0, _currentInput.length - 1);
      });
    }
  }

  void _handlePinEntered(String enteredPin) {
    switch (_step) {
      case _PinStep.oldPin:
        _oldPin = enteredPin;
        setState(() {
          _currentInput = '';
          _step = _PinStep.newPin;
        });
      case _PinStep.newPin:
        if (enteredPin == _oldPin) {
          setState(() {
            _errorMessage = 'security.change_pin_same_as_old'.tr();
            _currentInput = '';
          });
          return;
        }
        _newPin = enteredPin;
        setState(() {
          _currentInput = '';
          _step = _PinStep.confirmPin;
        });
      case _PinStep.confirmPin:
        if (enteredPin != _newPin) {
          setState(() {
            _errorMessage = 'security.change_pin_mismatch'.tr();
            _currentInput = '';
          });
          return;
        }
        context.read<SecurityBloc>().add(
              SecurityPinChangeRequested(oldPin: _oldPin, newPin: _newPin),
            );
      case _PinStep.success:
        break;
    }
  }

  void _onBack(bool isBusy) {
    if (isBusy) return;
    setState(() {
      _errorMessage = null;
      _currentInput = '';
      if (_step == _PinStep.confirmPin) {
        _step = _PinStep.newPin;
      } else if (_step == _PinStep.newPin) {
        _step = _PinStep.oldPin;
        _oldPin = '';
      } else {
        Navigator.of(context).pop(false);
      }
    });
  }

  String get _stepTitle => switch (_step) {
        _PinStep.oldPin => 'security.change_pin_current_step'.tr(),
        _PinStep.newPin => 'security.change_pin_new_step'.tr(),
        _PinStep.confirmPin => 'security.change_pin_confirm_step'.tr(),
        _PinStep.success => 'security.pin_changed_success'.tr(),
      };

  String get _stepSubtitle => switch (_step) {
        _PinStep.oldPin => 'security.change_pin_current_desc'.tr(),
        _PinStep.newPin => 'security.change_pin_new_desc'.tr(),
        _PinStep.confirmPin => 'security.change_pin_confirm_desc'.tr(),
        _PinStep.success => '',
      };

  int get _stepIndex => switch (_step) {
        _PinStep.oldPin => 1,
        _PinStep.newPin => 2,
        _PinStep.confirmPin => 3,
        _PinStep.success => 3,
      };

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<SecurityBloc, SecurityState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) async {
        if (state.status == SecurityStatus.pinChanged) {
          setState(() {
            _step = _PinStep.success;
            _errorMessage = null;
          });
          await Future<void>.delayed(const Duration(milliseconds: 900));
          if (context.mounted) {
            Navigator.of(context).pop(true);
          }
        } else if (state.status == SecurityStatus.failure &&
            state.error != null) {
          final msg = state.error!.message ??
              (state.error!.messageKey != null
                  ? state.error!.messageKey!.tr()
                  : 'errors.unknown'.tr());
          setState(() {
            _errorMessage = msg;
            _step = _PinStep.oldPin;
            _currentInput = '';
            _oldPin = '';
            _newPin = '';
          });
        }
      },
      builder: (context, state) {
        final isBusy = state.isBusy;

        return Container(
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppDimens.radius20),
            ),
          ),
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewPadding.bottom + AppDimens.space24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: AppDimens.space12),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: AppDimens.space16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_step != _PinStep.oldPin && _step != _PinStep.success)
                      IconButton(
                        onPressed: () => _onBack(isBusy),
                        icon: const Icon(
                          Icons.arrow_back,
                          color: AppColors.textPrimary,
                          size: AppDimens.icon22,
                        ),
                      )
                    else
                      const SizedBox(width: AppDimens.avatar),
                    Container(
                      width: _handleWidth,
                      height: _handleHeight,
                      decoration: BoxDecoration(
                        color: AppColors.greyLight,
                        borderRadius: BorderRadius.circular(AppDimens.space2),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(false),
                      icon: const Icon(
                        Icons.close,
                        color: AppColors.textPrimary,
                        size: AppDimens.icon22,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.space8),
              if (_step != _PinStep.success)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(3, (index) {
                    final isCurrent = index + 1 == _stepIndex;
                    final isDone = index + 1 < _stepIndex;
                    return Container(
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppDimens.space4,
                      ),
                      width: isCurrent
                          ? _progressActiveWidth
                          : _progressInactiveWidth,
                      height: _progressHeight,
                      decoration: BoxDecoration(
                        color: (isCurrent || isDone)
                            ? AppColors.green
                            : AppColors.greyLight,
                        borderRadius: BorderRadius.circular(AppDimens.space4),
                      ),
                    );
                  }),
                ),
              const SizedBox(height: AppDimens.space18),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.pagePadding,
                ),
                child: Column(
                  children: [
                    Text(
                      _stepTitle,
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h3.copyWith(fontSize: 20),
                    ),
                    if (_stepSubtitle.isNotEmpty) ...[
                      const SizedBox(height: AppDimens.space6),
                      Text(
                        _stepSubtitle,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodySmall.copyWith(
                          color: AppColors.grey,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppDimens.space24),
              if (_step == _PinStep.success)
                Container(
                  padding: const EdgeInsets.all(AppDimens.space16),
                  decoration: const BoxDecoration(
                    color: AppColors.greenBg15,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check,
                    color: AppColors.green,
                    size: AppDimens.space40,
                  ),
                )
              else if (isBusy)
                const SizedBox(
                  height: AppDimens.icon24,
                  child: Center(
                    child: SizedBox(
                      width: AppDimens.icon22,
                      height: AppDimens.icon22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.5,
                        color: AppColors.green,
                      ),
                    ),
                  ),
                )
              else
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(AppConfig.pinLength, (i) {
                    final isFilled = i < _currentInput.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      margin: const EdgeInsets.symmetric(
                        horizontal: AppDimens.space10,
                      ),
                      width: _dotSize,
                      height: _dotSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled
                            ? AppColors.green
                            : AppColors.transparent,
                        border: Border.all(
                          color: isFilled
                              ? AppColors.green
                              : (_errorMessage != null
                                  ? AppColors.danger
                                  : AppColors.pinDotBorder),
                          width: AppDimens.borderMedium,
                        ),
                      ),
                    );
                  }),
                ),
              if (_errorMessage != null && _errorMessage!.isNotEmpty) ...[
                const SizedBox(height: AppDimens.space16),
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.pagePadding,
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimens.space14,
                      vertical: AppDimens.space8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.dangerBg12,
                      borderRadius: BorderRadius.circular(AppDimens.radius8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: AppColors.danger,
                          size: AppDimens.icon16,
                        ),
                        const SizedBox(width: AppDimens.space8),
                        Flexible(
                          child: Text(
                            _errorMessage!,
                            textAlign: TextAlign.center,
                            style: AppTextStyles.bodySmall.copyWith(
                              color: AppColors.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else
                const SizedBox(height: AppDimens.space12),
              const SizedBox(height: AppDimens.space16),
              if (_step != _PinStep.success)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.pagePadding,
                  ),
                  child: _ModalPinKeypad(
                    keyHeight: _keyHeight,
                    onKeyTap: (d) => _onKeyTap(d, isBusy),
                    onDelete: () => _onDelete(isBusy),
                  ),
                ),
              const SizedBox(height: AppDimens.space8),
            ],
          ),
        );
      },
    );
  }
}

class _ModalPinKeypad extends StatelessWidget {
  const _ModalPinKeypad({
    required this.keyHeight,
    required this.onKeyTap,
    required this.onDelete,
  });

  final double keyHeight;
  final ValueChanged<String> onKeyTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildRow(const ['1', '2', '3']),
        const SizedBox(height: AppDimens.space10),
        _buildRow(const ['4', '5', '6']),
        const SizedBox(height: AppDimens.space10),
        _buildRow(const ['7', '8', '9']),
        const SizedBox(height: AppDimens.space10),
        Row(
          children: [
            Expanded(child: SizedBox(height: keyHeight)),
            const SizedBox(width: AppDimens.space10),
            Expanded(child: _buildKey(label: '0', onTap: () => onKeyTap('0'))),
            const SizedBox(width: AppDimens.space10),
            Expanded(
              child: _buildKey(
                icon: Icons.backspace_outlined,
                onTap: onDelete,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildRow(List<String> keys) {
    return Row(
      children: [
        for (var i = 0; i < keys.length; i++) ...[
          if (i > 0) const SizedBox(width: AppDimens.space10),
          Expanded(
            child: _buildKey(
              label: keys[i],
              onTap: () => onKeyTap(keys[i]),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildKey({
    String? label,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: AppColors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimens.radius12),
        splashColor: AppColors.navyLightBg10,
        child: Container(
          height: keyHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.pinKeyBg,
            borderRadius: BorderRadius.circular(AppDimens.radius12),
          ),
          child: label != null
              ? Text(
                  label,
                  style: AppTextStyles.h3.copyWith(
                    color: AppColors.successStep,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                )
              : Icon(
                  icon,
                  color: AppColors.successStep,
                  size: AppDimens.icon22,
                ),
        ),
      ),
    );
  }
}
