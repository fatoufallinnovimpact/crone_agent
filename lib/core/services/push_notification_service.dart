import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../firebase_options.dart';
import '../config/app_config.dart';

/// Handler FCM en arrière-plan (doit être une fonction top-level).
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    debugPrint('[FCM BG] Notification reçue: ${message.messageId}');
  } catch (e) {
    debugPrint('[FCM BG] Init non disponible: $e');
  }
}

/// Service de notifications push (FCM + notifications locales).
/// Utilise exactement la même convention de topic que Crone Marchand :
/// `crone_user_{uuid}`.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  final StreamController<RemoteMessage> _foregroundController =
      StreamController<RemoteMessage>.broadcast();

  Stream<RemoteMessage> get onForegroundMessage => _foregroundController.stream;

  static const AndroidNotificationChannel _androidChannel =
      AndroidNotificationChannel(
    AppConfig.notificationChannelId,
    AppConfig.notificationChannelName,
    description: AppConfig.notificationChannelDescription,
    importance: Importance.high,
  );

  /// Formate le topic selon la convention Crone : `crone_user_{uuid}`.
  static String formatUserTopic(String userId) {
    final sanitized =
        userId.trim().replaceAll(RegExp(r'[^a-zA-Z0-9-_.~%]'), '_');
    return '${AppConfig.fcmUserTopicPrefix}$sanitized';
  }

  /// Initialise Firebase, le canal Android et l'écoute FCM (non bloquant).
  Future<void> init() async {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      await _initLocalNotifications();
      await _initFcmListeners();
    } catch (e) {
      debugPrint(
        '[PushNotificationService] Firebase non configuré pour cet appareil ($e)',
      );
    }
  }

  Future<void> _initLocalNotifications() async {
    final androidPlugin = _localNotifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(_androidChannel);
    }
    await _localNotifications.initialize(
      const InitializationSettings(
        android: AndroidInitializationSettings(AppConfig.notificationAndroidIcon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        ),
      ),
    );
  }

  Future<void> _initFcmListeners() async {
    await FirebaseMessaging.instance
        .setForegroundNotificationPresentationOptions(
      alert: true,
      badge: true,
      sound: true,
    );
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );

    final fcmToken = await FirebaseMessaging.instance.getToken();
    debugPrint('[PushNotificationService] FCM Token: $fcmToken');

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      _foregroundController.add(message);
      final notification = message.notification;
      final android = message.notification?.android;
      if (notification != null && android != null) {
        _localNotifications.show(
          notification.hashCode,
          notification.title,
          notification.body,
          NotificationDetails(
            android: AndroidNotificationDetails(
              _androidChannel.id,
              _androidChannel.name,
              channelDescription: _androidChannel.description,
              importance: Importance.high,
              priority: Priority.high,
              icon: AppConfig.notificationAndroidIcon,
            ),
          ),
        );
      }
    });
  }

  /// Abonne l'appareil au topic utilisateur `crone_user_{uuid}`.
  Future<void> subscribeToUserTopic(String? userId) async {
    if (userId == null || userId.trim().isEmpty || Firebase.apps.isEmpty) {
      return;
    }
    try {
      final topic = formatUserTopic(userId);
      await FirebaseMessaging.instance.subscribeToTopic(topic);
      debugPrint('[PushNotificationService] Abonné au topic FCM: $topic');
    } catch (e) {
      debugPrint('[PushNotificationService] Erreur abonnement topic: $e');
    }
  }

  /// Désabonne l'appareil du topic utilisateur `crone_user_{uuid}`.
  Future<void> unsubscribeFromUserTopic(String? userId) async {
    if (userId == null || userId.trim().isEmpty || Firebase.apps.isEmpty) {
      return;
    }
    try {
      final topic = formatUserTopic(userId);
      await FirebaseMessaging.instance.unsubscribeFromTopic(topic);
      debugPrint('[PushNotificationService] Désabonné du topic FCM: $topic');
    } catch (e) {
      debugPrint('[PushNotificationService] Erreur désabonnement topic: $e');
    }
  }
}
