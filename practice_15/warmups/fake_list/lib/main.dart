import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

enum LoadState { loading, error, empty, data }

enum DemoMode { data, error, empty }

class FakeRepository {
  Future<List<String>> fetch(DemoMode mode) async {
    await Future<void>.delayed(const Duration(seconds: 1));
    if (mode == DemoMode.error) throw StateError('Could not load');
    return mode == DemoMode.empty ? [] : ['Aruzhan', 'Dias', 'Amina'];
  }
}

class UsersModel extends ChangeNotifier {
  UsersModel(this.repo);
  final FakeRepository repo;
  LoadState state = LoadState.loading;
  List<String> items = [];
  bool _disposed = false;
  Future<void> load(DemoMode mode) async {
    if (_disposed) return;
    state = LoadState.loading;
    notifyListeners();
    try {
      final result = await repo.fetch(mode);
      if (_disposed) return;
      items = result;
      state = items.isEmpty ? LoadState.empty : LoadState.data;
    } on StateError {
      if (_disposed) return;
      state = LoadState.error;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

void main() => runApp(
  ChangeNotifierProvider(
    create: (_) => UsersModel(FakeRepository())..load(DemoMode.data),
    child: const MaterialApp(home: UsersScreen()),
  ),
);

class UsersScreen extends StatelessWidget {
  const UsersScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final m = context.watch<UsersModel>();
    final busy = m.state == LoadState.loading;
    return Scaffold(
      appBar: AppBar(title: const Text('Fake repository')),
      body: Column(
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final mode in DemoMode.values)
                OutlinedButton(
                  onPressed: busy ? null : () => m.load(mode),
                  child: Text(mode.name),
                ),
            ],
          ),
          Expanded(
            child: switch (m.state) {
              LoadState.loading => const Center(
                child: CircularProgressIndicator(),
              ),
              LoadState.error => Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Could not load'),
                    FilledButton(
                      onPressed: () => m.load(DemoMode.data),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
              LoadState.empty => const Center(child: Text('No users')),
              LoadState.data => ListView.builder(
                itemCount: m.items.length,
                itemBuilder: (_, i) => ListTile(title: Text(m.items[i])),
              ),
            },
          ),
        ],
      ),
    );
  }
}
