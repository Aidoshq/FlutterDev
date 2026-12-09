import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';

import '../../core/env.dart';
import 'settings_model.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});
  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final mode = kReleaseMode
        ? 'release'
        : kProfileMode
        ? 'profile'
        : 'debug';
    final activeHost = context.watch<SettingsModel>().apiHost;
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: FutureBuilder<PackageInfo>(
        future: _info,
        builder: (context, snapshot) {
          if (snapshot.hasError)
            return const Center(
              child: Text('Could not read package information'),
            );
          final info = snapshot.data;
          if (info == null)
            return const Center(child: CircularProgressIndicator());
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Icon(Icons.people_alt_rounded, size: 64),
              const Center(child: Text('Users')),
              ListTile(
                title: const Text('Version'),
                subtitle: Text('${info.version} (${info.buildNumber})'),
              ),
              ListTile(title: const Text('Build mode'), subtitle: Text(mode)),
              ListTile(
                title: const Text('Environment'),
                subtitle: Text(Env.name),
              ),
              ListTile(title: const Text('API host'), subtitle: Text(Env.host)),
              if (kDebugMode && activeHost != Env.host)
                ListTile(
                  title: const Text('Active debug host'),
                  subtitle: Text(activeHost),
                ),
              ListTile(
                title: const Text('Repository'),
                subtitle: Text(Env.useFakes ? 'Fake' : 'HTTP'),
              ),
              ListTile(
                title: const Text('Licenses'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLicensePage(
                  context: context,
                  applicationName: 'Users',
                  applicationVersion: info.version,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
