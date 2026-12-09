import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../../auth/data/models/user_session_model.dart';
import '../../../auth/data/repositories/auth_repository.dart';
import '../../domain/bloc/security_bloc.dart';
import '../widgets/device_detail_modal.dart';

/// Page Appareils connectés (`GET /auth/users/me/sessions` & `POST .../revoke`),
/// design et formatage identiques à Crone Marchand.
class ConnectedDevicesPage extends StatelessWidget {
  const ConnectedDevicesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (ctx) =>
          SecurityBloc(authRepository: ctx.read<AuthRepository>())
            ..add(const SecuritySessionsLoaded()),
      child: const _ConnectedDevicesView(),
    );
  }
}

class _ConnectedDevicesView extends StatelessWidget {
  const _ConnectedDevicesView();

  static const double _backBtnSize = 40;
  static const double _deviceAvatarSize = 48;

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;

    return BlocConsumer<SecurityBloc, SecurityState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == SecurityStatus.sessionRevoked) {
          AppSnackbar.show(
            context,
            'security.session_revoked'.tr(),
            type: SnackType.success,
          );
        } else if (state.status == SecurityStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      builder: (context, state) {
        final currentSession =
            state.sessions.where((s) => s.isCurrent).firstOrNull;
        final otherSessions =
            state.sessions.where((s) => !s.isCurrent).toList();

        return Scaffold(
          backgroundColor: AppColors.white,
          body: RefreshIndicator(
            color: AppColors.green,
            onRefresh: () async {
              context.read<SecurityBloc>().add(const SecuritySessionsLoaded());
              await Future<void>.delayed(const Duration(milliseconds: 400));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context, topPadding),
                  if (state.isLoadingSessions && state.sessions.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(AppDimens.space40),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.green,
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: EdgeInsets.fromLTRB(
                        AppDimens.space16,
                        AppDimens.space12,
                        AppDimens.space16,
                        bottomPadding + AppDimens.space24,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (currentSession != null) ...[
                            Text(
                              'security.current_device_section'.tr(),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.greyMedium,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: AppDimens.space8),
                            _buildDeviceCard(
                              context,
                              currentSession,
                              isCurrent: true,
                            ),
                            const SizedBox(height: AppDimens.space20),
                          ],
                          if (otherSessions.isNotEmpty) ...[
                            Text(
                              'security.other_devices_section'.tr(),
                              style: AppTextStyles.bodySmall.copyWith(
                                color: AppColors.greyMedium,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: AppDimens.space8),
                            ...otherSessions.map(
                              (s) => Padding(
                                padding: const EdgeInsets.only(
                                  bottom: AppDimens.space10,
                                ),
                                child: _buildDeviceCard(
                                  context,
                                  s,
                                  isCurrent: false,
                                ),
                              ),
                            ),
                          ],
                          if (currentSession == null && otherSessions.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: AppDimens.space24,
                              ),
                              child: Center(
                                child: Text(
                                  'security.no_devices'.tr(),
                                  style: AppTextStyles.bodySmall,
                                ),
                              ),
                            ),
                          const SizedBox(height: AppDimens.space6),
                          _buildWarningCard(),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context, double topPadding) {
    return Padding(
      padding: EdgeInsets.only(
        top: topPadding + AppDimens.space16,
        left: AppDimens.space20,
        right: AppDimens.space20,
        bottom: AppDimens.space12,
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: () => Navigator.of(context).pop(),
            child: Container(
              width: _backBtnSize,
              height: _backBtnSize,
              decoration: BoxDecoration(
                color: AppColors.greyLight,
                borderRadius: BorderRadius.circular(AppDimens.radius10),
              ),
              child: const Icon(
                Icons.arrow_back,
                color: AppColors.textPrimary,
                size: AppDimens.icon20,
              ),
            ),
          ),
          const SizedBox(width: AppDimens.space14),
          Expanded(
            child: Text(
              'security.devices_title'.tr(),
              style: AppTextStyles.h3.copyWith(
                color: AppColors.primary,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceCard(
    BuildContext context,
    UserSessionModel session, {
    required bool isCurrent,
  }) {
    final dayAndDate = session.formattedDayAndDate(
      locale: context.locale.languageCode,
    );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => DeviceDetailModal.show(context, session: session),
      child: Container(
        padding: const EdgeInsets.all(AppDimens.space16),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppDimens.radius12),
          border: Border.all(
            color: AppColors.greyLight,
            width: AppDimens.borderThin,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: _deviceAvatarSize,
              height: _deviceAvatarSize,
              decoration: BoxDecoration(
                color: isCurrent
                    ? AppColors.deviceCurrentBg
                    : AppColors.deviceOtherBg,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  session.isWeb
                      ? Icons.laptop_mac_rounded
                      : Icons.smartphone_rounded,
                  size: AppDimens.icon24,
                  color: isCurrent ? AppColors.navyLight : AppColors.textHint,
                ),
              ),
            ),
            const SizedBox(width: AppDimens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.tileTitle.copyWith(
                      color: AppColors.successStep,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: AppDimens.space4),
                  Row(
                    children: [
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 13,
                        color: AppColors.textHint,
                      ),
                      const SizedBox(width: AppDimens.space6),
                      Expanded(
                        child: Text(
                          dayAndDate,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.greyMedium,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppDimens.space8),
            if (isCurrent)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimens.space12,
                  vertical: AppDimens.space6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.green,
                  borderRadius: BorderRadius.circular(AppDimens.radius20),
                ),
                child: Text(
                  'security.this_phone'.tr(),
                  style: AppTextStyles.caption.copyWith(
                    color: AppColors.navyDark,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              )
            else
              const Icon(
                Icons.chevron_right,
                color: AppColors.grey,
                size: AppDimens.icon20,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildWarningCard() {
    return Container(
      padding: const EdgeInsets.all(AppDimens.space14),
      decoration: BoxDecoration(
        color: AppColors.sandglassBg,
        borderRadius: BorderRadius.circular(AppDimens.radius12),
        border: Border.all(
          color: AppColors.sandglassBg,
          width: AppDimens.borderThin,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: AppDimens.icon20,
            color: AppColors.warning,
          ),
          const SizedBox(width: AppDimens.space12),
          Expanded(
            child: Text(
              'security.device_warning'.tr(),
              style: AppTextStyles.bodySmall.copyWith(
                color: AppColors.warning,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
