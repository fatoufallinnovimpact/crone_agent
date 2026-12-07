import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../../core/widgets/numeric_keypad.dart';
import '../../../../core/widgets/pin_dots.dart';
import '../../../auth/presentation/widgets/phone_display_field.dart';
import '../../data/models/cash_operation_type.dart';
import '../../data/models/qr_scan_result_model.dart';
import '../../data/repositories/agent_repository.dart';
import '../../domain/bloc/cash_operation_bloc.dart';
import 'cash_operation_receipt_page.dart';

/// Écran Cash-in / Cash-out :
/// - Mode QR : Montant → PIN → Reçu
/// - Mode Téléphone : Téléphone → Montant → PIN → Reçu
class CashOperationPage extends StatelessWidget {
  const CashOperationPage({
    super.key,
    required this.type,
    this.qrResult,
  });

  final CashOperationType type;
  final QrScanResultModel? qrResult;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => CashOperationBloc(
        type: type,
        qrResult: qrResult,
        agentRepository: ctx.read<AgentRepository>(),
      ),
      child: const _CashOperationView(),
    );
  }
}

class _CashOperationView extends StatelessWidget {
  const _CashOperationView();

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<CashOperationBloc, CashOperationState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == CashOpStatus.failure && state.error != null) {
          AppSnackbar.error(context, state.error!);
        } else if (state.status == CashOpStatus.success &&
            state.result != null) {
          Navigator.of(context).pushReplacement(
            AppRoutes.fade(
              CashOperationReceiptPage(
                type: state.type,
                result: state.result!,
              ),
            ),
          );
        }
      },
      builder: (context, state) {
        final isCashIn = state.type == CashOperationType.cashIn;
        final accentColor = isCashIn ? AppColors.cashIn : AppColors.cashOut;
        final accentBg = isCashIn ? AppColors.cashInBg : AppColors.cashOutBg;
        final prefix = state.type.i18nPrefix;
        final isFirstStep = state.stepNumber == 1;

        return PopScope(
          canPop: isFirstStep,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !isFirstStep) {
              context
                  .read<CashOperationBloc>()
                  .add(const CashOpBackStepPressed());
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.white,
            resizeToAvoidBottomInset: false,
            appBar: AppBar(
              title: Text('$prefix.title'.tr()),
              leading: IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  if (isFirstStep) {
                    Navigator.of(context).pop();
                  } else {
                    context
                        .read<CashOperationBloc>()
                        .add(const CashOpBackStepPressed());
                  }
                },
              ),
            ),
            body: SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppDimens.pagePadding,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: AppDimens.space8),
                            // Badge opération + étape
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: AppDimens.space12,
                                    vertical: AppDimens.space6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: accentBg,
                                    borderRadius: BorderRadius.circular(
                                      AppDimens.radiusPill,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        isCashIn
                                            ? Icons.south_west_rounded
                                            : Icons.north_east_rounded,
                                        color: accentColor,
                                        size: AppDimens.icon16,
                                      ),
                                      const SizedBox(width: AppDimens.space6),
                                      Text(
                                        '$prefix.short_desc'.tr(),
                                        style: AppTextStyles.caption.copyWith(
                                          color: accentColor,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  '${state.stepNumber} / ${state.totalSteps}',
                                  style: AppTextStyles.caption.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: AppDimens.space14),

                            // Bandeau Client identifié par QR (uniquement en mode QR)
                            if (state.qrResult != null) ...[
                              _ScannedClientBanner(qrResult: state.qrResult!),
                              const SizedBox(height: AppDimens.space20),
                            ] else
                              const SizedBox(height: AppDimens.space8),

                            if (state.step == CashOpStep.phone)
                              ..._buildPhoneStep(context, state, prefix)
                            else if (state.step == CashOpStep.amount)
                              ..._buildAmountStep(
                                context,
                                state,
                                isCashIn: isCashIn,
                              )
                            else
                              ..._buildPinStep(context, state),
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

  List<Widget> _buildPhoneStep(
    BuildContext context,
    CashOperationState state,
    String prefix,
  ) {
    return [
      Text('cash_op.client_phone_title'.tr(), style: AppTextStyles.h2),
      const SizedBox(height: AppDimens.space6),
      Text('$prefix.phone_hint_desc'.tr(), style: AppTextStyles.hint),
      const SizedBox(height: AppDimens.space20),
      PhoneDisplayField(phone: state.clientPhone),
      const Spacer(),
      const SizedBox(height: AppDimens.space16),
      AppPrimaryButton(
        label: 'login.continue'.tr(),
        onPressed: state.isPhoneValid
            ? () => context
                .read<CashOperationBloc>()
                .add(const CashOpNextStepPressed())
            : null,
      ),
      const SizedBox(height: AppDimens.space16),
      NumericKeypad(
        onKeyTap: (d) =>
            context.read<CashOperationBloc>().add(CashOpDigitPressed(d)),
        onDelete: () =>
            context.read<CashOperationBloc>().add(const CashOpDeletePressed()),
      ),
      const SizedBox(height: AppDimens.space16),
    ];
  }

  List<Widget> _buildAmountStep(
    BuildContext context,
    CashOperationState state, {
    required bool isCashIn,
  }) {
    return [
      Text('cash_op.amount_title'.tr(), style: AppTextStyles.h2),
      const SizedBox(height: AppDimens.space4),
      Text(
        '${'cash_op.client_label'.tr()} : ${state.clientSummaryLabel}',
        style: AppTextStyles.hint,
      ),
      const SizedBox(height: AppDimens.space24),
      Center(
        child: Column(
          children: [
            Text(
              state.amount == 0 ? '0' : Formatters.amount(state.amount),
              style: AppTextStyles.amountInput.copyWith(
                color: state.amount == 0 ? AppColors.grey : AppColors.primary,
              ),
            ),
            const SizedBox(height: AppDimens.space4),
            Text(AppConfig.currency, style: AppTextStyles.hint),
          ],
        ),
      ),
      const SizedBox(height: AppDimens.space20),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (final quick in AppConfig.quickAmounts) ...[
              _QuickAmountChip(
                amount: quick,
                selected: state.amount == quick,
                onTap: () => context
                    .read<CashOperationBloc>()
                    .add(CashOpQuickAmountSelected(quick)),
              ),
              const SizedBox(width: AppDimens.space8),
            ],
          ],
        ),
      ),
      const Spacer(),
      const SizedBox(height: AppDimens.space16),
      AppPrimaryButton(
        label: 'login.continue'.tr(),
        variant: isCashIn ? AppButtonVariant.accent : AppButtonVariant.primary,
        onPressed: state.isAmountValid
            ? () => context
                .read<CashOperationBloc>()
                .add(const CashOpNextStepPressed())
            : null,
      ),
      const SizedBox(height: AppDimens.space16),
      NumericKeypad(
        onKeyTap: (d) =>
            context.read<CashOperationBloc>().add(CashOpDigitPressed(d)),
        onDelete: () =>
            context.read<CashOperationBloc>().add(const CashOpDeletePressed()),
      ),
      const SizedBox(height: AppDimens.space16),
    ];
  }

  List<Widget> _buildPinStep(BuildContext context, CashOperationState state) {
    return [
      Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppDimens.space16),
        decoration: BoxDecoration(
          color: AppColors.cardLight,
          borderRadius: BorderRadius.circular(AppDimens.radius16),
          border: Border.all(
            color: AppColors.dividerLight,
            width: AppDimens.borderThin,
          ),
        ),
        child: Column(
          children: [
            _SummaryRow(
              label: 'cash_op.client_label'.tr(),
              value: state.clientSummaryLabel,
            ),
            const Divider(
              height: AppDimens.space20,
              color: AppColors.dividerLight,
            ),
            _SummaryRow(
              label: 'cash_op.amount_label'.tr(),
              value: Formatters.amountWithCurrency(state.amount),
              bold: true,
            ),
          ],
        ),
      ),
      const Spacer(),
      Center(
        child: Column(
          children: [
            Text('cash_op.enter_agent_pin'.tr(), style: AppTextStyles.h3),
            const SizedBox(height: AppDimens.space16),
            PinDots(filledCount: state.agentPin.length),
            const SizedBox(height: AppDimens.space16),
            SizedBox(
              height: AppDimens.space24,
              child: state.isSubmitting
                  ? Row(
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
                          'cash_op.processing'.tr(),
                          style: AppTextStyles.tileTitle.copyWith(
                            color: AppColors.primary,
                          ),
                        ),
                      ],
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
      const Spacer(),
      IgnorePointer(
        ignoring: state.isSubmitting,
        child: NumericKeypad(
          onKeyTap: (d) =>
              context.read<CashOperationBloc>().add(CashOpDigitPressed(d)),
          onDelete: () => context
              .read<CashOperationBloc>()
              .add(const CashOpDeletePressed()),
        ),
      ),
      const SizedBox(height: AppDimens.space16),
    ];
  }
}

