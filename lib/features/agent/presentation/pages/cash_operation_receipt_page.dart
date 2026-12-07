import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../data/models/cash_operation_result_model.dart';
import '../../data/models/cash_operation_type.dart';

/// Reçu affiché après un Cash-in (`POST /agents/cash-in`) ou Cash-out (`POST /agents/cash-out`).
class CashOperationReceiptPage extends StatelessWidget {
  const CashOperationReceiptPage({
    super.key,
    required this.type,
    required this.result,
  });

  final CashOperationType type;
  final CashOperationResultModel result;

  @override
  Widget build(BuildContext context) {
    final prefix = type.i18nPrefix;
    final date = result.completedAt ?? result.createdAt;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) Navigator.of(context).pop(true);
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.pagePadding),
            child: Column(
              children: [
                const SizedBox(height: AppDimens.space24),
                Container(
                  width: AppDimens.successIcon,
                  height: AppDimens.successIcon,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: AppColors.successGradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: AppColors.primary,
                    size: AppDimens.icon48,
                  ),
                ),
                const SizedBox(height: AppDimens.space20),
                Text(
                  result.message ?? '$prefix.success'.tr(),
                  textAlign: TextAlign.center,
                  style: AppTextStyles.h2,
                ),
                const SizedBox(height: AppDimens.space8),
                Text(
                  Formatters.amountWithCurrency(result.amount),
                  style: AppTextStyles.h1.copyWith(color: AppColors.greenDark),
                ),
                const SizedBox(height: AppDimens.space24),
                Expanded(
                  child: SingleChildScrollView(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(AppDimens.space20),
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(AppDimens.radius20),
                        border: Border.all(
                          color: AppColors.dividerLight,
                          width: AppDimens.borderThin,
                        ),
                      ),
                      child: Column(
                        children: [
                          if (result.functionalReference.isNotEmpty) ...[
                            _ReceiptRow(
                              label: 'receipt.reference'.tr(),
                              value: result.functionalReference,
                            ),
                            const Divider(
                              height: AppDimens.space24,
                              color: AppColors.divider,
                            ),
                          ],
                          if (result.counterpartyName != null &&
                              result.counterpartyName!.isNotEmpty) ...[
                            _ReceiptRow(
                              label: 'cash_op.client_label'.tr(),
                              value: result.counterpartyName!,
                            ),
                            const Divider(
                              height: AppDimens.space24,
                              color: AppColors.divider,
                            ),
                          ],
                          if (result.counterpartyPhone != null &&
                              result.counterpartyPhone!.isNotEmpty) ...[
                            _ReceiptRow(
                              label: 'profile.field_phone'.tr(),
                              value: result.counterpartyPhone!,
                            ),
                            const Divider(
                              height: AppDimens.space24,
                              color: AppColors.divider,
                            ),
                          ],
                          _ReceiptRow(
                            label: 'cash_op.amount_label'.tr(),
                            value: Formatters.amountWithCurrency(result.amount),
                          ),
                          const Divider(
                            height: AppDimens.space24,
                            color: AppColors.divider,
                          ),
                          _ReceiptRow(
                            label: 'receipt.fees'.tr(),
                            value:
                                Formatters.amountWithCurrency(result.feeAmount),
                          ),
                          const Divider(
                            height: AppDimens.space24,
                            color: AppColors.divider,
                          ),
                          _ReceiptRow(
                            label: 'receipt.total'.tr(),
                            value: Formatters.amountWithCurrency(
                              result.totalAmount,
                            ),
                            bold: true,
                          ),
                          if (date != null) ...[
                            const Divider(
                              height: AppDimens.space24,
                              color: AppColors.divider,
                            ),
                            _ReceiptRow(
                              label: 'receipt.date'.tr(),
                              value: Formatters.displayDateTime(date),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.space16),
                AppPrimaryButton(
                  label: 'receipt.back_home'.tr(),
                  onPressed: () => Navigator.of(context).pop(true),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ReceiptRow extends StatelessWidget {
  const _ReceiptRow({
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
