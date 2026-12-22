import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/auth_provider.dart';

class AppRoutes {
  static const vehicles = '/vehicles',
      maintenance = '/maintenance',
      maps = '/maps',
      scanner = '/scanner',
      reminders = '/reminders',
      mechanics = '/mechanics',
      chats = '/chats';
  static final Map<String, WidgetBuilder> modules = {};

  static void open(BuildContext context, String route) {
    if (context.read<AuthProvider>().user == null) return;
    final builder = modules[route];
    if (builder == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('This feature is awaiting team integration.'),
        ),
      );
      return;
    }
    Navigator.of(context).push(MaterialPageRoute<void>(builder: builder));
  }
}
