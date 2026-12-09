import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/models/commission_item_model.dart';
import '../../data/models/commission_period.dart';
import '../../domain/bloc/commissions_bloc.dart';
import '../widgets/transaction_tile.dart';
import 'transaction_detail_page.dart';

/// Écran Commissions & Transactions connecté à `GET /agents/me/commissions`
/// et `GET /transactions`.
class CommissionsPage extends StatelessWidget {
  const CommissionsPage({super.key});

  @override
  Widget build(BuildContext context) {
    context.locale;
    return BlocConsumer<CommissionsBloc, CommissionsState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == CommissionsStatus.failure && state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text('commissions.title'.tr())),
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              context
                  .read<CommissionsBloc>()
                  .add(const CommissionsRefreshRequested());
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(AppDimens.screenPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ── Sélecteur de période ───────────────────────────────
                  Container(
                    padding: const EdgeInsets.all(AppDimens.space4),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppDimens.radius12),
                      border: Border.all(
                        color: AppColors.dividerLight,
                        width: AppDimens.borderThin,
                      ),
                    ),
                    child: Row(
                      children: [
                        for (final period in CommissionPeriod.values)
                          Expanded(
                            child: GestureDetector(
                              onTap: () => context
                                  .read<CommissionsBloc>()
                                  .add(CommissionsPeriodSelected(period)),
                              child: AnimatedContainer(
                                duration: AppConfig.switcherDuration,
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppDimens.space10,
                                ),
                                decoration: BoxDecoration(
                                  color: state.period == period
                                      ? AppColors.primary
                                      : AppColors.transparent,
                                  borderRadius: BorderRadius.circular(
                                    AppDimens.radius10,
                                  ),
                                ),
                                alignment: Alignment.center,
                                child: Text(
                                  period.i18nKey.tr(),
                                  style: AppTextStyles.bodySmall.copyWith(
                                    fontWeight: FontWeight.w600,
                                    color: state.period == period
                                        ? AppColors.white
                                        : AppColors.textSecondary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppDimens.space16),

                  // ── Carte total commissions ────────────────────────────
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(AppDimens.space20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: AppColors.balanceGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(AppDimens.radius20),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(AppDimens.space8),
                              decoration: BoxDecoration(
                                color: AppColors.whiteBg10,
                                borderRadius:
                                    BorderRadius.circular(AppDimens.radius10),
                              ),
                              child: const Icon(
                                Icons.workspace_premium_outlined,
                                color: AppColors.greenLight,
                                size: AppDimens.icon20,
                              ),
                            ),
                            const SizedBox(width: AppDimens.space10),
                            Text(
                              'commissions.total_earned'.tr(),
                              style: AppTextStyles.cardLabelLight,
                            ),
                          ],
                        ),
                        const SizedBox(height: AppDimens.space14),
                        if (state.isLoading && state.items.isEmpty)
                          const SizedBox(
                            width: AppDimens.loaderButton,
                            height: AppDimens.loaderButton,
                            child: CircularProgressIndicator(
                              strokeWidth: AppDimens.strokeLoader,
                              color: AppColors.white,
                            ),
                          )
                        else
                          Text(
                            Formatters.amountWithCurrency(state.totalCommission),
                            style: AppTextStyles.displayAmount,
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppDimens.space16),

                  // ── Métriques volume & nombre d'opérations ─────────────
                  Row(
                    children: [
                      Expanded(
                        child: _MetricCard(
                          label: 'commissions.operations_count'.tr(),
                          value: state.operationsCount.toString(),
                          icon: Icons.swap_horiz_rounded,
                          color: AppColors.navyLight,
                          bg: AppColors.navyLightBg10,
                        ),
                      ),
                      const SizedBox(width: AppDimens.space12),
                      Expanded(
                        child: _MetricCard(
                          label: 'commissions.volume'.tr(),
                          value:
                              Formatters.amountWithCurrency(state.totalVolume),
                          icon: Icons.bar_chart_rounded,
                          color: AppColors.greenDark,
                          bg: AppColors.greenBg15,
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: AppDimens.space20),

                  // ── Sous-onglets : Transactions / Commissions ──────────
                  Container(
                    padding: const EdgeInsets.all(AppDimens.space4),
                    decoration: BoxDecoration(
                      color: AppColors.white,
                      borderRadius: BorderRadius.circular(AppDimens.radius12),
                      border: Border.all(
                        color: AppColors.dividerLight,
                        width: AppDimens.borderThin,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: _SectionTab(
                            label: 'transactions.tab_transactions'.tr(),
                            selected:
                                state.section == CommissionsSection.transactions,
                            onTap: () => context.read<CommissionsBloc>().add(
                                  const CommissionsSectionSelected(
                                    CommissionsSection.transactions,
                                  ),
                                ),
                          ),
                        ),
                        Expanded(
                          child: _SectionTab(
                            label: 'transactions.tab_commissions'.tr(),
                            selected:
                                state.section == CommissionsSection.commissions,
                            onTap: () => context.read<CommissionsBloc>().add(
                                  const CommissionsSectionSelected(
                                    CommissionsSection.commissions,
                                  ),
                                ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppDimens.space16),

                  if (state.isLoading &&
                      state.transactions.isEmpty &&
                      state.items.isEmpty)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: AppDimens.space32),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (state.section == CommissionsSection.transactions)
                    _buildTransactionsList(context, state)
                  else
                    _buildCommissionsList(state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTransactionsList(BuildContext context, CommissionsState state) {
    if (state.transactions.isEmpty) {
      return _EmptyCard(
        icon: Icons.receipt_long_outlined,
        iconColor: AppColors.navyLight,
        iconBg: AppColors.primaryLight,
        title: 'transactions.empty_title'.tr(),
        subtitle: 'transactions.empty_subtitle'.tr(),
      );
    }
    return Column(
      children: [
        for (final tx in state.transactions) ...[
          TransactionTile(
            transaction: tx,
            onTap: () => Navigator.of(context).push(
              AppRoutes.slide(TransactionDetailPage(transaction: tx)),
            ),
          ),
          const SizedBox(height: AppDimens.space10),
        ],
      ],
    );
  }

  Widget _buildCommissionsList(CommissionsState state) {
    if (state.items.isEmpty) {
      return _EmptyCard(
        icon: Icons.pie_chart_outline_rounded,
        iconColor: AppColors.commission,
        iconBg: AppColors.commissionBg,
        title: 'commissions.empty_title'.tr(),
        subtitle: 'commissions.empty_subtitle'.tr(),
      );
    }
    return Column(
      children: [
        for (final item in state.items) ...[
          _CommissionTile(item: item),
          const SizedBox(height: AppDimens.space10),
        ],
      ],
    );
  }
}

class _SectionTab extends StatelessWidget {
  const _SectionTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppConfig.switcherDuration,
        padding: const EdgeInsets.symmetric(vertical: AppDimens.space10),
        decoration: BoxDecoration(
          color: selected ? AppColors.navyLightBg10 : AppColors.transparent,
          borderRadius: BorderRadius.circular(AppDimens.radius10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(
            fontWeight: FontWeight.w700,
            color: selected ? AppColors.primary : AppColors.textMuted,
          ),
        ),
      ),
    );
  }
}

class _EmptyCard extends StatelessWidget {
  const _EmptyCard({
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppDimens.space24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radius16),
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
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, color: iconColor, size: AppDimens.icon28),
          ),
          const SizedBox(height: AppDimens.space12),
          Text(title, style: AppTextStyles.tileTitle),
          const SizedBox(height: AppDimens.space4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _CommissionTile extends StatelessWidget {
  const _CommissionTile({required this.item});

  final CommissionItemModel item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.space14),
      decoration: BoxDecoration(
        color: AppColors.white,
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
              color:
                  item.isSettled ? AppColors.greenBg15 : AppColors.commissionBg,
              borderRadius: BorderRadius.circular(AppDimens.radius12),
            ),
            child: Icon(
              item.isSettled
                  ? Icons.check_circle_outline_rounded
                  : Icons.schedule_rounded,
              color: item.isSettled ? AppColors.greenDark : AppColors.commission,
              size: AppDimens.icon22,
            ),
          ),
          const SizedBox(width: AppDimens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'commissions.base_amount'.tr(
                    namedArgs: {
                      'amount': Formatters.amountWithCurrency(item.baseAmount),
                    },
                  ),
                  style: AppTextStyles.tileTitle,
                ),
                const SizedBox(height: AppDimens.space4),
                Text(
                  item.createdAt != null
                      ? Formatters.displayDateTime(item.createdAt!)
                      : item.formattedRate,
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '+ ${Formatters.amountWithCurrency(item.commissionAmount)}',
                style: AppTextStyles.tileTitle.copyWith(
                  color: AppColors.greenDark,
                ),
              ),
              const SizedBox(height: AppDimens.space4),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space8,
                  vertical: AppDimens.space2,
                ),
                decoration: BoxDecoration(
                  color: item.isSettled
                      ? AppColors.greenBg15
                      : AppColors.commissionBg,
                  borderRadius: BorderRadius.circular(AppDimens.radius8),
                ),
                child: Text(
                  item.isSettled
                      ? 'commissions.status_settled'.tr()
                      : 'commissions.status_pending'.tr(),
                  style: AppTextStyles.caption.copyWith(
                    fontWeight: FontWeight.w600,
                    color: item.isSettled
                        ? AppColors.greenDark
                        : AppColors.commission,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.bg,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final Color bg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppDimens.space16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppDimens.radius16),
        border: Border.all(
          color: AppColors.dividerLight,
          width: AppDimens.borderThin,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: AppDimens.iconButton,
            height: AppDimens.iconButton,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(AppDimens.radius10),
            ),
            child: Icon(icon, color: color, size: AppDimens.icon20),
          ),
          const SizedBox(height: AppDimens.space12),
          Text(label, style: AppTextStyles.caption),
          const SizedBox(height: AppDimens.space4),
          Text(value, style: AppTextStyles.h3),
        ],
      ),
    );
  }
}
