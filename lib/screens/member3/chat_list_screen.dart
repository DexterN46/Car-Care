import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../services/chat_service.dart';
import 'chat_screen.dart';

class MechanicsScreen extends StatefulWidget {
  const MechanicsScreen({super.key});
  @override
  State<MechanicsScreen> createState() => _MechanicsScreenState();
}

class _MechanicsScreenState extends State<MechanicsScreen> {
  final service = ChatService();
  late final directory = service.directory();
  bool busy = false;

  Future<void> connect(String id, String name) async {
    setState(() => busy = true);
    try {
      final chatId = await service.openChat(id);
      if (mounted) {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ChatScreen(chatId: chatId, title: name),
          ),
        );
      }
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not open chat. Check connection and approved role.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Registered mechanics')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: directory,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Center(child: Text('Could not load mechanics.'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs
            .where((d) => d.id != service.uid)
            .toList();
        if (docs.isEmpty)
          return const Center(
            child: Text('No approved mechanics in the directory yet.'),
          );
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final doc = docs[i], data = doc.data();
            final name = data['displayName']?.toString() ?? 'Mechanic';
            return ListTile(
              leading: const CircleAvatar(child: Icon(Icons.build)),
              title: Text(name),
              subtitle: Text(
                '${data['specialty'] ?? ''} • ${data['city'] ?? ''}',
              ),
              trailing: const Icon(Icons.chat),
              onTap: busy ? null : () => connect(doc.id, name),
            );
          },
        );
      },
    ),
  );
}

class ChatListScreen extends StatefulWidget {
  const ChatListScreen({super.key});
  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  final service = ChatService();
  late final stream = service.myChats.snapshots();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Chats')),
    body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return const Center(child: Text('Could not load chats.'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final docs = snapshot.data!.docs;
        if (docs.isEmpty)
          return const Center(
            child: Text(
              'No conversations yet. Owners can start one from Mechanics.',
            ),
          );
        return ListView.builder(
          itemCount: docs.length,
          itemBuilder: (_, i) {
            final doc = docs[i], data = doc.data();
            final isOwner = data['ownerId'] == service.uid;
            final otherId = (isOwner ? data['mechanicId'] : data['ownerId'])
                .toString();
            final label = isOwner ? 'Mechanic' : 'Customer';
            final title =
                '$label • ${otherId.substring(0, otherId.length > 6 ? 6 : otherId.length)}';
            return ListTile(
              leading: const Icon(Icons.chat_bubble_outline),
              title: Text(title),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ChatScreen(chatId: doc.id, title: title),
                ),
              ),
            );
          },
        );
      },
    ),
  );
}
