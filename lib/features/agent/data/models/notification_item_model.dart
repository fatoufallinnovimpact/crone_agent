import 'package:equatable/equatable.dart';

/// Élément renvoyé par `GET /notifications` (paginé).
class NotificationItemModel extends Equatable {
  const NotificationItemModel({
    required this.id,
    required this.title,
    required this.message,
    this.type = '',
    this.isRead = false,
    this.createdAt,
  });

  final String id;
  final String title;
  final String message;
  final String type;
  final bool isRead;
  final DateTime? createdAt;

  NotificationItemModel copyWith({bool? isRead}) {
    return NotificationItemModel(
      id: id,
      title: title,
      message: message,
      type: type,
      isRead: isRead ?? this.isRead,
      createdAt: createdAt,
    );
  }

  factory NotificationItemModel.fromJson(Map<String, dynamic> json) {
    final rawDate = json['createdAt'] ?? json['date'] ?? json['timestamp'];
    final isReadRaw = json['isRead'] ??
        json['read'] ??
        json['is_read'] ??
        (json['status']?.toString().toUpperCase() == 'READ');
    final isRead = isReadRaw is bool
        ? isReadRaw
        : isReadRaw?.toString().toLowerCase() == 'true';

    return NotificationItemModel(
      id: (json['id'] ?? json['notificationId'] ?? json['uuid'] ?? '')
          .toString(),
      title: (json['title'] ?? '').toString(),
      message: (json['message'] ??
              json['body'] ??
              json['content'] ??
              json['subtitle'] ??
              json['description'] ??
              '')
          .toString(),
      type: (json['type'] ?? json['notificationType'] ?? '').toString(),
      isRead: isRead,
      createdAt:
          rawDate != null ? DateTime.tryParse(rawDate.toString()) : null,
    );
  }

  static List<NotificationItemModel> listFromEnvelope(dynamic body) {
    dynamic raw = body is Map<String, dynamic> ? body['data'] : body;
    if (raw is Map<String, dynamic>) {
      raw = raw['content'] ?? raw['items'] ?? raw['notifications'];
    }
    if (raw is List) {
      return raw
          .whereType<Map<String, dynamic>>()
          .map(NotificationItemModel.fromJson)
          .toList();
    }
    return const [];
  }

  @override
  List<Object?> get props => [id, title, message, type, isRead, createdAt];
}
