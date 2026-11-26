import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _prefs = SharedPreferencesAsync();

  String? photoPath;

  @override
  void initState() {
    super.initState();
    _loadPhoto();
  }

  Future<void> _loadPhoto() async {
    final path = await _prefs.getString('avatar');

    if (!mounted) return;

    setState(() {
      photoPath = path;
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final image = await ImagePicker().pickImage(
        source: source,
        maxWidth: 1024,
        imageQuality: 85,
      );

      if (image == null || !mounted) return;

      final directory = await getApplicationDocumentsDirectory();

      final saved = await File(image.path).copy('${directory.path}/avatar.jpg');

      await _prefs.setString('avatar', saved.path);

      if (!mounted) return;

      FileImage(saved).evict();

      setState(() {
        photoPath = saved.path;
      });
    } catch (e) {
      if (!mounted) return;
      _showMessage('Unable to save photo: $e');
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _takePhoto() async {
    final status = await Permission.camera.request();

    if (!mounted) return;

    switch (status) {
      case PermissionStatus.granted:
        await _pickPhoto(ImageSource.camera);

      case PermissionStatus.denied:
        _showMessage('Camera permission was denied.');

      case PermissionStatus.permanentlyDenied:
        final openSettings = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Camera permission'),
            content: const Text('Allow camera access in app settings.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Open settings'),
              ),
            ],
          ),
        );

        if (openSettings == true) {
          await openAppSettings();
        }

      case PermissionStatus.restricted:
        _showMessage('Camera access is restricted.');

      case PermissionStatus.limited:
        _showMessage('Camera access is limited.');

      case PermissionStatus.provisional:
        _showMessage('Camera access is provisional.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final path = photoPath;
    final file = path == null ? null : File(path);
    final hasPhoto = file?.existsSync() ?? false;

    return Scaffold(
      appBar: AppBar(title: const Text('My Profile')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(
              radius: 65,
              backgroundImage: hasPhoto && file != null
                  ? FileImage(file)
                  : null,
              child: hasPhoto ? null : const Icon(Icons.person, size: 65),
            ),
            const SizedBox(height: 24),
            const Text('Profile photo', style: TextStyle(fontSize: 22)),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => _pickPhoto(ImageSource.gallery),
              icon: const Icon(Icons.photo_library),
              label: const Text('Choose photo'),
            ),
            OutlinedButton.icon(
              onPressed: _takePhoto,
              icon: const Icon(Icons.camera_alt),
              label: const Text('Take photo'),
            ),
          ],
        ),
      ),
    );
  }
}
