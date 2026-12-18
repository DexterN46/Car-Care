import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'core/app_theme.dart';
import 'models/user_model.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/auth/auth_screen.dart';
import 'screens/auth/splash_screen.dart';
import 'screens/dashboard/home_shell.dart';
import 'widgets/shared_widgets.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const Bootstrap());
}

// Show branding immediately while asynchronous services initialize.
class Bootstrap extends StatefulWidget {
  const Bootstrap({super.key});
  @override
  State<Bootstrap> createState() => _BootstrapState();
}

class _BootstrapState extends State<Bootstrap> {
  late Future<ThemeProvider> initialization;

  @override
  void initState() {
    super.initState();
    initialization = initialize();
  }

  Future<ThemeProvider> initialize() async {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      FirebaseFirestore.instance.settings = const Settings(
        persistenceEnabled: true,
      );
    }
    final theme = ThemeProvider();
    await theme.load();
    return theme;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ThemeProvider>(
      future: initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            theme: AppTheme.build(Brightness.light),
            home: Scaffold(
              body: ErrorPanel(
                message:
                    'Startup failed. Check Firebase configuration and retry.',
                retry: () => setState(() => initialization = initialize()),
              ),
            ),
          );
        }
        if (!snapshot.hasData) {
          return MaterialApp(
            theme: AppTheme.build(Brightness.light),
            home: const SplashScreen(),
          );
        }
        return MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => AuthProvider()),
            ChangeNotifierProvider(create: (_) => snapshot.data!),
          ],
          child: const CarCareApp(),
        );
      },
    );
  }
}

class CarCareApp extends StatelessWidget {
  const CarCareApp({super.key});
  @override
  Widget build(BuildContext context) {
    final uid = context.select<AuthProvider, String?>((auth) => auth.user?.uid);
    // Recreate the Navigator on identity changes, closing protected module routes.
    return MaterialApp(
      key: ValueKey(uid),
      title: 'CarCare',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.build(Brightness.light),
      darkTheme: AppTheme.build(Brightness.dark),
      themeMode: context.watch<ThemeProvider>().mode,
      home: const AuthGate(),
    );
  }
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.ready) {
      return const SplashScreen();
    }
    final user = auth.user;
    if (user == null) return const AuthScreen();
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: auth.service
          .profile(user.uid)
          .snapshots(includeMetadataChanges: true),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorPanel(
                  message:
                      'Profile unavailable. Check Firebase rules and network.',
                  retry: () =>
                      auth.perform(() => auth.service.ensureProfile(user)),
                ),
                TextButton(
                  onPressed: auth.busy ? null : auth.logout,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          );
        }
        if (!snapshot.hasData) return const SplashScreen();
        if (!snapshot.data!.exists && auth.busy) return const SplashScreen();
        if (!snapshot.data!.exists) {
          return Scaffold(
            body: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ErrorPanel(
                  message:
                      auth.error ??
                      'Your profile needs to be created. Connect and retry.',
                  retry: () =>
                      auth.perform(() => auth.service.ensureProfile(user)),
                ),
                TextButton(
                  onPressed: auth.logout,
                  child: const Text('Sign out'),
                ),
              ],
            ),
          );
        }
        return HomeShell(
          key: ValueKey(user.uid),
          user: UserModel.fromJson(user.uid, snapshot.data!.data()!),
        );
      },
    );
  }
}
