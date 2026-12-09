import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/env.dart';
import '../auth/auth_model.dart';
import '../users/users_model.dart';
import '../users/widgets/city_filter.dart';
import 'settings_model.dart';
import 'about_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickHost(BuildContext context, SettingsModel settings) async {
    final selected = await showDialog<String>(
      context: context,
      builder: (dialogContext) => SimpleDialog(
        title: const Text('Developer: API host'),
        children: [
          for (final host in {
            Env.host,
            'jsonplaceholder.typicode.com',
            'example.invalid',
          })
            SimpleDialogOption(
              onPressed: () => Navigator.pop(dialogContext, host),
              child: Text(host),
            ),
        ],
      ),
    );
    if (!context.mounted || selected == null) return;
    await settings.setApiHost(selected);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Host saved. Refresh the users list.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsModel>();
    final users = context.watch<UsersModel>();
    final cities = users.cities;
    final selectedCity = cities.contains(settings.city) ? settings.city : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Dark mode'),
            secondary: const Icon(Icons.dark_mode),
            value: settings.dark,
            onChanged: settings.setDark,
          ),
          const Divider(),
          CityFilter(
            cities: cities,
            selectedCity: selectedCity,
            onChanged: (value) {
              unawaited(settings.setCity(value));
            },
          ),
          const SizedBox(height: 24),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: const Text('About'),
            onTap: () {
              Navigator.of(context).push<void>(
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              );
            },
          ),
          if (kDebugMode)
            ListTile(
              leading: const Icon(Icons.developer_mode),
              title: const Text('Developer: API host'),
              subtitle: Text(settings.apiHost),
              onTap: () => _pickHost(context, settings),
            ),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Sign out'),
            onTap: () async {
              final auth = context.read<AuthModel>();
              await auth.logout();
              if (!context.mounted) return;
              Navigator.of(context).popUntil((route) => route.isFirst);
            },
          ),
        ],
      ),
    );
  }
}
