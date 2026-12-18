import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import '../services/notification_service.dart';

class AuthProvider extends ChangeNotifier {
  final service = AuthService();
  late final StreamSubscription<User?> subscription;
  User? user;
  bool ready = false, busy = false;
  String? error;

  AuthProvider() {
    subscription = service.auth.authStateChanges().listen(
      (value) {
        user = value;
        ready = true;
        notifyListeners();
      },
      onError: (Object _) {
        error = 'Authentication state unavailable. Please try again.';
        ready = true;
        notifyListeners();
      },
    );
  }

  void clearError() {
    error = null;
    notifyListeners();
  }

  Future<bool> perform(Future<void> Function() action) async {
    if (busy) return false;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await action();
      return true;
    } on FirebaseAuthException catch (exception) {
      error = switch (exception.code) {
        'invalid-credential' ||
        'wrong-password' => 'Email or password is incorrect.',
        'user-not-found' => 'Email or password is incorrect.',
        'email-already-in-use' => 'Email is already registered.',
        'weak-password' => 'Choose a stronger password.',
        'invalid-email' => 'Enter a valid email address.',
        'too-many-requests' => 'Too many requests. Try again later.',
        'network-request-failed' => 'Check your internet connection.',
        _ => 'Could not complete authentication. Try again.',
      };
      return false;
    } catch (_) {
      error = 'Operation failed. Check your connection and try again.';
      return false;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) =>
      perform(() => service.signIn(email, password));
  Future<bool> register(
    String name,
    String email,
    String password,
    String role,
  ) => perform(() => service.register(name, email, password, role));
  Future<bool> reset(String email) => perform(() async {
    try {
      await service.reset(email);
    } on FirebaseAuthException catch (exception) {
      // Do not disclose whether a reset address is registered.
      if (exception.code != 'user-not-found') rethrow;
    }
  });
  Future<bool> logout() => perform(() async {
    await NotificationService.instance.disable();
    await service.auth.signOut();
  });

  @override
  void dispose() {
    unawaited(subscription.cancel());
    super.dispose();
  }
}
