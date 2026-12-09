import 'package:flutter/material.dart';
import 'api/fake_api.dart';
import 'countdown_screen.dart';
import 'students_future_screen.dart';
import 'students_screen.dart';

void main() => runApp(const StudentsApp());

class StudentsApp extends StatelessWidget {
  const StudentsApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Students Async',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
        home: const HomeScreen(),
      );
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Keep the fake server alive across route visits so every second save fails.
  final _api = FakeApi();

  void _open(Widget page) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Students Async')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton(
                onPressed: () => _open(StudentsScreen(api: _api)),
                child: const Text('By hand'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _open(const StudentsFutureScreen()),
                child: const Text('FutureBuilder'),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => _open(const CountdownScreen()),
                child: const Text('Countdown'),
              ),
            ],
          ),
        ),
      );
}
