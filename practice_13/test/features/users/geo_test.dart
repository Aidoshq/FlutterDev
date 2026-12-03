import 'package:flutter_test/flutter_test.dart';
import 'package:practice_12/features/users/geo.dart';

void main() {
  test('Geo parses valid coordinates', () {
    final geo = Geo.fromJson({'lat': '-37.3159', 'lng': '81.1496'});

    expect(geo.lat, -37.3159);
    expect(geo.lng, 81.1496);
  });

  test('Geo rejects incorrect latitude type', () {
    expect(
      () => Geo.fromJson({'lat': -37.3159, 'lng': '81.1496'}),
      throwsA(isA<TypeError>()),
    );
  });
}
