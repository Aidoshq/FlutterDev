import 'geo.dart';

class Address {
  final String city;
  final Geo geo;

  const Address({required this.city, this.geo = const Geo()});

  factory Address.fromJson(Map<String, dynamic> json) {
    final geoJson = json['geo'];

    return Address(
      city: json['city'] as String,
      geo: geoJson == null
          ? const Geo()
          : Geo.fromJson(geoJson as Map<String, dynamic>),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'city': city,
      if (geo.lat != null && geo.lng != null) 'geo': geo.toJson(),
    };
  }
}
