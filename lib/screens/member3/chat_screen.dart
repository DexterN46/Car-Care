import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../../services/chat_service.dart';
import '../../services/storage_service.dart';
import 'call_screen.dart';

class ChatScreen extends StatefulWidget {
  final String chatId, title;
  const ChatScreen({super.key, required this.chatId, required this.title});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final service = ChatService();
  final input = TextEditingController();
  final marked = <String>{};
  bool busy = false;
  late final stream = service
      .messages(widget.chatId)
      .orderBy('createdAt', descending: true)
      .limit(50)
      .snapshots();
  late final calls = service.chats.doc(widget.chatId).collection('calls');
  late final callStream = calls
      .orderBy('createdAt', descending: true)
      .limit(20)
      .snapshots();

  Future<void> send({bool image = false}) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final file = image
          ? await ImagePicker().pickImage(
              source: ImageSource.gallery,
              imageQuality: 80,
            )
          : null;
      if (image && file == null) return;
      if (!mounted) return;
      await service.send(widget.chatId, input.text, image: file);
      if (mounted) input.clear();
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Send failed. Check internet or select a JPEG/PNG/WebP under 5 MB.',
            ),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void call(bool video, {String? incomingId}) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CallScreen(
          chatId: widget.chatId,
          video: video,
          incomingId: incomingId,
        ),
      ),
    );
  }

  Future<void> mark(DocumentReference<Map<String, dynamic>> ref) async {
    if (!marked.add(ref.id)) return;
    try {
      await service.markRead(ref);
    } catch (_) {
      marked.remove(ref.id);
    }
  }

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [
        IconButton(
          tooltip: 'Voice call',
          onPressed: () => call(false),
          icon: const Icon(Icons.call),
        ),
        IconButton(
          tooltip: 'Video call',
          onPressed: () => call(true),
          icon: const Icon(Icons.videocam),
        ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: callStream,
            builder: (_, snapshot) {
              if (!snapshot.hasData) return const SizedBox.shrink();
              final incoming = snapshot.data!.docs.where((d) {
                final data = d.data();
                final at = data['createdAt'];
                return data['callerId'] != service.uid &&
                    data['status'] == 'ringing' &&
                    at is Timestamp &&
                    DateTime.now().difference(at.toDate()).inSeconds < 90;
              }).toList();
              if (incoming.isEmpty) return const SizedBox.shrink();
              final doc = incoming.first;
              return ListTile(
                title: Text(
                  doc.data()['video'] == true
                      ? 'Incoming video call'
                      : 'Incoming voice call',
                ),
                trailing: Wrap(
                  children: [
                    IconButton(
                      tooltip: 'Accept',
                      icon: const Icon(Icons.call, color: Colors.green),
                      onPressed: () =>
                          call(doc.data()['video'] == true, incomingId: doc.id),
                    ),
                    IconButton(
                      tooltip: 'Decline',
                      icon: const Icon(Icons.call_end, color: Colors.red),
                      onPressed: () async {
                        try {
                          await doc.reference.update({'status': 'ended'});
                        } catch (_) {
                          if (context.mounted)
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Could not decline call.'),
                              ),
                            );
                        }
                      },
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: stream,
              builder: (_, snapshot) {
                if (snapshot.hasError)
                  return const Center(child: Text('Messages unavailable.'));
                if (!snapshot.hasData)
                  return const Center(child: CircularProgressIndicator());
                final docs = snapshot.data!.docs;
                return ListView.builder(
                  reverse: true,
                  itemCount: docs.length,
                  itemBuilder: (_, i) {
                    final doc = docs[i], data = doc.data();
                    final mine = data['senderId'] == service.uid;
                    if (!mine && !doc.metadata.hasPendingWrites) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted &&
                            ModalRoute.of(context)?.isCurrent == true)
                          mark(doc.reference);
                      });
                    }
                    final path = data['imagePath']?.toString() ?? '';
                    return Align(
                      alignment: mine
                          ? Alignment.centerRight
                          : Alignment.centerLeft,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 270),
                        margin: const EdgeInsets.all(6),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: mine
                              ? Theme.of(context).colorScheme.primaryContainer
                              : Theme.of(context)
                                    .colorScheme
                                    .surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (path.isNotEmpty)
                              ChatImage(key: ValueKey(path), path: path),
                            if ((data['text'] ?? '').toString().isNotEmpty)
                              Text(data['text'].toString()),
                            if (mine)
                              StreamBuilder<
                                QuerySnapshot<Map<String, dynamic>>
                              >(
                                stream: doc.reference
                                    .collection('receipts')
                                    .snapshots(),
                                builder: (_, receipts) => Text(
                                  doc.metadata.hasPendingWrites
                                      ? 'Sending…'
                                      : receipts.data?.docs.any(
                                              (r) => r.id != service.uid,
                                            ) ==
                                            true
                                      ? 'Read ✓✓'
                                      : 'Sent ✓',
                                  style: const TextStyle(fontSize: 11),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          if (busy) const LinearProgressIndicator(),
          Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Send image',
                  onPressed: busy ? null : () => send(image: true),
                  icon: const Icon(Icons.image),
                ),
                Expanded(
                  child: TextField(
                    controller: input,
                    maxLength: 4000,
                    decoration: const InputDecoration(
                      hintText: 'Message',
                      counterText: '',
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Send',
                  onPressed: busy ? null : () => send(),
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class ChatImage extends StatefulWidget {
  final String path;
  const ChatImage({super.key, required this.path});
  @override
  State<ChatImage> createState() => _ChatImageState();
}

class _ChatImageState extends State<ChatImage> {
  late final Future<Uint8List?> image = StorageService().readImage(widget.path);
  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List?>(
    future: image,
    builder: (_, snapshot) {
      if (snapshot.hasError) return const Text('Image unavailable.');
      if (!snapshot.hasData)
        return const SizedBox(
          height: 80,
          child: Center(child: CircularProgressIndicator()),
        );
      return Image.memory(
        snapshot.data!,
        height: 160,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => const Text('Invalid image.'),
      );
    },
  );
}
