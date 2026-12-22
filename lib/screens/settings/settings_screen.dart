import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/theme_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/notification_service.dart';
import '../../widgets/shared_widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool busy = false;
  Future<void> toggle(bool value) async {
    setState(() => busy = true);
    try {
      if (value) {
        await NotificationService.instance.enable();
      } else {
        await NotificationService.instance.disable();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not change notifications. Check permissions and internet.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = context.watch<ThemeProvider>(),
        auth = context.watch<AuthProvider>(),
        notifications = NotificationService.instance;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 10),
              DropdownButtonFormField<ThemeMode>(
                initialValue: theme.mode,
                decoration: const InputDecoration(labelText: 'Theme'),
                items: ThemeMode.values
                    .map((v) => DropdownMenuItem(value: v, child: Text(v.name)))
                    .toList(),
                onChanged: (v) async {
                  if (v != null) {
                    try {
                      await theme.setMode(v);
                    } catch (_) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Could not save theme.'),
                          ),
                        );
                      }
                    }
                  }
                },
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.account_circle_outlined),
            title: const Text('Signed in as'),
            subtitle: Text(auth.user?.email ?? ''),
          ),
        ),
        const SizedBox(height: 14),
        Panel(
          child: ListenableBuilder(
            listenable: notifications,
            builder: (context, child) => SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Maintenance notifications'),
              subtitle: Text(
                notifications.error ??
                    (notifications.supported
                        ? 'Allow reminder alerts on this device'
                        : 'Available on Android'),
              ),
              value: notifications.active,
              onChanged:
                  busy || notifications.working || !notifications.supported
                  ? null
                  : toggle,
            ),
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: auth.busy
              ? null
              : () async {
                  final ok = await auth.logout();
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(auth.error ?? 'Sign out failed')),
                    );
                  }
                },
          icon: const Icon(Icons.logout),
          label: const Text('Sign out'),
        ),
      ],
    );
  }
}
