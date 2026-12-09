import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_dimens.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/formatters.dart';
import '../../../../core/widgets/app_snackbar.dart';
import '../../data/models/notification_item_model.dart';
import '../../domain/bloc/notifications_bloc.dart';

/// Page Notifications connectée à `GET /notifications` et `PATCH /notifications/{id}/read`.
class NotificationsPage extends StatefulWidget {
  const NotificationsPage({super.key});

  @override
  State<NotificationsPage> createState() => _NotificationsPageState();
}

class _NotificationsPageState extends State<NotificationsPage> {
  final _scrollCtrl = ScrollController();

  @override
  void initState() {
    super.initState();
    context.read<NotificationsBloc>().add(const NotificationsLoaded(silent: true));
    _scrollCtrl.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollCtrl.hasClients) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 160) {
      context
          .read<NotificationsBloc>()
          .add(const NotificationsLoadMoreRequested());
    }
  }

  void _onTapNotification(NotificationItemModel item) {
    if (!item.isRead) {
      context
          .read<NotificationsBloc>()
          .add(NotificationReadRequested(item.id));
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppDimens.radius24),
        ),
      ),
      builder: (_) => SafeArea(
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
              const SizedBox(height: AppDimens.space16),
              Text(item.title, style: AppTextStyles.h3),
              if (item.createdAt != null) ...[
                const SizedBox(height: AppDimens.space4),
                Text(
                  Formatters.displayDateTime(item.createdAt!),
                  style: AppTextStyles.caption,
                ),
              ],
              const SizedBox(height: AppDimens.space12),
              Text(item.message, style: AppTextStyles.body),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<NotificationsBloc, NotificationsState>(
      listenWhen: (prev, curr) => prev.status != curr.status,
      listener: (context, state) {
        if (state.status == NotificationsStatus.failure &&
            state.error != null) {
          AppSnackbar.error(context, state.error!);
        }
      },
      builder: (context, state) {
        return Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(title: Text('notifications.title'.tr())),
          body: RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              context
                  .read<NotificationsBloc>()
                  .add(const NotificationsLoaded());
            },
            child: state.isLoading && state.items.isEmpty
                ? const Center(
                    child: CircularProgressIndicator(color: AppColors.primary),
                  )
                : state.items.isEmpty
                    ? ListView(
                        padding: const EdgeInsets.all(AppDimens.pagePadding),
                        children: [
                          const SizedBox(height: AppDimens.space48),
                          Container(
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
                                    Icons.notifications_none_rounded,
                                    color: AppColors.navyLight,
                                    size: AppDimens.icon28,
                                  ),
                                ),
                                const SizedBox(height: AppDimens.space12),
                                Text(
                                  'notifications.empty_title'.tr(),
                                  style: AppTextStyles.tileTitle,
                                ),
                                const SizedBox(height: AppDimens.space4),
                                Text(
                                  'notifications.empty_subtitle'.tr(),
                                  textAlign: TextAlign.center,
                                  style: AppTextStyles.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.all(AppDimens.screenPadding),
                        itemCount:
                            state.items.length + (state.isLoadingMore ? 1 : 0),
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppDimens.space10),
                        itemBuilder: (context, index) {
                          if (index >= state.items.length) {
                            return const Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: AppDimens.space12,
                              ),
                              child: Center(
                                child: CircularProgressIndicator(
                                  color: AppColors.primary,
                                ),
                              ),
                            );
                          }
                          final item = state.items[index];
                          return _NotificationCard(
                            item: item,
                            onTap: () => _onTapNotification(item),
                          );
                        },
                      ),
          ),
        );
      },
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.item, required this.onTap});

  final NotificationItemModel item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = !item.isRead;
    return Material(
      color: unread ? AppColors.primaryLight : AppColors.white,
      borderRadius: BorderRadius.circular(AppDimens.radius16),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(AppDimens.space14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppDimens.radius16),
            border: Border.all(
              color: unread ? AppColors.navyLightBg10 : AppColors.dividerLight,
              width: AppDimens.borderThin,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: AppDimens.iconButton,
                height: AppDimens.iconButton,
                decoration: BoxDecoration(
                  color: unread ? AppColors.greenBg15 : AppColors.cardLight,
                  borderRadius: BorderRadius.circular(AppDimens.radius10),
                ),
                child: Icon(
                  unread
                      ? Icons.notifications_active_outlined
                      : Icons.notifications_none_rounded,
                  color: unread ? AppColors.greenDark : AppColors.textHint,
                  size: AppDimens.icon20,
                ),
              ),
              const SizedBox(width: AppDimens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTextStyles.tileTitle.copyWith(
                              fontWeight:
                                  unread ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (unread) ...[
                          const SizedBox(width: AppDimens.space8),
                          Container(
                            width: AppDimens.notifDot,
                            height: AppDimens.notifDot,
                            decoration: const BoxDecoration(
                              color: AppColors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppDimens.space4),
                    Text(
                      item.message,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.bodySmall,
                    ),
                    if (item.createdAt != null) ...[
                      const SizedBox(height: AppDimens.space6),
                      Text(
                        Formatters.displayDateTime(item.createdAt!),
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
