import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/notification_service.dart';
import '../../widgets/shared_widgets.dart';
import '../profile/profile_screen.dart';
import '../settings/settings_screen.dart';
import 'dashboard_screen.dart';

class HomeShell extends StatefulWidget {
  final UserModel user;
  const HomeShell({super.key, required this.user});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  StreamSubscription<RemoteMessage>? sub;
  @override
  void initState() {
    super.initState();
    if (NotificationService.instance.supported) {
      unawaited(
        NotificationService.instance.restore().catchError((Object _) {}),
      );
      sub = FirebaseMessaging.onMessage.listen((message) {
        if (mounted && NotificationService.instance.active) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                message.notification?.title ?? 'Maintenance reminder',
              ),
            ),
          );
        }
      });
    }
  }

  @override
  void dispose() {
    unawaited(sub?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: index == 0
            ? const Brand()
            : Text(index == 1 ? 'Profile' : 'Settings'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: IndexedStack(
              index: index,
              children: [
                DashboardScreen(user: widget.user),
                ProfileScreen(user: widget.user),
                const SettingsScreen(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (v) => setState(() => index = v),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.dashboard_outlined),
            label: 'Home',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            label: 'Profile',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
