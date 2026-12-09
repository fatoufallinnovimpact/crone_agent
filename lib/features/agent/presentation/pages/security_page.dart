import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_primary_button.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../../auth/presentation/widgets/biometric_ui.dart';
import '../../domain/bloc/agent_home_bloc.dart';
import '../../domain/bloc/agent_profile_bloc.dart';
import '../../domain/bloc/security_bloc.dart';
import '../widgets/change_pin_modal.dart';
import 'change_phone_page.dart';
import 'connected_devices_page.dart';

/// Page Sécurité regroupant Biométrie, Changer PIN, Désactiver PIN,
/// Changer de numéro et Appareils connectés.
class SecurityPage extends StatelessWidget {
  const SecurityPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) => SecurityBloc(authRepository: ctx.read<AuthRepository>()),
      child: const _SecurityView(),
    );
  }
}

class _SecurityView extends StatelessWidget {
  const _SecurityView();

  Future<void> _showChangePinSheet(BuildContext context) async {
    await ChangePinModal.show(context);
  }

  Future<void> _showDisablePinSheet(BuildContext context) async {
    final bloc = context.read<SecurityBloc>();
    final pinCtrl = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radius24),
        ),
      ),
      builder: (ctx) {
        final bottomInset = MediaQuery.of(ctx).viewInsets.bottom;
        final navBarPadding = MediaQuery.of(ctx).viewPadding.bottom;
        return Padding(
          padding: EdgeInsets.fromLTRB(
            AppDimens.pagePadding,
            AppDimens.space16,
            AppDimens.pagePadding,
            bottomInset + navBarPadding + AppDimens.space32,
          ),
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
              const SizedBox(height: AppDimens.space20),
              Text('security.disable_pin_title'.tr(), style: AppTextStyles.h3),
              const SizedBox(height: AppDimens.space8),
              Text(
                'security.disable_pin_desc'.tr(),
                textAlign: TextAlign.center,
                style: AppTextStyles.bodySmall,
              ),
              const SizedBox(height: AppDimens.space16),
              _PinInput(
                controller: pinCtrl,
                label: 'security.current_pin_label'.tr(),
              ),
              const SizedBox(height: AppDimens.space20),
              AppPrimaryButton(
                label: 'common.confirm'.tr(),
                variant: AppButtonVariant.primary,
                onPressed: () {
                  final pin = pinCtrl.text.trim();
                  if (pin.length != AppConfig.pinLength) return;
                  Navigator.of(ctx).pop();
                  bloc.add(SecurityPinDisableRequested(pin));
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SecurityBloc, SecurityState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == SecurityStatus.pinChanged) {
          AppSnackbar.show(
            context,
            'security.pin_changed_success'.tr(),
            type: SnackType.success,
          );
        } else if (state.status == SecurityStatus.pinDisabled) {
          AppSnackbar.show(
            context,
            'security.pin_disabled_success'.tr(),
            type: SnackType.success,
          );
        } else if (state.status == SecurityStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(title: Text('profile.security_section'.tr())),
        body: ListView(
          padding: const EdgeInsets.all(AppDimens.screenPadding),
          children: [
            // Biométrie
            BlocBuilder<AgentProfileBloc, AgentProfileState>(
              builder: (context, state) {
                return Container(
                  decoration: BoxDecoration(
                    color: AppColors.white,
                    borderRadius: BorderRadius.circular(AppDimens.radius16),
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
                        borderRadius: BorderRadius.circular(AppDimens.radius10),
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
                                'name': state.biometricType.nameKey.tr(),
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
                              .add(AgentBiometricToggled(enabled: val))
                          : null,
                    ),
                  ),
                );
              },
            ),
            const SizedBox(height: AppDimens.space12),

            _SecurityMenuCard(
              icon: Icons.lock_outline_rounded,
              title: 'security.change_pin_title'.tr(),
              subtitle: 'security.change_pin_subtitle'.tr(),
              onTap: () => _showChangePinSheet(context),
            ),
            const SizedBox(height: AppDimens.space10),

            _SecurityMenuCard(
              icon: Icons.no_encryption_outlined,
              title: 'security.disable_pin_title'.tr(),
              subtitle: 'security.disable_pin_subtitle'.tr(),
              onTap: () => _showDisablePinSheet(context),
            ),
            const SizedBox(height: AppDimens.space10),

            _SecurityMenuCard(
              icon: Icons.phone_android_rounded,
              title: 'security.change_phone_title'.tr(),
              subtitle: 'security.change_phone_subtitle'.tr(),
              onTap: () async {
                final changed = await Navigator.of(context).push<bool>(
                  AppRoutes.slide(const ChangePhonePage()),
                );
                if (changed == true && context.mounted) {
                  context
                      .read<AgentHomeBloc>()
                      .add(const AgentHomeLoaded(silent: true));
                }
              },
            ),
            const SizedBox(height: AppDimens.space10),

            _SecurityMenuCard(
              icon: Icons.devices_outlined,
              title: 'security.devices_title'.tr(),
              subtitle: 'security.devices_subtitle'.tr(),
              onTap: () => Navigator.of(context).push(
                AppRoutes.slide(const ConnectedDevicesPage()),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SecurityMenuCard extends StatelessWidget {
  const _SecurityMenuCard({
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

class _PinInput extends StatelessWidget {
  const _PinInput({required this.controller, required this.label});

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      obscureText: true,
      keyboardType: TextInputType.number,
      inputFormatters: [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(AppConfig.pinLength),
      ],
      style: AppTextStyles.body,
      decoration: InputDecoration(
        labelText: label,
        filled: true,
        fillColor: AppColors.cardLight,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          borderSide: const BorderSide(color: AppColors.pinBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          borderSide: const BorderSide(color: AppColors.dividerLight),
        ),
      ),
    );
  }
}
