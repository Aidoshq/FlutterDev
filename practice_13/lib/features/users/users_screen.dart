import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../profile/profile_screen.dart';
import '../settings/settings_model.dart';
import '../settings/settings_screen.dart';

import 'user.dart';
import 'users_model.dart';
import 'user_detail_screen.dart';

import 'widgets/users_header.dart';
import 'widgets/offline_banner.dart';
import 'widgets/users_error_view.dart';
import 'widgets/users_empty_view.dart';
import 'widgets/user_tile.dart';

class UsersScreen extends StatefulWidget {
  const UsersScreen({super.key});

  @override
  State<UsersScreen> createState() => _UsersScreenState();
}

class _UsersScreenState extends State<UsersScreen> {
  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(context.read<UsersModel>().load());
    });
  }

  @override
  Widget build(BuildContext context) {
    final model = context.watch<UsersModel>();
    final settings = context.watch<SettingsModel>();
    final users = model.filteredUsers(settings.city);

    return Scaffold(
      appBar: UsersHeader(
        onProfile: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
          );
        },
        onSettings: () {
          Navigator.push(
            context,
            MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
          );
        },
      ),
      body: Column(
        children: [
          if (model.fromCache && model.error == null)
            OfflineBanner(onRetry: model.isLoading ? null : model.load),
          Expanded(child: _buildContent(model, users)),
        ],
      ),
    );
  }

  Widget _buildContent(UsersModel model, List<User> users) {
    if (model.isLoading && model.users.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (model.error != null) {
      return UsersErrorView(
        message: model.error ?? 'Error',
        onRetry: model.load,
      );
    }

    if (users.isEmpty) {
      return const UsersEmptyView();
    }

    return RefreshIndicator(
      onRefresh: model.load,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        itemCount: users.length,
        itemBuilder: (context, index) {
          final user = users[index];

          return UserTile(
            user: user,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => UserDetailScreen(user: user),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
