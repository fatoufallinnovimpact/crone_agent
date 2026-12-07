import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/models/agent_transaction_model.dart';
import '../../data/repositories/agent_repository.dart';
import '../../domain/bloc/transaction_detail_bloc.dart';

/// Détail d'une transaction (`GET /transactions/{id}`) + Reçu PDF + Envoi SMS/Email.
class TransactionDetailPage extends StatelessWidget {
  const TransactionDetailPage({super.key, required this.transaction});

  final AgentTransactionModel transaction;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => TransactionDetailBloc(
        initialTransaction: transaction,
        agentRepository: ctx.read<AgentRepository>(),
      )..add(TransactionDetailRequested(transaction.id)),
      child: const _TransactionDetailView(),
    );
  }
}

class _TransactionDetailView extends StatelessWidget {
  const _TransactionDetailView();

  String _buildReceiptText(AgentTransactionModel tx) {
    final typeLabel = tx.isCashIn
        ? 'cash_in.title'.tr()
        : (tx.isCashOut ? 'cash_out.title'.tr() : tx.transactionType);
    final lines = <String>[
      '${AppConfig.appName} — $typeLabel',
      '${'cash_op.amount_label'.tr()} : ${Formatters.amountWithCurrency(tx.amount)}',
      if (tx.functionalReference.isNotEmpty)
        '${'receipt.reference'.tr()} : ${tx.functionalReference}',
      if (tx.counterpartyName != null && tx.counterpartyName!.isNotEmpty)
        '${'cash_op.client_label'.tr()} : ${tx.counterpartyName}',
      if (tx.effectiveDate != null)
        '${'receipt.date'.tr()} : ${Formatters.displayDateTime(tx.effectiveDate!)}',
    ];
    return lines.join('\n');
  }

