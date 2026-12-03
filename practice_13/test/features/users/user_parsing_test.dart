import 'package:flutter_test/flutter_test.dart';
import 'package:practice_12/features/users/user.dart';

Map<String, dynamic> validUserJson() {
  return {
    'id': 1,
    'name': 'Leanne Graham',
    'email': 'test@example.com',
    'phone': '123456789',
    'website': 'example.com',
    'address': {
      'city': 'Gwenborough',
      'geo': {'lat': '-37.3159', 'lng': '81.1496'},
    },
  };
}

void main() {
  test('Parses nested user JSON correctly', () {
    final user = User.fromJson(validUserJson());

    expect(user.id, 1);
    expect(user.name, 'Leanne Graham');
    expect(user.address.city, 'Gwenborough');
    expect(user.address.geo.lat, -37.3159);
    expect(user.address.geo.lng, 81.1496);
  });

  test('Rejects string instead of integer id', () {
    final json = validUserJson();
    json['id'] = '1';

    expect(() => User.fromJson(json), throwsA(isA<TypeError>()));
  });
}
