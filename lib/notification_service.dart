import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
    FlutterLocalNotificationsPlugin();

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;

  Future<void> init(Function(Map<String, dynamic>)? onMessageTap) async {
    // local notifications initialization
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const ios = DarwinInitializationSettings();
    const initSettings = InitializationSettings(android: android, iOS: ios);
    await flutterLocalNotificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) async {
        final payload = response.payload;
        if (payload != null && onMessageTap != null) {
          try {
            final map = jsonDecode(payload) as Map<String, dynamic>;
            onMessageTap(map);
          } catch (_) {}
        }
      },
    );

    // request permissions (iOS)
    await _messaging.requestPermission(alert: true, badge: true, sound: true);

    // token handling
    _messaging.getToken().then(_saveTokenToFirestore);
    FirebaseMessaging.instance.onTokenRefresh.listen(_saveTokenToFirestore);

    // foreground message showing as local notification
    FirebaseMessaging.onMessage.listen((RemoteMessage message) async {
      _log('onMessage: ${message.messageId}');
      final prefs = await SharedPreferences.getInstance();
      final enabled = prefs.getBool('notifications_enabled') ?? true;
      if (!enabled) return;

      final notification = message.notification;
      final title = notification?.title ?? 'Notification';
      final body = notification?.body ?? '';
      final payload = message.data.isNotEmpty ? jsonEncode(message.data) : null;

      const androidDetails = AndroidNotificationDetails(
        'fcm_default_channel',
        'FCM Notifications',
        channelDescription: 'Firebase Cloud Messages',
        importance: Importance.max,
        priority: Priority.high,
      );
      const iosDetails = DarwinNotificationDetails();
      final details = NotificationDetails(
        android: androidDetails,
        iOS: iosDetails,
      );

      await flutterLocalNotificationsPlugin.show(
        message.hashCode,
        title,
        body,
        details,
        payload: payload,
      );
    });

    // background/terminated tapped messages
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _log('onMessageOpenedApp: ${message.messageId}');
      if (onMessageTap != null) onMessageTap(message.data);
    });
  }

  Future<void> _saveTokenToFirestore(String? token) async {
    if (token == null) return;
    _log('FCM token: $token');
    final uid = 'device_${token.hashCode}';
    final col = FirebaseFirestore.instance.collection('device_tokens');
    await col.doc(uid).set({
      'token': token,
      'updated_at': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  void _log(String s) {
    // simple console log; you can extend to remote logging
    debugPrint('[NotificationService] $s');
  }
}