  Future<void> _launchNativeChannel(
    BuildContext context,
    AgentTransactionModel tx,
    String channel,
  ) async {
    final body = _buildReceiptText(tx);
    final Uri uri;
    if (channel == AppConfig.receiptChannelSms) {
      uri = Uri(scheme: 'sms', queryParameters: {'body': body});
    } else {
      uri = Uri(
        scheme: 'mailto',
        queryParameters: {
          'subject':
              '${'transactions.receipt_email_subject'.tr()} ${tx.functionalReference}',
          'body': body,
        },
      );
    }

    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      AppSnackbar.show(
        context,
        'transactions.app_unavailable'.tr(),
        type: SnackType.error,
      );
    }
  }

  Future<void> _showSendReceiptSheet(
    BuildContext context,
    AgentTransactionModel tx,
  ) async {
    final channel = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radius24),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.pagePadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: AppDimens.sheetHandleWidth,
                height: AppDimens.sheetHandleHeight,
                decoration: BoxDecoration(
                  color: AppColors.keyboardBorder,
                  borderRadius: BorderRadius.circular(AppDimens.radius8),
                ),
              ),
              const SizedBox(height: AppDimens.space16),
              Text(
                'transactions.send_receipt_title'.tr(),
                style: AppTextStyles.h3,
              ),
              const SizedBox(height: AppDimens.space6),
              Text(
                'transactions.send_receipt_subtitle'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: AppDimens.space16),
              Row(
                children: [
                  Expanded(
                    child: _CompactActionButton(
                      label: 'transactions.send_by_sms'.tr(),
                      icon: Icons.sms_outlined,
                      filled: true,
                      onPressed: () =>
                          Navigator.of(ctx).pop(AppConfig.receiptChannelSms),
                    ),
                  ),
                  const SizedBox(width: AppDimens.space10),
                  Expanded(
                    child: _CompactActionButton(
                      label: 'transactions.send_by_email'.tr(),
                      icon: Icons.email_outlined,
                      filled: false,
                      onPressed: () =>
                          Navigator.of(ctx).pop(AppConfig.receiptChannelEmail),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (channel != null && context.mounted) {
      await _launchNativeChannel(context, tx, channel);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<TransactionDetailBloc, TransactionDetailState>(
      listenWhen: (prev, curr) => prev.actionStatus != curr.actionStatus,
      listener: (context, state) {
        if (state.actionStatus == TransactionDetailActionStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        } else if (state.actionStatus ==
                TransactionDetailActionStatus.pdfReady &&
            state.pdfFilePath != null) {
          final fileName = state.pdfFilePath!.split('/').last;
          AppSnackbar.show(
            context,
            'transactions.pdf_saved'.tr(namedArgs: {'file': fileName}),
            type: SnackType.success,
          );
        }
      },
      builder: (context, state) {
        final tx = state.transaction;
        final isCashIn = tx.isCashIn;
        final date = tx.effectiveDate;

        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text('transactions.detail_title'.tr())),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(AppDimens.screenPadding),
                    child: Column(
                      children: [
                        // Carte montant + statut
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppDimens.space20),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius20),
                            border: Border.all(
                              color: AppColors.dividerLight,
                              width: AppDimens.borderThin,
                            ),
                          ),
                          child: Column(
                            children: [
                              Container(
                                width: AppDimens.actionTile,
                                height: AppDimens.actionTile,
                                decoration: BoxDecoration(
                                  color: isCashIn
                                      ? AppColors.cashInBg
                                      : AppColors.cashOutBg,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  isCashIn
                                      ? Icons.south_west_rounded
                                      : Icons.north_east_rounded,
                                  color: isCashIn
                                      ? AppColors.cashIn
                                      : AppColors.cashOut,
                                  size: AppDimens.icon28,
                                ),
                              ),
                              const SizedBox(height: AppDimens.space12),
                              Text(
                                Formatters.amountWithCurrency(tx.amount),
                                style: AppTextStyles.h1.copyWith(
                                  color: isCashIn
                                      ? AppColors.greenDark
                                      : AppColors.primary,
                                ),
                              ),
                              const SizedBox(height: AppDimens.space8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppDimens.space12,
                                  vertical: AppDimens.space4,
                                ),
                                decoration: BoxDecoration(
                                  color: tx.isCompleted
                                      ? AppColors.greenBg15
                                      : AppColors.commissionBg,
                                  borderRadius: BorderRadius.circular(
                                    AppDimens.radiusPill,
                                  ),
                                ),
                                child: Text(
                                  tx.status,
                                  style: AppTextStyles.caption.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: tx.isCompleted
                                        ? AppColors.greenDark
                                        : AppColors.commission,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: AppDimens.space16),

                        // Détails complets
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppDimens.space16),
                          decoration: BoxDecoration(
                            color: AppColors.white,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius16),
                            border: Border.all(
                              color: AppColors.dividerLight,
                              width: AppDimens.borderThin,
                            ),
                          ),
                          child: Column(
                            children: [
                              if (tx.functionalReference.isNotEmpty) ...[
                                _DetailRow(
                                  label: 'receipt.reference'.tr(),
                                  value: tx.functionalReference,
                                ),
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                              ],
                              if (tx.counterpartyName != null &&
                                  tx.counterpartyName!.isNotEmpty) ...[
                                _DetailRow(
                                  label: 'cash_op.client_label'.tr(),
                                  value: tx.counterpartyName!,
                                ),
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                              ],
                              if (tx.counterpartyPhone != null &&
                                  tx.counterpartyPhone!.isNotEmpty) ...[
                                _DetailRow(
                                  label: 'profile.field_phone'.tr(),
                                  value: tx.counterpartyPhone!,
                                ),
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                              ],
                              _DetailRow(
                                label: 'receipt.fees'.tr(),
                                value:
                                    Formatters.amountWithCurrency(tx.feeAmount),
                              ),
                              const Divider(
                                height: AppDimens.space20,
                                color: AppColors.divider,
                              ),
                              _DetailRow(
                                label: 'receipt.total'.tr(),
                                value: Formatters.amountWithCurrency(
                                  tx.totalAmount,
                                ),
                                bold: true,
                              ),
                              if (tx.description != null &&
                                  tx.description!.isNotEmpty) ...[
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                                _DetailRow(
                                  label: 'transactions.description'.tr(),
                                  value: tx.description!,
                                ),
                              ],
                              if (date != null) ...[
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                                _DetailRow(
                                  label: 'receipt.date'.tr(),
                                  value: Formatters.displayDateTime(date),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Actions compacts côte à côte : Télécharger PDF & Envoyer
                Padding(
                  padding: const EdgeInsets.all(AppDimens.screenPadding),
                  child: Row(
                    children: [
                      Expanded(
                        child: _CompactActionButton(
                          label: 'transactions.download_pdf'.tr(),
                          icon: Icons.download_rounded,
                          filled: true,
                          isLoading: state.isDownloading,
                          onPressed: () => context
                              .read<TransactionDetailBloc>()
                              .add(const TransactionReceiptDownloadRequested()),
                        ),
                      ),
                      const SizedBox(width: AppDimens.space10),
                      Expanded(
                        child: _CompactActionButton(
                          label: 'transactions.send_receipt'.tr(),
                          icon: Icons.send_outlined,
                          filled: false,
                          onPressed: () => _showSendReceiptSheet(context, tx),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  const _CompactActionButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onPressed,
    this.isLoading = false,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onPressed;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final bg = filled ? AppColors.accent : AppColors.white;
    final fg = AppColors.primary;

    return SizedBox(
      height: AppDimens.buttonCompactHeight,
      child: ElevatedButton(
        onPressed: isLoading ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: bg,
          foregroundColor: fg,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: AppDimens.space12),
          side: filled ? null : const BorderSide(color: AppColors.pinBorder),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppDimens.radius12),
          ),
        ),
        child: isLoading
            ? SizedBox(
                width: AppDimens.loaderSmall,
                height: AppDimens.loaderSmall,
                child: CircularProgressIndicator(
                  strokeWidth: AppDimens.strokeLoader,
                  color: fg,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: AppDimens.icon16),
                  const SizedBox(width: AppDimens.space6),
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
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
