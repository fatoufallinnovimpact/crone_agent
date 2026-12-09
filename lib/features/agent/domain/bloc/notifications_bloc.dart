import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/network/api_exception.dart';
import '../../data/models/notification_item_model.dart';
import '../../data/repositories/agent_repository.dart';

// ── Events ───────────────────────────────────────────────────────────────────
sealed class NotificationsEvent extends Equatable {
  const NotificationsEvent();
  @override
  List<Object?> get props => [];
}

class NotificationsLoaded extends NotificationsEvent {
  const NotificationsLoaded({this.silent = false});
  final bool silent;
  @override
  List<Object?> get props => [silent];
}

class NotificationsLoadMoreRequested extends NotificationsEvent {
  const NotificationsLoadMoreRequested();
}

class NotificationReadRequested extends NotificationsEvent {
  const NotificationReadRequested(this.notificationId);
  final String notificationId;
  @override
  List<Object?> get props => [notificationId];
}

// ── State ────────────────────────────────────────────────────────────────────
enum NotificationsStatus { initial, loading, loaded, failure }

class NotificationsState extends Equatable {
  const NotificationsState({
    this.status = NotificationsStatus.initial,
    this.items = const [],
    this.page = 0,
    this.hasMore = true,
    this.isLoadingMore = false,
    this.error,
  });

  final NotificationsStatus status;
  final List<NotificationItemModel> items;
  final int page;
  final bool hasMore;
  final bool isLoadingMore;
  final ApiException? error;

  bool get isLoading => status == NotificationsStatus.loading;
  int get unreadCount => items.where((n) => !n.isRead).length;

  NotificationsState copyWith({
    NotificationsStatus? status,
    List<NotificationItemModel>? items,
    int? page,
    bool? hasMore,
    bool? isLoadingMore,
    ApiException? error,
  }) {
    return NotificationsState(
      status: status ?? this.status,
      items: items ?? this.items,
      page: page ?? this.page,
      hasMore: hasMore ?? this.hasMore,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      error: error,
    );
  }

  @override
  List<Object?> get props => [status, items, page, hasMore, isLoadingMore, error];
}

// ── BLoC ─────────────────────────────────────────────────────────────────────
/// Connecté à `GET /notifications` (paginé) et `PATCH /notifications/{id}/read`.
class NotificationsBloc extends Bloc<NotificationsEvent, NotificationsState> {
  NotificationsBloc({required AgentRepository agentRepository})
      : _repo = agentRepository,
        super(const NotificationsState()) {
    on<NotificationsLoaded>(_onLoaded);
    on<NotificationsLoadMoreRequested>(_onLoadMore);
    on<NotificationReadRequested>(_onMarkRead);
  }

  final AgentRepository _repo;

  Future<void> _onLoaded(
    NotificationsLoaded event,
    Emitter<NotificationsState> emit,
  ) async {
    if (!event.silent) {
      emit(state.copyWith(status: NotificationsStatus.loading));
    }
    try {
      final list = await _repo.getNotifications(
        page: 0,
        size: AppConfig.transactionsPageSize,
      );
      emit(state.copyWith(
        status: NotificationsStatus.loaded,
        items: list,
        page: 0,
        hasMore: list.length >= AppConfig.transactionsPageSize,
      ));
    } on ApiException catch (e) {
      if (!event.silent) {
        emit(state.copyWith(status: NotificationsStatus.failure, error: e));
      }
    } catch (_) {
      if (!event.silent) {
        emit(state.copyWith(
          status: NotificationsStatus.failure,
          error: const ApiException.key('errors.unknown'),
        ));
      }
    }
  }

  Future<void> _onLoadMore(
    NotificationsLoadMoreRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    if (state.isLoadingMore || !state.hasMore) return;
    emit(state.copyWith(isLoadingMore: true));
    try {
      final nextPage = state.page + 1;
      final more = await _repo.getNotifications(
        page: nextPage,
        size: AppConfig.transactionsPageSize,
      );
      emit(state.copyWith(
        items: [...state.items, ...more],
        page: nextPage,
        hasMore: more.length >= AppConfig.transactionsPageSize,
        isLoadingMore: false,
      ));
    } catch (_) {
      emit(state.copyWith(isLoadingMore: false));
    }
  }

  Future<void> _onMarkRead(
    NotificationReadRequested event,
    Emitter<NotificationsState> emit,
  ) async {
    final target = state.items.where((n) => n.id == event.notificationId).firstOrNull;
    if (target == null || target.isRead) return;

    // Mise à jour optimiste immédiate dans l'UI
    final updated = state.items
        .map((n) => n.id == event.notificationId ? n.copyWith(isRead: true) : n)
        .toList();
    emit(state.copyWith(items: updated));

    try {
      await _repo.markNotificationRead(event.notificationId);
    } catch (_) {
      // On laisse l'état local cohérent ; le prochain refresh synchronisera.
    }
  }
}
