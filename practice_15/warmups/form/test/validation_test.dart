import 'package:flutter_test/flutter_test.dart';

import 'package/warmup_form/validation.dart';

void main() {
  test('name requires two characters after trimming', () {
    expect(validateName(' A '), isNotNull);
    expect(validateName(' Aida '), isNull);
  });
  test('email validation accepts basic email format', () {
    expect(validateEmail('a@b'), isNotNull);
    expect(validateEmail('a@example.com'), isNull);
  });
}
