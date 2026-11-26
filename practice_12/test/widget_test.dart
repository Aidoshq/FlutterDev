import 'package:flutter_test/flutter_test.dart';
import 'package:practice_12/features/users/user.dart';

void main() {
  test('User JSON round trip', () {
    const user = User(
      id: 1,
      name: 'Test User',
      email: 'test@gmail.com',
      phone: '123456789',
      website: 'example.com',
      city: 'Almaty',
    );

    final restored = User.fromJson(user.toJson());

    expect(restored.id, user.id);
    expect(restored.name, user.name);
    expect(restored.email, user.email);
    expect(restored.phone, user.phone);
    expect(restored.website, user.website);
    expect(restored.city, user.city);
  });
}
