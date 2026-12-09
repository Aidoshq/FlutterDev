import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'auth_model.dart';
import 'widgets/login_header.dart';
import 'widgets/login_fields.dart';
import 'widgets/login_button.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();

  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _login(AuthModel auth) async {
    final valid = _formKey.currentState?.validate() ?? false;

    if (valid) {
      await auth.login(_email.text.trim(), _password.text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthModel>();

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Form(
              key: _formKey,
              child: Column(
                children: [
                  const LoginHeader(),
                  const SizedBox(height: 30),
                  LoginFields(email: _email, password: _password),
                  const SizedBox(height: 24),
                  if (auth.error != null)
                    Text(
                      auth.error ?? '',
                      style: const TextStyle(color: Colors.red),
                    ),
                  LoginButton(
                    isLoading: auth.isLoading,
                    onPressed: () => _login(auth),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
