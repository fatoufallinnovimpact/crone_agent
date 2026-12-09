import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../data/models/agent_account_model.dart';
import '../../data/models/cash_operation_type.dart';
import '../../domain/bloc/agent_home_bloc.dart';
import '../../domain/bloc/agent_nav_cubit.dart';
import '../../domain/bloc/commissions_bloc.dart';
import '../../domain/bloc/notifications_bloc.dart';
import '../widgets/transaction_tile.dart';
import 'cash_scan_qr_page.dart';
import 'notifications_page.dart';
import 'transaction_detail_page.dart';

class AgentHomePage extends StatelessWidget {
  const AgentHomePage({super.key});

  Future<void> _openOperation(BuildContext context, CashOperationType type) async {
    final completed = await Navigator.of(context).push<bool>(
      AppRoutes.slideUp(CashScanQrPage(type: type)),
    );
    if (completed == true && context.mounted) {
      context.read<AgentHomeBloc>().add(const AgentHomeLoaded(silent: true));
      context
          .read<CommissionsBloc>()
          .add(const CommissionsRefreshRequested(silent: true));
    }
  }

  void _showAccountDetail(BuildContext context, AgentAccountModel account) {
    final bloc = context.read<AgentHomeBloc>()
      ..add(AgentAccountDetailRequested(account.id));
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radius24),
        ),
      ),
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: const _AccountDetailSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.locale;
    return BlocBuilder<AgentHomeBloc, AgentHomeState>(
      builder: (context, state) {
        final agentProfile = state.agentProfile;
        final account = state.primaryAccount;
        final name = state.displayName.isNotEmpty
            ? state.displayName
            : 'home.default_agent_name'.tr();
        final initials = Formatters.initials(name);
        final balanceText = state.balanceVisible
            ? (state.availableBalance != null
                ? Formatters.amountWithCurrency(state.availableBalance!)
                : 'home.balance_placeholder'.tr())
            : 'home.balance_hidden'.tr();

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: () async {
            context.read<AgentHomeBloc>().add(const AgentHomeLoaded());
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Header + Carte solde flottante ───────────────────────
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    _HomeHeader(
                      name: name,
                      initials: initials.isEmpty ? 'AG' : initials,
                      agentCode: agentProfile?.agentCode,
                      unreadNotifs: context.select<NotificationsBloc, int>(
                        (bloc) => bloc.state.unreadCount,
                      ),
                      onProfileTap: () =>
                          context.read<AgentNavCubit>().select(AgentTab.profile),
                      onNotifTap: () {
                        final notifBloc = context.read<NotificationsBloc>();
                        Navigator.of(context).push(
                          AppRoutes.slide(
                            BlocProvider.value(
                              value: notifBloc,
                              child: const NotificationsPage(),
                            ),
                          ),
                        );
                      },
                    ),
                    Padding(
                      padding: EdgeInsets.only(
                        top: MediaQuery.of(context).padding.top +
                            AppDimens.headerBottomOverlap,
                        left: AppDimens.screenPadding,
                        right: AppDimens.screenPadding,
                      ),
                      child: _BalanceCard(
                        balanceText: balanceText,
                        accountNumber: account?.accountNumber,
                        visible: state.balanceVisible,
                        isLoading: state.status == AgentHomeStatus.loading &&
                            account == null,
                        onTap: account != null
                            ? () => _showAccountDetail(context, account)
                            : null,
                        onToggleVisibility: () => context
                            .read<AgentHomeBloc>()
                            .add(const AgentBalanceVisibilityToggled()),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: AppDimens.space24),

                // ── Actions principales : Cash-in & Cash-out ─────────────
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppDimens.screenPadding,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('home.operations_title'.tr(), style: AppTextStyles.sectionTitle),
                      const SizedBox(height: AppDimens.space12),
                      Row(
                        children: [
                          Expanded(
                            child: _ActionCard(
                              title: 'cash_in.title'.tr(),
                              subtitle: 'cash_in.short_desc'.tr(),
                              icon: Icons.south_west_rounded,
                              iconColor: AppColors.cashIn,
                              iconBg: AppColors.cashInBg,
                              onTap: () =>
                                  _openOperation(context, CashOperationType.cashIn),
                            ),
                          ),
                          const SizedBox(width: AppDimens.space12),
                          Expanded(
                            child: _ActionCard(
                              title: 'cash_out.title'.tr(),
                              subtitle: 'cash_out.short_desc'.tr(),
                              icon: Icons.north_east_rounded,
                              iconColor: AppColors.cashOut,
                              iconBg: AppColors.cashOutBg,
                              onTap: () =>
                                  _openOperation(context, CashOperationType.cashOut),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: AppDimens.space16),

                      // ── Activité récente + bouton Voir tout ────────────
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'home.recent_activity'.tr(),
                            style: AppTextStyles.sectionTitle,
                          ),
                          TextButton(
                            onPressed: () => context
                                .read<AgentNavCubit>()
                                .select(AgentTab.commissions),
                            child: Text(
                              'home.see_all'.tr(),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.navyLight,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: AppDimens.space8),
                      if (state.recentTransactions.isEmpty)
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(AppDimens.space24),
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
                              Container(
                                width: AppDimens.actionTile,
                                height: AppDimens.actionTile,
                                decoration: const BoxDecoration(
                                  color: AppColors.primaryLight,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.receipt_long_outlined,
                                  color: AppColors.navyLight,
                                  size: AppDimens.icon28,
                                ),
                              ),
                              const SizedBox(height: AppDimens.space12),
                              Text(
                                'home.no_recent_title'.tr(),
                                style: AppTextStyles.tileTitle,
                              ),
                              const SizedBox(height: AppDimens.space4),
                              Text(
                                'home.no_recent_subtitle'.tr(),
                                textAlign: TextAlign.center,
                                style: AppTextStyles.bodySmall,
                              ),
                            ],
                          ),
                        )
                      else
                        Column(
                          children: [
                            for (final tx in state.recentTransactions) ...[
                              TransactionTile(
                                transaction: tx,
                                onTap: () => Navigator.of(context).push(
                                  AppRoutes.slide(
                                    TransactionDetailPage(transaction: tx),
                                  ),
                                ),
                              ),
                              const SizedBox(height: AppDimens.space10),
                            ],
                          ],
                        ),
                      const SizedBox(height: AppDimens.space24),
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

class _HomeHeader extends StatelessWidget {
  const _HomeHeader({
    required this.name,
    required this.initials,
    required this.agentCode,
    required this.unreadNotifs,
    required this.onProfileTap,
    required this.onNotifTap,
  });

  final String name;
  final String initials;
  final String? agentCode;
  final int unreadNotifs;
  final VoidCallback onProfileTap;
  final VoidCallback onNotifTap;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.headerBg,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppDimens.radius24),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.screenPadding,
        top + AppDimens.space16,
        AppDimens.screenPadding,
        AppDimens.headerBottomOverlap,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onProfileTap,
            child: Container(
              width: AppDimens.avatar,
              height: AppDimens.avatar,
              decoration: BoxDecoration(
                color: AppColors.green,
                borderRadius: BorderRadius.circular(AppDimens.radius10),
              ),
              alignment: Alignment.center,
              child: Text(
                initials,
                style: AppTextStyles.h3.copyWith(color: AppColors.primary),
              ),
            ),
          ),
          const SizedBox(width: AppDimens.space12),
          Expanded(
            child: GestureDetector(
              onTap: onProfileTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: AppTextStyles.headerTitle),
                  const SizedBox(height: AppDimens.space2),
                  Text(
                    agentCode != null && agentCode!.isNotEmpty
                        ? '${'home.agent_code_prefix'.tr()} $agentCode'
                        : 'login.agent_badge'.tr(),
                    style: AppTextStyles.headerSubtitle,
                  ),
                ],
              ),
            ),
          ),
          Material(
            color: AppColors.headerIconBg,
            borderRadius: BorderRadius.circular(AppDimens.radius10),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: onNotifTap,
              child: SizedBox(
                width: AppDimens.iconButton,
                height: AppDimens.iconButton,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    const Center(
                      child: Icon(
                        Icons.notifications_none_rounded,
                        color: AppColors.white,
                        size: AppDimens.icon22,
                      ),
                    ),
                    if (unreadNotifs > 0)
                      Positioned(
                        top: AppDimens.space6,
                        right: AppDimens.space6,
                        child: Container(
                          width: AppDimens.notifDot,
                          height: AppDimens.notifDot,
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({
    required this.balanceText,
    required this.visible,
    required this.isLoading,
    required this.onToggleVisibility,
    this.accountNumber,
    this.onTap,
  });

  final String balanceText;
  final String? accountNumber;
  final bool visible;
  final bool isLoading;
  final VoidCallback onToggleVisibility;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppDimens.space20),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: AppColors.balanceGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppDimens.radius20),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowLight,
              blurRadius: AppDimens.shadowBlur,
              offset: Offset(0, AppDimens.shadowOffsetY),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'home.available_balance'.tr(),
                  style: AppTextStyles.cardLabelLight,
                ),
                const Spacer(),
                GestureDetector(
                  onTap: onToggleVisibility,
                  child: Container(
                    padding: const EdgeInsets.all(AppDimens.space6),
                    decoration: BoxDecoration(
                      color: AppColors.whiteBg10,
                      borderRadius: BorderRadius.circular(AppDimens.radius8),
                    ),
                    child: Icon(
                      visible
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      color: AppColors.white,
                      size: AppDimens.icon16,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppDimens.space10),
            if (isLoading)
              const SizedBox(
                width: AppDimens.loaderButton,
                height: AppDimens.loaderButton,
                child: CircularProgressIndicator(
                  strokeWidth: AppDimens.strokeLoader,
                  color: AppColors.white,
                ),
              )
            else
              Text(balanceText, style: AppTextStyles.displayAmount),
            if (accountNumber != null && accountNumber!.isNotEmpty) ...[
              const SizedBox(height: AppDimens.space8),
              Row(
                children: [
                  Text(accountNumber!, style: AppTextStyles.cardLabelLight),
                  const Spacer(),
                  Text(
                    'account.see_detail'.tr(),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.greenLight,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AccountDetailSheet extends StatelessWidget {
  const _AccountDetailSheet();

  @override
  Widget build(BuildContext context) {
    context.locale;
    return BlocBuilder<AgentHomeBloc, AgentHomeState>(
      builder: (context, state) {
        final account = state.primaryAccount;
        if (account == null) return const SizedBox.shrink();

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppDimens.pagePadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: AppDimens.sheetHandleWidth,
                    height: AppDimens.sheetHandleHeight,
                    decoration: BoxDecoration(
                      color: AppColors.keyboardBorder,
                      borderRadius: BorderRadius.circular(AppDimens.radius8),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimens.space20),
                Text('account.detail_title'.tr(), style: AppTextStyles.h2),
                const SizedBox(height: AppDimens.space16),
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
                      _AccountRow(
                        label: 'account.number'.tr(),
                        value: account.accountNumber,
                      ),
                      const Divider(
                        height: AppDimens.space20,
                        color: AppColors.dividerLight,
                      ),
                      _AccountRow(
                        label: 'home.available_balance'.tr(),
                        value: Formatters.amountWithCurrency(
                          account.availableBalance,
                        ),
                        bold: true,
                      ),
                      const Divider(
                        height: AppDimens.space20,
                        color: AppColors.dividerLight,
                      ),
                      _AccountRow(
                        label: 'account.total_balance'.tr(),
                        value: Formatters.amountWithCurrency(account.balance),
                      ),
                      const Divider(
                        height: AppDimens.space20,
                        color: AppColors.dividerLight,
                      ),
                      _AccountRow(
                        label: 'account.reserved_balance'.tr(),
                        value: Formatters.amountWithCurrency(
                          account.reservedBalance,
                        ),
                      ),
                      const Divider(
                        height: AppDimens.space20,
                        color: AppColors.dividerLight,
                      ),
                      _AccountRow(
                        label: 'account.status'.tr(),
                        value: account.status,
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

class _AccountRow extends StatelessWidget {
  const _AccountRow({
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
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.bodySmall),
        Text(value, style: bold ? AppTextStyles.h3 : AppTextStyles.tileTitle),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.iconColor,
    required this.iconBg,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color iconColor;
  final Color iconBg;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.white,
      borderRadius: BorderRadius.circular(AppDimens.radius16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppDimens.space16),
          decoration: BoxDecoration(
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
                width: AppDimens.avatar,
                height: AppDimens.avatar,
                decoration: BoxDecoration(
                  color: iconBg,
                  borderRadius: BorderRadius.circular(AppDimens.radius12),
                ),
                child: Icon(icon, color: iconColor, size: AppDimens.icon24),
              ),
              const SizedBox(height: AppDimens.space14),
              Text(title, style: AppTextStyles.h3),
              const SizedBox(height: AppDimens.space4),
              Text(subtitle, style: AppTextStyles.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
