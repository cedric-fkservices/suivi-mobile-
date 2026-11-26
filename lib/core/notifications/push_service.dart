import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../network/api_client.dart';

class PushService {
  PushService(this._client);

  static const channelId = 'aquagestion_alertes';
  static const _channelName = 'Alertes Gestion';

  final ApiClient _client;
  final _local = FlutterLocalNotificationsPlugin();
  final _taps = StreamController<Map<String, String>>.broadcast();

  bool _initialised = false;
  bool _available = false;
  String? _token;
  StreamSubscription<String>? _refreshSub;

  Stream<Map<String, String>> get taps => _taps.stream;

  Future<void> init() async {
    if (_initialised) return;
    _initialised = true;

    try {
      if (Firebase.apps.isEmpty) await Firebase.initializeApp();
      _available = true;

      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        ),
        onDidReceiveNotificationResponse: (reponse) {
          final payload = reponse.payload;
          if (payload == null || payload.isEmpty) return;
          _emitTap(Map<String, dynamic>.from(jsonDecode(payload) as Map));
        },
      );

      await _local
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(
            const AndroidNotificationChannel(
              channelId,
              _channelName,
              description: 'Tâches à faire, retards, preuves et stocks',
              importance: Importance.high,
            ),
          );

      FirebaseMessaging.onMessage.listen(_showForeground);
      FirebaseMessaging.onMessageOpenedApp.listen(
        (message) => _emitTap(message.data),
      );

      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null) {
        Future<void>.delayed(
          const Duration(milliseconds: 500),
          () => _emitTap(initial.data),
        );
      }
    } catch (e) {
      debugPrint('Push indisponible : $e');
    }
  }

  Future<void> register() async {
    if (!_available) return;

    try {
      final autorisation = await FirebaseMessaging.instance.requestPermission();
      if (autorisation.authorizationStatus == AuthorizationStatus.denied) {
        return;
      }

      // ignore: deprecated_member_use
      final token = await FirebaseMessaging.instance.getToken();
      if (token == null) return;
      await _envoyerToken(token);

      // ignore: deprecated_member_use
      _refreshSub ??= FirebaseMessaging.instance.onTokenRefresh.listen((
        nouveau,
      ) async {
        final ancien = _token;
        await _envoyerToken(nouveau);
        if (ancien != null && ancien != nouveau) await _oublier(ancien);
      });
    } catch (e) {
      debugPrint('Enregistrement push impossible : $e');
    }
  }

  Future<void> unregister() async {
    final token = _token;
    if (token == null) return;
    await _oublier(token);
    _token = null;
  }

  Future<void> _envoyerToken(String token) async {
    await _client.post(
      '/device-tokens',
      body: {
        'token': token,
        'plateforme': Platform.isIOS ? 'ios' : 'android',
      },
    );
    _token = token;
  }

  Future<void> _oublier(String token) async {
    try {
      await _client.delete('/device-tokens', body: {'token': token});
    } catch (_) {}
  }

  Future<void> _showForeground(RemoteMessage message) async {
    final notification = message.notification;
    if (notification == null) return;

    await _local.show(
      id: notification.hashCode,
      title: notification.title,
      body: notification.body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          channelId,
          _channelName,
          importance: Importance.high,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _emitTap(Map<String, dynamic> data) => _taps.add(
    data.map((cle, valeur) => MapEntry(cle, valeur.toString())),
  );

  void dispose() {
    _refreshSub?.cancel();
    _taps.close();
  }
}
