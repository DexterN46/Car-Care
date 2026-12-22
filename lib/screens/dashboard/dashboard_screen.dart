import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../core/app_routes.dart';
import '../../models/user_model.dart';
import '../../widgets/shared_widgets.dart';

class DashboardScreen extends StatefulWidget {
  final UserModel user;
  const DashboardScreen({super.key, required this.user});
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Stream<QuerySnapshot<Map<String, dynamic>>> vehicles, reminders;
  late Stream<DocumentSnapshot<Map<String, dynamic>>> summary;

  @override
  void initState() {
    super.initState();
    bindStreams();
  }

  @override
  void didUpdateWidget(covariant DashboardScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.uid != widget.user.uid) bindStreams();
  }

  void bindStreams() {
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(widget.user.uid);
    vehicles = ref
        .collection('vehicles')
        .limit(1)
        .snapshots(includeMetadataChanges: true);
    summary = ref
        .collection('dashboard')
        .doc('summary')
        .snapshots(includeMetadataChanges: true);
    reminders = ref
        .collection('reminders')
        .where('status', isEqualTo: 'pending')
        .orderBy('dueAt')
        .limit(3)
        .snapshots(includeMetadataChanges: true);
  }

  void retry() => setState(bindStreams);

  Widget status(SnapshotMetadata metadata) {
    if (metadata.hasPendingWrites) return const Text('Waiting for cloud sync');
    if (metadata.isFromCache) return const Text('Showing cached information');
    return const SizedBox.shrink();
  }

  Widget metric(IconData icon, String title, String value) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: Theme.of(context).colorScheme.primary),
        const SizedBox(height: 12),
        Text(title),
        const SizedBox(height: 5),
        Text(
          value,
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      ],
    ),
  );

  Widget shortcut(IconData icon, String name, String path) =>
      OutlinedButton.icon(
        onPressed: () => AppRoutes.open(context, path),
        icon: Icon(icon),
        label: Text(name),
      );

  Widget failed(String message) => Panel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(message),
        TextButton.icon(
          onPressed: retry,
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
        ),
      ],
    ),
  );

  Widget vehicleCard() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: vehicles,
    builder: (context, snapshot) {
      if (snapshot.hasError) return failed('Could not load vehicles.');
      if (!snapshot.hasData) {
        return const Panel(child: LinearProgressIndicator());
      }
      final docs = snapshot.data!.docs;
      final car = docs.isEmpty ? null : docs.first.data();
      final metadata = snapshot.data!.metadata;
      return Container(
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF112C3B), Color(0xFF155D5D)],
          ),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Icon(
                  Icons.directions_car_rounded,
                  color: Color(0xFF8FE0D6),
                  size: 44,
                ),
                if (metadata.hasPendingWrites)
                  const Text(
                    'Sync pending',
                    style: TextStyle(color: Colors.white70),
                  )
                else if (metadata.isFromCache)
                  const Text('Cached', style: TextStyle(color: Colors.white70)),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              car == null
                  ? 'No vehicle yet'
                  : '${car['brand'] ?? ''} ${car['model'] ?? ''}',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 25,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              car == null
                  ? 'Add a vehicle to start tracking.'
                  : '${car['mileage'] ?? '—'} km',
              style: const TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => AppRoutes.open(context, AppRoutes.vehicles),
              icon: const Icon(Icons.arrow_forward),
              label: const Text('My vehicles'),
            ),
          ],
        ),
      );
    },
  );

  Widget summaryCard() => StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
    stream: summary,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return failed('Could not load the dashboard summary.');
      }
      if (!snapshot.hasData) {
        return const Panel(child: LinearProgressIndicator());
      }
      final data = snapshot.data!.data() ?? {};
      final score = data['healthScore'], expenses = data['monthlyExpenses'];
      final nextService = data['nextService'];
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          status(snapshot.data!.metadata),
          LayoutBuilder(
            builder: (context, box) {
              final items = [
                metric(
                  Icons.monitor_heart_outlined,
                  'Maintenance score',
                  score is num
                      ? '${score.toStringAsFixed(0)}/100'
                      : 'Not available',
                ),
                metric(
                  Icons.account_balance_wallet_outlined,
                  'Monthly expenses',
                  expenses is num
                      ? '${expenses.toStringAsFixed(2)} EGP'
                      : 'Not available',
                ),
              ];
              if (box.maxWidth < 340) {
                return Column(
                  children: [
                    items.first,
                    const SizedBox(height: 10),
                    items.last,
                  ],
                );
              }
              return Row(
                children: [
                  Expanded(child: items.first),
                  const SizedBox(width: 12),
                  Expanded(child: items.last),
                ],
              );
            },
          ),
          const SizedBox(height: 12),
          Panel(
            child: Row(
              children: [
                Icon(
                  Icons.event_available,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Next service'),
                      Text(
                        nextService is String && nextService.isNotEmpty
                            ? nextService
                            : 'No prediction yet',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Maintenance score tracks service adherence, not mechanical safety.',
            style: TextStyle(fontSize: 12),
          ),
        ],
      );
    },
  );

  Widget remindersCard() => StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
    stream: reminders,
    builder: (context, snapshot) {
      if (snapshot.hasError) return failed('Reminders unavailable.');
      if (!snapshot.hasData) {
        return const Panel(child: LinearProgressIndicator());
      }
      final docs = snapshot.data!.docs;
      return Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Upcoming reminders',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            status(snapshot.data!.metadata),
            if (docs.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text('No pending reminders.'),
              ),
            for (final doc in docs)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.event_note),
                title: Text(doc.data()['title']?.toString() ?? 'Maintenance'),
                subtitle: Text(
                  doc.data()['dueAt'] is Timestamp
                      ? MaterialLocalizations.of(context).formatMediumDate(
                          (doc.data()['dueAt'] as Timestamp).toDate().toLocal(),
                        )
                      : 'Date unavailable',
                ),
              ),
            TextButton(
              onPressed: () => AppRoutes.open(context, AppRoutes.reminders),
              child: const Text('All reminders'),
            ),
          ],
        ),
      );
    },
  );

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'Welcome, ${user.name}',
          style: Theme.of(context).textTheme.headlineMedium
              ?.copyWith(fontWeight: FontWeight.w800),
        ),
        Text(user.isMechanic ? 'Mechanic workspace' : 'Your vehicle overview'),
        if (user.mechanicPending)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'Mechanic approval pending. Owner access remains active.',
            ),
          ),
        const SizedBox(height: 22),
        if (user.isMechanic)
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'Customer conversations',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () => AppRoutes.open(context, AppRoutes.chats),
                  icon: const Icon(Icons.chat_bubble_outline),
                  label: const Text('Open chats'),
                ),
              ],
            ),
          )
        else ...[
          vehicleCard(),
          const SizedBox(height: 18),
          summaryCard(),
          const SizedBox(height: 16),
          remindersCard(),
        ],
        const SizedBox(height: 24),
        Text(
          'Quick actions',
          style: Theme.of(context).textTheme.titleLarge
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            if (!user.isMechanic)
              shortcut(
                Icons.build_circle_outlined,
                'Maintenance',
                AppRoutes.maintenance,
              ),
            if (!user.isMechanic)
              shortcut(
                Icons.qr_code_scanner,
                'Scan mileage',
                AppRoutes.scanner,
              ),
            if (!user.isMechanic)
              shortcut(
                Icons.notifications_none,
                'Reminders',
                AppRoutes.reminders,
              ),
            shortcut(
              Icons.location_on_outlined,
              'Nearby services',
              AppRoutes.maps,
            ),
            shortcut(Icons.build_outlined, 'Mechanics', AppRoutes.mechanics),
            shortcut(Icons.chat_outlined, 'Chats', AppRoutes.chats),
          ],
        ),
      ],
    );
  }
}
