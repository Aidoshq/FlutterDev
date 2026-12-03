import 'package:flutter/material.dart';

class LoginHeader extends StatelessWidget {
  const LoginHeader({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        Icon(Icons.people_alt_rounded, size: 80, color: Colors.indigo),
        SizedBox(height: 20),
        Text(
          'Welcome back',
          style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
        ),
        SizedBox(height: 4),
        Text('Sign in to Users App'),
      ],
    );
  }
}