class _ScannedClientBanner extends StatelessWidget {
  const _ScannedClientBanner({required this.qrResult});

  final QrScanResultModel qrResult;

  @override
  Widget build(BuildContext context) {
    final name = qrResult.displayName;
    final masked = qrResult.phoneMasked ?? qrResult.phone;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimens.space12),
      decoration: BoxDecoration(
        color: AppColors.greenBg8,
        borderRadius: BorderRadius.circular(AppDimens.radius12),
        border: Border.all(
          color: AppColors.greenBg15,
          width: AppDimens.borderThin,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: AppDimens.iconButton,
            height: AppDimens.iconButton,
            decoration: const BoxDecoration(
              color: AppColors.greenBg15,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.verified_rounded,
              color: AppColors.greenDark,
              size: AppDimens.icon20,
            ),
          ),
          const SizedBox(width: AppDimens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  (name != null && name.isNotEmpty)
                      ? name
                      : 'scanner.qr_verified'.tr(),
                  style: AppTextStyles.tileTitle,
                ),
                if (masked != null && masked.isNotEmpty) ...[
                  const SizedBox(height: AppDimens.space2),
                  Text(masked, style: AppTextStyles.caption),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickAmountChip extends StatelessWidget {
  const _QuickAmountChip({
    required this.amount,
    required this.selected,
    required this.onTap,
  });

  final int amount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimens.space14,
          vertical: AppDimens.space8,
        ),
        decoration: BoxDecoration(
          color: selected ? AppColors.primary : AppColors.cardLight,
          borderRadius: BorderRadius.circular(AppDimens.radiusPill),
          border: Border.all(
            color: selected ? AppColors.primary : AppColors.keyboardBorder,
            width: AppDimens.borderThin,
          ),
        ),
        child: Text(
          Formatters.amount(amount),
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w600,
            color: selected ? AppColors.white : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.bold = false,
  });

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          textAlign: TextAlign.left,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.textMuted),
        ),
        const SizedBox(width: AppDimens.space16),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: (bold ? AppTextStyles.h3 : AppTextStyles.tileTitle).copyWith(
              color: AppColors.textPrimary,
            ),
          ),
        ),
      ],
    );
  }
}
