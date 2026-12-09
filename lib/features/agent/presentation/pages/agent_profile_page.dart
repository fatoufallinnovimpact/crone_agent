import 'dart:io';
import 'dart:typed_data';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../kyc/presentation/pages/kyc_document_type_page.dart';
import '../../../onboarding/presentation/pages/landing_page.dart';
import '../../domain/bloc/agent_home_bloc.dart';
import '../../domain/bloc/agent_profile_bloc.dart';
import '../widgets/language_picker_modal.dart';
import 'personal_info_page.dart';
import 'security_page.dart';

/// Page Profil structurée par cartes cliquables (style Crone Marchand / Particulier).
class AgentProfilePage extends StatelessWidget {
  const AgentProfilePage({super.key});

  Future<void> _showAvatarSheet(
    BuildContext context, {
    required bool hasAvatar,
  }) async {
    final bloc = context.read<AgentProfileBloc>();
    final picker = ImagePicker();

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radius24),
        ),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppDimens.screenPadding),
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
              Text('profile.avatar_title'.tr(), style: AppTextStyles.h3),
              const SizedBox(height: AppDimens.space12),
              ListTile(
                leading: const Icon(
                  Icons.photo_camera_outlined,
                  color: AppColors.primary,
                ),
                title: Text('profile.avatar_camera'.tr(),
                    style: AppTextStyles.tileTitle),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final picked = await picker.pickImage(
                    source: ImageSource.camera,
                    maxWidth: 1024,
                    imageQuality: 85,
                  );
                  if (picked != null) {
                    bloc.add(AgentAvatarUploadRequested(File(picked.path)));
                  }
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_outlined,
                  color: AppColors.primary,
                ),
                title: Text('profile.avatar_gallery'.tr(),
                    style: AppTextStyles.tileTitle),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final picked = await picker.pickImage(
                    source: ImageSource.gallery,
                    maxWidth: 1024,
                    imageQuality: 85,
                  );
                  if (picked != null) {
                    bloc.add(AgentAvatarUploadRequested(File(picked.path)));
                  }
                },
              ),
              if (hasAvatar)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline_rounded,
                    color: AppColors.danger,
                  ),
                  title: Text(
                    'profile.avatar_delete'.tr(),
                    style: AppTextStyles.tileTitle
                        .copyWith(color: AppColors.danger),
                  ),
                  onTap: () {
                    Navigator.of(ctx).pop();
                    bloc.add(const AgentAvatarDeleteRequested());
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showLanguageSheet(BuildContext context) async {
    final bloc = context.read<AgentProfileBloc>();
    await LanguagePickerModal.show(
      context,
      onSelected: (code) async {
        if (!context.mounted) return;
        if (code != context.locale.languageCode) {
          await context.setLocale(Locale(code));
          bloc.add(AgentLanguageUpdated(code));
        }
      },
    );
  }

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
    final langLabel = context.locale.languageCode == 'en'
        ? 'profile.language_en'.tr()
        : 'profile.language_fr'.tr();

    return BlocListener<AgentProfileBloc, AgentProfileState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == AgentProfileStatus.loggedOut) {
          Navigator.of(context).pushAndRemoveUntil(
            AppRoutes.fade(const LandingPage()),
            (_) => false,
          );
        } else if (state.status == AgentProfileStatus.success &&
            state.successMessageKey != null) {
          AppSnackbar.show(
            context,
            state.successMessageKey!.tr(),
            type: SnackType.success,
          );
        } else if (state.status == AgentProfileStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: BlocBuilder<AgentHomeBloc, AgentHomeState>(
          builder: (context, homeState) {
            final agent = homeState.agentProfile;
            final name = homeState.displayName.isNotEmpty
                ? homeState.displayName
                : 'home.default_agent_name'.tr();
            final initials = Formatters.initials(name);
            final phone = homeState.displayPhone;
            final isVerified = homeState.isVerified;

            return BlocBuilder<AgentProfileBloc, AgentProfileState>(
              builder: (context, profileState) {
                return RefreshIndicator(
                  color: AppColors.primary,
                  onRefresh: () async {
                    context
                        .read<AgentHomeBloc>()
                        .add(const AgentHomeLoaded(silent: true));
                  },
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // ── Header Profil bleu marine + Avatar + Badges
                        _ProfileHeader(
                          name: name,
                          initials: initials.isEmpty ? 'AG' : initials,
                          phone: phone,
                          agentCode: agent?.agentCode ?? '',
                          isVerified: isVerified,
                          avatarBytes: profileState.avatarBytes,
                          isAvatarBusy: profileState.isAvatarBusy,
                          onAvatarTap: () => _showAvatarSheet(
                            context,
                            hasAvatar: profileState.avatarBytes != null,
                          ),
                        ),

                        // ── Menu par cartes (style Crone Marchand / Particulier)
                        Padding(
                          padding: const EdgeInsets.all(AppDimens.screenPadding),
                          child: Column(
                            children: [
                              _ProfileMenuCard(
                                icon: Icons.person_outline_rounded,
                                title: 'profile.personal_info_section'.tr(),
                                subtitle: 'profile.personal_info_subtitle'.tr(),
                                onTap: () {
                                  final homeBloc =
                                      context.read<AgentHomeBloc>();
                                  final profileBloc =
                                      context.read<AgentProfileBloc>();
                                  Navigator.of(context).push(
                                    AppRoutes.slide(
                                      MultiBlocProvider(
                                        providers: [
                                          BlocProvider.value(value: homeBloc),
                                          BlocProvider.value(
                                              value: profileBloc),
                                        ],
                                        child: const PersonalInfoPage(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: AppDimens.space12),

                              Builder(
                                builder: (context) {
                                  final kycUpper = homeState.user?.kycStatus
                                          ?.toUpperCase() ??
                                      '';
                                  final isPending = kycUpper == 'PENDING' ||
                                      kycUpper == 'IN_REVIEW' ||
                                      kycUpper == 'SUBMITTED';
                                  final subtitle = isVerified
                                      ? 'kyc.card_subtitle_verified'.tr()
                                      : (isPending
                                          ? 'kyc.card_subtitle_pending'.tr()
                                          : 'kyc.card_subtitle_unverified'
                                              .tr());
                                  return _ProfileMenuCard(
                                    icon: isVerified
                                        ? Icons.verified_user_rounded
                                        : Icons.verified_user_outlined,
                                    title: 'kyc.card_title'.tr(),
                                    subtitle: subtitle,
                                    onTap: () async {
                                      if (isVerified) return;
                                      final homeBloc =
                                          context.read<AgentHomeBloc>();
                                      await Navigator.of(context).push(
                                        AppRoutes.slide(
                                          KycDocumentTypePage(
                                            user: homeState.user,
                                          ),
                                        ),
                                      );
                                      if (context.mounted) {
                                        homeBloc.add(
                                          const AgentHomeLoaded(silent: true),
                                        );
                                      }
                                    },
                                  );
                                },
                              ),
                              const SizedBox(height: AppDimens.space12),

                              _ProfileMenuCard(
                                icon: Icons.shield_outlined,
                                title: 'profile.security_section'.tr(),
                                subtitle: 'profile.security_subtitle'.tr(),
                                onTap: () {
                                  final homeBloc =
                                      context.read<AgentHomeBloc>();
                                  final profileBloc =
                                      context.read<AgentProfileBloc>();
                                  Navigator.of(context).push(
                                    AppRoutes.slide(
                                      MultiBlocProvider(
                                        providers: [
                                          BlocProvider.value(value: homeBloc),
                                          BlocProvider.value(
                                              value: profileBloc),
                                        ],
                                        child: const SecurityPage(),
                                      ),
                                    ),
                                  );
                                },
                              ),
                              const SizedBox(height: AppDimens.space12),

                              _ProfileMenuCard(
                                icon: Icons.language_rounded,
                                title: 'profile.language_title'.tr(),
                                subtitle: langLabel,
                                onTap: () => _showLanguageSheet(context),
                              ),
                              const SizedBox(height: AppDimens.space20),

                              // Déconnexion
                              Material(
                                color: AppColors.white,
                                borderRadius:
                                    BorderRadius.circular(AppDimens.radius16),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () => _confirmLogout(context),
                                  child: Container(
                                    padding:
                                        const EdgeInsets.all(AppDimens.space16),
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
                                        const SizedBox(
                                            width: AppDimens.space12),
                                        Expanded(
                                          child: Text(
                                            'profile.logout'.tr(),
                                            style: AppTextStyles.tileTitle
                                                .copyWith(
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
            );
          },
        ),
      ),
    );
  }
}

class _ProfileMenuCard extends StatelessWidget {
  const _ProfileMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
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
          child: Row(
            children: [
              Container(
                width: AppDimens.iconButton,
                height: AppDimens.iconButton,
                decoration: BoxDecoration(
                  color: AppColors.navyLightBg10,
                  borderRadius: BorderRadius.circular(AppDimens.radius10),
                ),
                child: Icon(
                  icon,
                  color: AppColors.navyLight,
                  size: AppDimens.icon20,
                ),
              ),
              const SizedBox(width: AppDimens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: AppTextStyles.tileTitle),
                    const SizedBox(height: AppDimens.space2),
                    Text(subtitle, style: AppTextStyles.caption),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.grey),
            ],
          ),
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
    required this.onAvatarTap,
    this.avatarBytes,
    this.isAvatarBusy = false,
  });

  final String name;
  final String initials;
  final String phone;
  final String agentCode;
  final bool isVerified;
  final Uint8List? avatarBytes;
  final bool isAvatarBusy;
  final VoidCallback onAvatarTap;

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
          GestureDetector(
            onTap: isAvatarBusy ? null : onAvatarTap,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  width: AppDimens.emptyIcon,
                  height: AppDimens.emptyIcon,
                  decoration: const BoxDecoration(
                    color: AppColors.profileAvatarBg,
                    shape: BoxShape.circle,
                  ),
                  clipBehavior: Clip.antiAlias,
                  alignment: Alignment.center,
                  child: isAvatarBusy
                      ? const SizedBox(
                          width: AppDimens.loaderButton,
                          height: AppDimens.loaderButton,
                          child: CircularProgressIndicator(
                            strokeWidth: AppDimens.strokeLoader,
                            color: AppColors.profileAvatarText,
                          ),
                        )
                      : avatarBytes != null
                          ? Image.memory(
                              avatarBytes!,
                              width: AppDimens.emptyIcon,
                              height: AppDimens.emptyIcon,
                              fit: BoxFit.cover,
                            )
                          : Text(
                              initials,
                              style: AppTextStyles.h2.copyWith(
                                color: AppColors.profileAvatarText,
                              ),
                            ),
                ),
                Positioned(
                  bottom: 0,
                  right: 0,
                  child: Container(
                    padding: const EdgeInsets.all(AppDimens.space4),
                    decoration: const BoxDecoration(
                      color: AppColors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.camera_alt_outlined,
                      size: AppDimens.icon16,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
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
