import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../../core/env.dart';

class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key});

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late final Future<PackageInfo> _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('About Kitap')),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Icon(Icons.menu_book_rounded, size: 72),
              const SizedBox(height: 16),
              Text(
                'kitap.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.displaySmall,
              ),
              const Text('Your next chapter.', textAlign: TextAlign.center),
              const SizedBox(height: 24),
              LayoutBuilder(
                builder: (context, constraints) {
                  final rows = <Widget>[
                    FutureBuilder<PackageInfo>(
                      future: _info,
                      builder: (context, snapshot) {
                        final info = snapshot.data;
                        return _tile(
                          'Version',
                          info == null
                              ? (snapshot.hasError ? 'Unavailable' : 'Loading…')
                              : '${info.version} (${info.buildNumber})',
                        );
                      },
                    ),
                    _tile(
                      'Mode',
                      kReleaseMode
                          ? 'release'
                          : kProfileMode
                          ? 'profile'
                          : 'debug',
                    ),
                    _tile('Environment', Env.name),
                    _tile(
                      'Backend host',
                      Env.useFakes ? 'Offline fakes' : Env.host,
                    ),
                    _tile(
                      'Catalogue host',
                      Env.useFakes ? 'Bundled books' : 'https://gutendex.com',
                    ),
                  ];
                  final width = constraints.maxWidth >= 600
                      ? (constraints.maxWidth - 12) / 2
                      : constraints.maxWidth;
                  return Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    children: rows
                        .map((row) => SizedBox(width: width, child: row))
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 20),
              const Text(
                'Educational project · demo authentication. Do not use real credentials.',
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _tile(String label, String value) => Card(
    child: ListTile(title: Text(label), subtitle: Text(value)),
  );
}
