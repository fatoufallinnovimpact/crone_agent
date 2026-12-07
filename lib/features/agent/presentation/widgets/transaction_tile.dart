import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/agent_transaction_model.dart';

/// Carte réutilisable d'une transaction (Accueil & Commissions).
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.onTap,
  });

  final AgentTransactionModel transaction;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isCashIn = transaction.isCashIn;
    final iconColor = isCashIn ? AppColors.cashIn : AppColors.cashOut;
    final iconBg = isCashIn ? AppColors.cashInBg : AppColors.cashOutBg;
    final typeLabel = isCashIn
        ? 'cash_in.title'.tr()
        : (transaction.isCashOut
            ? 'cash_out.title'.tr()
            : transaction.transactionType);
    final title = (transaction.counterpartyName != null &&
            transaction.counterpartyName!.isNotEmpty)
        ? transaction.counterpartyName!
        : typeLabel;
    final date = transaction.effectiveDate;

    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppDimens.radius16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppDimens.space14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radius16),
            border: Border.all(
              color: AppColors.dividerLight,
              width: AppDimens.borderThin,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: AppDimens.avatar,
                height: AppDimens.avatar,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppDimens.radius12),
                ),
                child: Icon(
                  isCashIn
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: iconColor,
                  size: AppDimens.icon22,
                ),
              ),
              const SizedBox(width: AppDimens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.tileTitle,
                    ),
                    const SizedBox(height: AppDimens.space4),
                    Text(
                      date != null
                          ? '$typeLabel • ${Formatters.displayDateTime(date)}'
                          : typeLabel,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimens.space8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    Formatters.amountWithCurrency(transaction.amount),
                    style: AppTextStyles.tileTitle.copyWith(
                      color: isCashIn ? AppColors.greenDark : AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: AppDimens.space2),
                  const Icon(
                    Icons.chevron_right_rounded,
                    size: AppDimens.icon16,
                    color: AppColors.grey,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
