import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService extends ChangeNotifier {
  NotificationService._();
  static final instance = NotificationService._();
  final prefs = SharedPreferencesAsync();
  StreamSubscription<String>? refresh;
  Future<void> refreshWork = Future.value();
  String? token, uid;
  bool working = false;
  String? error;

  bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;
  bool get active => token != null;
  String preference(String uid) => 'pushOptIn_$uid';

  DocumentReference<Map<String, dynamic>> device(String uid, String token) =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('devices')
          .doc(token);

  Future<void> restore() async {
    if (!supported) return;
    final current = FirebaseAuth.instance.currentUser?.uid;
    if (current == null) return;
    if (await prefs.getBool(preference(current)) == true) {
      await enable(requestPermission: false);
    }
  }

  Future<void> enable({bool requestPermission = true}) async {
    if (!supported) throw UnsupportedError('Android only');
    if (working) throw StateError('Notification setup is in progress');
    working = true;
    error = null;
    notifyListeners();
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) throw StateError('Sign in first');
      final messaging = FirebaseMessaging.instance;
      final permission = requestPermission
          ? await messaging.requestPermission()
          : await messaging.getNotificationSettings();
      if (permission.authorizationStatus != AuthorizationStatus.authorized &&
          permission.authorizationStatus != AuthorizationStatus.provisional) {
        throw StateError('Permission denied');
      }
      await messaging.setAutoInitEnabled(true);
      final value = await messaging.getToken().timeout(
        const Duration(seconds: 20),
      );
      if (value == null || FirebaseAuth.instance.currentUser?.uid != user.uid) {
        throw StateError('No device token');
      }
      await refresh?.cancel();
      uid = user.uid;
      // Remember consent even if registration is temporarily unavailable.
      await prefs.setBool(preference(user.uid), true);
      await save(value, user.uid);
      refresh = messaging.onTokenRefresh.listen((value) {
        if (FirebaseAuth.instance.currentUser?.uid == uid && !working) {
          refreshWork = refreshWork
              .then((_) => save(value, user.uid))
              .catchError((Object _) {
                error = 'Device registration could not refresh; re-enable notifications.';
                notifyListeners();
              });
        }
      });
    } catch (_) {
      error = 'Notification setup failed. Check permission and connection.';
      rethrow;
    } finally {
      working = false;
      notifyListeners();
    }
  }

  Future<void> save(String value, String owner) async {
    if (FirebaseAuth.instance.currentUser?.uid != owner || uid != owner) return;
    final previous = token;
    final db = FirebaseFirestore.instance;
    final batch = db.batch();
    if (previous != null && previous != value) {
      batch.delete(device(owner, previous));
    }
    batch.set(device(owner, value), {
      'token': value,
      'updatedAt': FieldValue.serverTimestamp(),
    });
    await batch.commit().timeout(const Duration(seconds: 20));
    if (uid == owner) {
      token = value;
      notifyListeners();
    }
  }

  // Online cleanup before sign-out avoids leaving a shared device subscribed.
  Future<void> disable() async {
    if (!supported) return;
    if (working) throw StateError('Please wait for notification setup');
    working = true;
    error = null;
    notifyListeners();
    try {
      final current = uid ?? FirebaseAuth.instance.currentUser?.uid;
      if (current == null) return;
      final optedIn = await prefs.getBool(preference(current)) ?? false;
      if (!optedIn && token == null) return;
      await refresh?.cancel();
      refresh = null;
      await refreshWork;
      final messaging = FirebaseMessaging.instance;
      final value =
          token ??
          await messaging.getToken().timeout(const Duration(seconds: 20));
      if (value != null) {
        await device(
          current,
          value,
        ).delete().timeout(const Duration(seconds: 20));
      }
      await messaging.setAutoInitEnabled(false);
      await messaging.deleteToken().timeout(const Duration(seconds: 20));
      await prefs.setBool(preference(current), false);
      token = null;
      uid = null;
    } catch (_) {
      error =
          'Could not remove this device. Connect to the internet and retry.';
      rethrow;
    } finally {
      working = false;
      notifyListeners();
    }
  }
}
