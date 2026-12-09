import 'package:flutter/material.dart';

class UsersHeader extends StatelessWidget implements PreferredSizeWidget {
  final VoidCallback onProfile;
  final VoidCallback onSettings;

  const UsersHeader({
    super.key,
    required this.onProfile,
    required this.onSettings,
  });

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      title: const Text('Users'),
      actions: [
        IconButton(icon: const Icon(Icons.person), onPressed: onProfile),
        IconButton(icon: const Icon(Icons.settings), onPressed: onSettings),
      ],
    );
  }
}
