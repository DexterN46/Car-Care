import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/storage_service.dart';
import '../../widgets/shared_widgets.dart';

class ProfileScreen extends StatefulWidget {
  final UserModel user;
  const ProfileScreen({super.key, required this.user});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final form = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.user.name);
  bool busy = false;
  double? progress;
  Future<Uint8List?>? photo;

  @override
  void initState() {
    super.initState();
    loadPhoto();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.user.photoPath != widget.user.photoPath) loadPhoto();
    if (oldWidget.user.name != widget.user.name &&
        name.text == oldWidget.user.name) {
      name.text = widget.user.name;
    }
  }

  void loadPhoto() {
    final path = widget.user.photoPath;
    photo = path == null ? null : StorageService().readImage(path);
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  Future<void> action(Future<void> Function() fn, String? success) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await fn();
      if (mounted && success != null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(success)));
      }
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is ArgumentError
                  ? error.message.toString()
                  : 'Could not save. Check connection and Firebase setup.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          progress = null;
        });
      }
    }
  }

  Future<void> upload() async {
    final service = context.read<AuthProvider>().service;
    final file = await ImagePicker().pickImage(
      source: ImageSource.gallery,
      maxWidth: 1200,
      imageQuality: 85,
    );
    if (file == null || !mounted) return;
    final bytes = await StorageService.readSelectedImage(file);
    final path = await StorageService().uploadUserImage(
      'profile',
      'avatar',
      bytes,
      StorageService.mimeFor(file.name),
      onProgress: (value) {
        if (mounted) setState(() => progress = value);
      },
    );
    await service.profile(widget.user.uid).update({'photoPath': path});
    // The same path can contain a new photo; refresh explicitly.
    if (mounted) {
      setState(() => photo = StorageService().readImage(path));
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Photo updated.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = widget.user;
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Panel(
          child: Column(
            children: [
              FutureBuilder<Uint8List?>(
                future: photo,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                      height: 88,
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  final data = snapshot.data;
                  return Column(
                    children: [
                      CircleAvatar(
                        radius: 44,
                        backgroundImage: data == null
                            ? null
                            : MemoryImage(data),
                        child: data == null
                            ? const Icon(Icons.person, size: 40)
                            : null,
                      ),
                      if (snapshot.hasError)
                        TextButton(
                          onPressed: busy ? null : () => setState(loadPhoto),
                          child: const Text('Photo unavailable — retry'),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 12),
              Text(user.name, style: Theme.of(context).textTheme.titleLarge),
              Text(user.email),
              Text(
                user.isMechanic
                    ? 'Approved mechanic'
                    : user.mechanicPending
                    ? 'Mechanic approval pending'
                    : 'Vehicle owner',
              ),
              TextButton.icon(
                onPressed: busy ? null : () => action(upload, null),
                icon: const Icon(Icons.photo_camera_outlined),
                label: const Text('Change photo'),
              ),
              if (progress != null) LinearProgressIndicator(value: progress),
              if (!user.isMechanic && !user.mechanicPending)
                TextButton(
                  onPressed: busy
                      ? null
                      : () => action(
                          context
                              .read<AuthProvider>()
                              .service
                              .requestMechanicApproval,
                          'Mechanic approval requested.',
                        ),
                  child: const Text('Request mechanic approval'),
                ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Form(
          key: form,
          child: TextFormField(
            controller: name,
            decoration: const InputDecoration(labelText: 'Display name'),
            maxLength: 80,
            validator: (value) => (value?.trim().length ?? 0) < 2
                ? 'Enter at least 2 characters'
                : null,
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: busy
              ? null
              : () {
                  if (!form.currentState!.validate()) return;
                  final service = context.read<AuthProvider>().service;
                  action(
                    () => service.updateName(name.text),
                    'Profile updated.',
                  );
                },
          child: Text(busy ? 'Saving…' : 'Save changes'),
        ),
      ],
    );
  }
}
