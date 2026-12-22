import 'dart:async';
import 'dart:typed_data';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

class StorageService {
  static const maxBytes = 5 * 1024 * 1024;
  static const imageTypes = ['image/jpeg', 'image/png', 'image/webp'];
  final storage = FirebaseStorage.instance;
  String get uid => FirebaseAuth.instance.currentUser!.uid;

  static String mimeFor(String name) {
    final n = name.toLowerCase();
    if (n.endsWith('.jpg') || n.endsWith('.jpeg')) return 'image/jpeg';
    if (n.endsWith('.png')) return 'image/png';
    if (n.endsWith('.webp')) return 'image/webp';
    return '';
  }

  static Future<Uint8List> readSelectedImage(XFile file) async {
    final size = await file.length();
    if (size <= 0 ||
        size > maxBytes ||
        !imageTypes.contains(mimeFor(file.name))) {
      throw ArgumentError('Choose JPEG, PNG or WebP under 5 MB.');
    }
    return file.readAsBytes();
  }

  Future<String> uploadUserImage(
    String category,
    String fileId,
    Uint8List bytes,
    String mime, {
    void Function(double)? onProgress,
  }) async {
    if (!['profile', 'vehicles', 'invoices'].contains(category) ||
        !RegExp(r'^[a-zA-Z0-9_-]{1,100}$').hasMatch(fileId) ||
        (category == 'profile' && fileId != 'avatar')) {
      throw ArgumentError('Invalid destination');
    }
    return uploadImage(
      'users/$uid/$category/$fileId',
      bytes,
      mime,
      onProgress: onProgress,
    );
  }

  Future<String> uploadImage(
    String path,
    Uint8List bytes,
    String mime, {
    void Function(double)? onProgress,
  }) async {
    if (bytes.isEmpty ||
        bytes.length > maxBytes ||
        !imageTypes.contains(mime)) {
      throw ArgumentError('Choose JPEG, PNG or WebP under 5 MB.');
    }
    final task = storage
        .ref(path)
        .putData(bytes, SettableMetadata(contentType: mime));
    StreamSubscription<TaskSnapshot>? sub;
    if (onProgress != null) {
      sub = task.snapshotEvents.listen((event) {
        if (event.totalBytes > 0) {
          onProgress(event.bytesTransferred / event.totalBytes);
        }
      }, onError: (Object _) {});
    }
    try {
      await task;
      return path;
    } finally {
      await sub?.cancel();
    }
  }

  Future<Uint8List?> readImage(String path) =>
      storage.ref(path).getData(maxBytes);
  Future<void> deleteImage(String path) => storage.ref(path).delete();
}
