import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import 'storage_service.dart';

class ChatService {
  final db = FirebaseFirestore.instance;
  String get uid => FirebaseAuth.instance.currentUser!.uid;
  CollectionReference<Map<String, dynamic>> get chats => db.collection('chats');

  Stream<QuerySnapshot<Map<String, dynamic>>> directory() =>
      db.collection('mechanics').snapshots();

  Query<Map<String, dynamic>> get myChats =>
      chats.where('participants', arrayContains: uid);

  Future<String> openChat(String mechanicId) async {
    final existing = await myChats.get();
    for (final doc in existing.docs) {
      if (doc.data()['mechanicId'] == mechanicId) return doc.id;
    }
    final doc = await chats.add({
      'ownerId': uid,
      'mechanicId': mechanicId,
      'participants': [uid, mechanicId],
      'createdAt': FieldValue.serverTimestamp(),
    });
    return doc.id;
  }

  CollectionReference<Map<String, dynamic>> messages(String chatId) =>
      chats.doc(chatId).collection('messages');

  Future<void> send(String chatId, String text, {XFile? image}) async {
    final body = text.trim();
    if (body.length > 4000) throw ArgumentError('Message is too long.');
    if (body.isEmpty && image == null) return;
    final message = messages(chatId).doc();
    String path = '';
    if (image != null) {
      final bytes = await StorageService.readSelectedImage(image);
      path = await StorageService().uploadImage(
        'chats/$chatId/$uid/${message.id}',
        bytes,
        StorageService.mimeFor(image.name),
      );
    }
    try {
      await message.set({
        'senderId': uid,
        'text': body,
        'imagePath': path,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      if (path.isNotEmpty) {
        try {
          await StorageService().deleteImage(path);
        } catch (_) {}
      }
      rethrow;
    }
  }

  Future<void> markRead(DocumentReference<Map<String, dynamic>> message) =>
      message.collection('receipts').doc(uid).set({
        'readAt': FieldValue.serverTimestamp(),
      });
}
