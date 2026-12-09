import 'package:flutter/material.dart';

class LoginFields extends StatelessWidget {
  final TextEditingController email;
  final TextEditingController password;

  const LoginFields({super.key, required this.email, required this.password});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        TextFormField(
          controller: email,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email',
            prefixIcon: Icon(Icons.email),
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if (value == null || !value.contains('@')) {
              return 'Enter a valid email';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: password,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password',
            prefixIcon: Icon(Icons.lock),
            border: OutlineInputBorder(),
          ),
          validator: (value) {
            if ((value ?? '').length < 8) {
              return 'Minimum 8 characters';
            }
            return null;
          },
        ),
      ],
    );
  }
}
