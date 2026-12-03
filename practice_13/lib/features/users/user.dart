import 'address.dart';

class User {
  final int id;
  final String name;
  final String email;
  final String phone;
  final String website;
  final String city;

  final Address? parsedAddress;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.website,
    required this.city,
    this.parsedAddress,
  });

  Address get address => parsedAddress ?? Address(city: city);

  factory User.fromJson(Map<String, dynamic> json) {
    final address = Address.fromJson(json['address'] as Map<String, dynamic>);

    return User(
      id: (json['id'] as num).toInt(),
      name: json['name'] as String,
      email: json['email'] as String,
      phone: json['phone'] as String,
      website: json['website'] as String,
      city: address.city,
      parsedAddress: address,
    );
  }

  String get phoneDigits =>
      phone.split(' x').first.replaceAll(RegExp(r'[^0-9+]'), '');

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'website': website,
      'address': address.toJson(),
    };
  }
}
