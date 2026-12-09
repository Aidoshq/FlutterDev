String? validateName(String? value) =>
    (value ?? '').trim().length < 2 ? 'Enter at least 2 characters' : null;
String? validateEmail(String? value) =>
    RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch((value ?? '').trim())
    ? null
    : 'Enter a valid email';
