import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../auth/presentation/widgets/biometric_ui.dart';
import '../../../onboarding/presentation/pages/landing_page.dart';
import '../../domain/bloc/agent_home_bloc.dart';
import '../../domain/bloc/agent_profile_bloc.dart';

class AgentProfilePage extends StatelessWidget {
  const AgentProfilePage({super.key});

  Future<void> _confirmLogout(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius16),
        ),
        title: Text('profile.logout_title'.tr(), style: AppTextStyles.h3),
        content:
            Text('profile.logout_message'.tr(), style: AppTextStyles.bodySmall),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('common.cancel'.tr()),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.danger,
              foregroundColor: AppColors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimens.radius10),
              ),
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('profile.logout'.tr()),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      context.read<AgentProfileBloc>().add(const AgentLogoutRequested());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<AgentProfileBloc, AgentProfileState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AgentProfileStatus.loggedOut) {
          Navigator.of(context).pushAndRemoveUntil(
            AppRoutes.fade(const LandingPage()),
            (_) => false,
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<AgentHomeBloc, AgentHomeState>(
          builder: (context, homeState) {
            final user = homeState.user;
            final agent = homeState.agentProfile;
            final name = homeState.displayName.isNotEmpty
                ? homeState.displayName
                : 'home.default_agent_name'.tr();
            final initials = Formatters.initials(name);
            final phone = homeState.displayPhone;
            final isVerified = homeState.isVerified;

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
                    // ── Header Profil bleu marine + Badges (style Crone Marchand)
                    _ProfileHeader(
                      name: name,
                      initials: initials.isEmpty ? 'AG' : initials,
                      phone: phone,
                      agentCode: agent?.agentCode ?? '',
                      isVerified: isVerified,
                    ),

                    Padding(
                      padding: const EdgeInsets.all(AppDimens.screenPadding),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // ── Informations agent (GET /agents/me)
                          if (agent != null) ...[
                            Text(
                              'profile.agent_info_section'.tr(),
                              style: AppTextStyles.sectionTitle,
                            ),
                            const SizedBox(height: AppDimens.space12),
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
                                  _InfoRow(
                                    icon: Icons.badge_outlined,
                                    label: 'profile.field_agent_code'.tr(),
                                    value: agent.agentCode.isNotEmpty
                                        ? agent.agentCode
                                        : 'profile.not_provided'.tr(),
                                  ),
                                  const Divider(
                                    height: AppDimens.space20,
                                    color: AppColors.divider,
                                  ),
                                  _InfoRow(
                                    icon: Icons.storefront_outlined,
                                    label: 'profile.field_commercial_name'.tr(),
                                    value: agent.commercialName.isNotEmpty
                                        ? agent.commercialName
                                        : 'profile.not_provided'.tr(),
                                  ),
                                  const Divider(
                                    height: AppDimens.space20,
                                    color: AppColors.divider,
                                  ),
                                  _InfoRow(
                                    icon: Icons.percent_rounded,
                                    label: 'profile.field_commission_rate'.tr(),
                                    value: agent.formattedCommissionRate,
                                  ),
                                  const Divider(
                                    height: AppDimens.space20,
                                    color: AppColors.divider,
                                  ),
                                  _InfoRow(
                                    icon: Icons.location_on_outlined,
                                    label: 'profile.field_location'.tr(),
                                    value: agent.locationLabel.isNotEmpty
                                        ? agent.locationLabel
                                        : 'profile.not_provided'.tr(),
                                  ),
                                  const Divider(
                                    height: AppDimens.space20,
                                    color: AppColors.divider,
                                  ),
                                  _InfoRow(
                                    icon: Icons.check_circle_outline_rounded,
                                    label: 'profile.field_agent_status'.tr(),
                                    value: agent.isActive
                                        ? 'profile.status_active'.tr()
                                        : 'profile.status_inactive'.tr(),
                                    valueColor: agent.isActive
                                        ? AppColors.greenDark
                                        : AppColors.danger,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppDimens.space24),
                          ],

                          // ── Informations personnelles (GET /auth/users/me)
                          Text(
                            'profile.personal_info_section'.tr(),
                            style: AppTextStyles.sectionTitle,
                          ),
                          const SizedBox(height: AppDimens.space12),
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
                                _InfoRow(
                                  icon: Icons.person_outline_rounded,
                                  label: 'profile.field_full_name'.tr(),
                                  value: name,
                                ),
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                                _InfoRow(
                                  icon: Icons.phone_outlined,
                                  label: 'profile.field_phone'.tr(),
                                  value: phone.isNotEmpty
                                      ? phone
                                      : 'profile.not_provided'.tr(),
                                ),
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                                _InfoRow(
                                  icon: Icons.email_outlined,
                                  label: 'profile.field_email'.tr(),
                                  value: (user?.email != null &&
                                          user!.email!.isNotEmpty)
                                      ? user.email!
                                      : 'profile.not_provided'.tr(),
                                ),
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                                _InfoRow(
                                  icon: Icons.cake_outlined,
                                  label: 'profile.field_dob'.tr(),
                                  value: (user?.dateOfBirth != null &&
                                          user!.dateOfBirth!.isNotEmpty)
                                      ? user.dateOfBirth!
                                      : 'profile.not_provided'.tr(),
                                ),
                                const Divider(
                                  height: AppDimens.space20,
                                  color: AppColors.divider,
                                ),
                                _InfoRow(
                                  icon: Icons.verified_user_outlined,
                                  label: 'profile.field_kyc_status'.tr(),
                                  value: isVerified
                                      ? 'profile.verified'.tr()
                                      : 'profile.unverified'.tr(),
                                  valueColor: isVerified
                                      ? AppColors.greenDark
                                      : AppColors.textMuted,
                                ),
                                if (user?.kycLevel != null &&
                                    user!.kycLevel!.isNotEmpty) ...[
                                  const Divider(
                                    height: AppDimens.space20,
                                    color: AppColors.divider,
                                  ),
                                  _InfoRow(
                                    icon: Icons.workspace_premium_outlined,
                                    label: 'profile.field_kyc_level'.tr(),
                                    value: user.kycLevel!,
                                  ),
                                ],
                                if (user?.country != null &&
                                    user!.country!.isNotEmpty) ...[
                                  const Divider(
                                    height: AppDimens.space20,
                                    color: AppColors.divider,
                                  ),
                                  _InfoRow(
                                    icon: Icons.public_outlined,
                                    label: 'profile.field_country'.tr(),
                                    value: user.country!,
                                  ),
                                ],
                              ],
                            ),
                          ),

                          const SizedBox(height: AppDimens.space24),

                          // ── Sécurité ───────────────────────────────────
                          Text(
                            'profile.security_section'.tr(),
                            style: AppTextStyles.sectionTitle,
                          ),
                          const SizedBox(height: AppDimens.space12),
                          BlocBuilder<AgentProfileBloc, AgentProfileState>(
                            builder: (context, state) {
                              return Container(
                                decoration: BoxDecoration(
                                  color: AppColors.white,
                                  borderRadius: BorderRadius.circular(
                                    AppDimens.radius16,
                                  ),
                                  border: Border.all(
                                    color: AppColors.dividerLight,
                                    width: AppDimens.borderThin,
                                  ),
                                ),
                                child: ListTile(
                                  leading: Container(
                                    width: AppDimens.iconButton,
                                    height: AppDimens.iconButton,
                                    decoration: BoxDecoration(
                                      color: AppColors.navyLightBg10,
                                      borderRadius: BorderRadius.circular(
                                        AppDimens.radius10,
                                      ),
                                    ),
                                    child: Icon(
                                      state.biometricType.icon,
                                      color: AppColors.navyLight,
                                      size: AppDimens.icon22,
                                    ),
                                  ),
                                  title: Text(
                                    'profile.biometric_title'.tr(),
                                    style: AppTextStyles.tileTitle,
                                  ),
                                  subtitle: Text(
                                    state.biometricAvailable
                                        ? 'profile.biometric_subtitle'.tr(
                                            namedArgs: {
                                              'name': state
                                                  .biometricType.nameKey
                                                  .tr(),
                                            },
                                          )
                                        : 'auth.biometric_unavailable'.tr(),
                                    style: AppTextStyles.caption,
                                  ),
                                  trailing: Switch.adaptive(
                                    value: state.biometricEnabled,
                                    activeTrackColor: AppColors.accent,
                                    onChanged: state.biometricAvailable
                                        ? (val) => context
                                            .read<AgentProfileBloc>()
                                            .add(
                                              AgentBiometricToggled(
                                                enabled: val,
                                              ),
                                            )
                                        : null,
                                  ),
                                ),
                              );
                            },
                          ),

                          const SizedBox(height: AppDimens.space24),

                          // ── Déconnexion ────────────────────────────────
                          Material(
                            color: AppColors.white,
                            borderRadius:
                                BorderRadius.circular(AppDimens.radius16),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _confirmLogout(context),
                              child: Container(
                                padding: const EdgeInsets.all(AppDimens.space16),
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(
                                    AppDimens.radius16,
                                  ),
                                  border: Border.all(
                                    color: AppColors.dangerBg8,
                                    width: AppDimens.borderThin,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: AppDimens.iconButton,
                                      height: AppDimens.iconButton,
                                      decoration: BoxDecoration(
                                        color: AppColors.dangerBg8,
                                        borderRadius: BorderRadius.circular(
                                          AppDimens.radius10,
                                        ),
                                      ),
                                      child: const Icon(
                                        Icons.logout_rounded,
                                        color: AppColors.danger,
                                        size: AppDimens.icon20,
                                      ),
                                    ),
                                    const SizedBox(width: AppDimens.space12),
                                    Expanded(
                                      child: Text(
                                        'profile.logout'.tr(),
                                        style: AppTextStyles.tileTitle.copyWith(
                                          color: AppColors.danger,
                                        ),
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right_rounded,
                                      color: AppColors.danger,
                                    ),
                                  ],
                                ),
                              ),
                            ),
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
        ),
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({
    required this.name,
    required this.initials,
    required this.phone,
    required this.agentCode,
    required this.isVerified,
  });

  final String name;
  final String initials;
  final String phone;
  final String agentCode;
  final bool isVerified;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.profileHeaderBg,
        borderRadius: BorderRadius.vertical(
          bottom: Radius.circular(AppDimens.radius24),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.screenPadding,
        top + AppDimens.space24,
        AppDimens.screenPadding,
        AppDimens.space24,
      ),
      child: Column(
        children: [
          Container(
            width: AppDimens.emptyIcon,
            height: AppDimens.emptyIcon,
            decoration: const BoxDecoration(
              color: AppColors.profileAvatarBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: AppTextStyles.h2.copyWith(
                color: AppColors.profileAvatarText,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: AppTextStyles.h2.copyWith(color: AppColors.white),
          ),
          if (phone.isNotEmpty) ...[
            const SizedBox(height: AppDimens.space4),
            Text(phone, style: AppTextStyles.hint),
          ],
          if (agentCode.isNotEmpty) ...[
            const SizedBox(height: AppDimens.space8),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimens.space10,
                vertical: AppDimens.space4,
              ),
              decoration: BoxDecoration(
                color: AppColors.whiteBg10,
                borderRadius: BorderRadius.circular(AppDimens.radius12),
              ),
              child: Text(
                'profile.agent_code_pill'.tr(namedArgs: {'code': agentCode}),
                style: AppTextStyles.caption.copyWith(
                  color: AppColors.white,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: AppDimens.space14),
          // Badges Rôle Agent + Statut Vérifié / Non vérifié (identique Crone Marchand)
          Wrap(
            alignment: WrapAlignment.center,
            spacing: AppDimens.space8,
            runSpacing: AppDimens.space8,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space14,
                  vertical: AppDimens.space6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.profileBadgeBg,
                  borderRadius: BorderRadius.circular(AppDimens.radius20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.person_outline_rounded,
                      size: AppDimens.icon16,
                      color: AppColors.profileBadgeText,
                    ),
                    const SizedBox(width: AppDimens.space6),
                    Text(
                      'profile.role_agent'.tr(),
                      style: AppTextStyles.bodySmall.copyWith(
                        color: AppColors.profileBadgeText,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space14,
                  vertical: AppDimens.space6,
                ),
                decoration: BoxDecoration(
                  color: isVerified
                      ? AppColors.profileVerifiedBg
                      : AppColors.profileUnverifiedBg,
                  borderRadius: BorderRadius.circular(AppDimens.radius20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_outlined,
                      size: AppDimens.icon16,
                      color: isVerified
                          ? AppColors.profileVerifiedText
                          : AppColors.profileUnverifiedText,
                    ),
                    const SizedBox(width: AppDimens.space6),
                    Text(
                      isVerified
                          ? 'profile.verified'.tr()
                          : 'profile.unverified'.tr(),
                      style: AppTextStyles.bodySmall.copyWith(
                        fontWeight: FontWeight.w600,
                        color: isVerified
                            ? AppColors.profileVerifiedText
                            : AppColors.profileUnverifiedText,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: AppDimens.icon20, color: AppColors.textHint),
        const SizedBox(width: AppDimens.space12),
        Expanded(
          child: Text(label, style: AppTextStyles.bodySmall),
        ),
        Text(
          value,
          style: AppTextStyles.tileTitle.copyWith(
            color: valueColor ?? AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}
