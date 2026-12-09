import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class CounterModel extends ChangeNotifier {
  int _count = 0;
  int get count => _count;
  void increment() {
    _count++;
    notifyListeners();
  }
}

void main() => runApp(
  ChangeNotifierProvider(
    create: (_) => CounterModel(),
    child: const MaterialApp(home: CounterScreen()),
  ),
);

class CounterScreen extends StatelessWidget {
  const CounterScreen({super.key, this.second = false});
  final bool second;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(second ? 'Second screen' : 'Counter')),
    body: Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${context.watch<CounterModel>().count}',
            style: Theme.of(context).textTheme.displayLarge,
          ),
          FilledButton(
            onPressed: () => context.read<CounterModel>().increment(),
            child: const Text('Increment'),
          ),
          if (!second)
            TextButton(
              onPressed: () => Navigator.of(context).push<void>(
                MaterialPageRoute(
                  builder: (_) => const CounterScreen(second: true),
                ),
              ),
              child: const Text('Open second screen'),
            ),
        ],
      ),
    ),
  );
}
