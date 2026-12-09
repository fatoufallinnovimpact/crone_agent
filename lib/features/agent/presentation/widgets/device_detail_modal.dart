import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../auth/data/models/user_session_model.dart';
import '../../domain/bloc/security_bloc.dart';

/// Modal de détail d'un appareil connecté (design identique à Crone Marchand).
class DeviceDetailModal extends StatelessWidget {
  const DeviceDetailModal({super.key, required this.session});

  final UserSessionModel session;

  static const double _avatarSize = 80;
  static const double _avatarIconSize = 38;

  static Future<void> show(
    BuildContext context, {
    required UserSessionModel session,
  }) {
    final bloc = context.read<SecurityBloc>();
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.transparent,
      builder: (_) => BlocProvider.value(
        value: bloc,
        child: DeviceDetailModal(session: session),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPadding = MediaQuery.of(context).viewPadding.bottom;
    final dayAndDate = session.formattedDayAndDate(
      locale: context.locale.languageCode,
    );

    return Container(
      decoration: const BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radius24),
        ),
      ),
      padding: EdgeInsets.fromLTRB(
        AppDimens.pagePadding,
        AppDimens.pagePadding,
        AppDimens.pagePadding,
        bottomPadding + AppDimens.pagePadding,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.topRight,
            child: GestureDetector(
              onTap: () => Navigator.of(context).pop(),
              child: const Icon(
                Icons.close,
                color: AppColors.textDark,
                size: AppDimens.icon24,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space16),
          Container(
            width: _avatarSize,
            height: _avatarSize,
            decoration: BoxDecoration(
              color: session.isCurrent
                  ? AppColors.deviceCurrentBg
                  : AppColors.deviceOtherBg,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                session.isWeb
                    ? Icons.laptop_mac_rounded
                    : Icons.smartphone_rounded,
                size: _avatarIconSize,
                color: session.isCurrent
                    ? AppColors.navyLight
                    : AppColors.textHint,
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space16),
          Text(
            session.displayName,
            textAlign: TextAlign.center,
            style: AppTextStyles.h3.copyWith(
              color: AppColors.textDark,
              fontSize: 20,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: AppDimens.space4),
          Text(
            'security.device_name_label'.tr(),
            style: AppTextStyles.bodySmall.copyWith(color: AppColors.grey),
          ),
          const SizedBox(height: AppDimens.space20),
          Container(
            padding: const EdgeInsets.all(AppDimens.space16),
            decoration: BoxDecoration(
              color: AppColors.cardLight,
              borderRadius: BorderRadius.circular(AppDimens.radius12),
              border: Border.all(
                color: AppColors.recapDivider,
                width: AppDimens.borderThin,
              ),
            ),
            child: Column(
              children: [
                _InfoRow(
                  icon: Icons.access_time_rounded,
                  label: 'security.last_activity'.tr(),
                  value: dayAndDate,
                ),
                const SizedBox(height: AppDimens.space14),
                _InfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'security.ip_label'.tr(),
                  value: (session.ipAddress != null &&
                          session.ipAddress!.isNotEmpty)
                      ? session.ipAddress!
                      : '—',
                ),
                const SizedBox(height: AppDimens.space14),
                _InfoRow(
                  icon: session.isWeb
                      ? Icons.laptop_mac_rounded
                      : Icons.smartphone_rounded,
                  label: 'security.system_label'.tr(),
                  value: session.systemInfo,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppDimens.space20),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: session.isCurrent
                  ? null
                  : () {
                      Navigator.of(context).pop();
                      context
                          .read<SecurityBloc>()
                          .add(SecuritySessionRevokeRequested(session.id));
                    },
              style: OutlinedButton.styleFrom(
                backgroundColor: AppColors.white,
                side: BorderSide(
                  color: session.isCurrent
                      ? AppColors.recapDivider
                      : AppColors.dangerBorderLight,
                  width: AppDimens.borderThin,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppDimens.radiusFull),
                ),
                padding: const EdgeInsets.symmetric(
                  vertical: AppDimens.space14,
                ),
              ),
              child: Text(
                session.isCurrent
                    ? 'security.this_device'.tr()
                    : 'security.disconnect_device'.tr(),
                style: AppTextStyles.body.copyWith(
                  color: session.isCurrent ? AppColors.grey : AppColors.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppDimens.space16),
          Text(
            'security.unrecognized_warning'.tr(),
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.grey,
              fontWeight: FontWeight.w500,
              height: 1.5,
            ),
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
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: AppDimens.space2),
          child: Icon(icon, size: AppDimens.icon20, color: AppColors.grey),
        ),
        const SizedBox(width: AppDimens.space12),
        Text(
          label,
          style: AppTextStyles.bodySmall.copyWith(color: AppColors.greyMedium),
        ),
        const SizedBox(width: AppDimens.space12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: AppTextStyles.bodySmall.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
