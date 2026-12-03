class Geo {
  final double? lat;
  final double? lng;

  const Geo({this.lat, this.lng});

  factory Geo.fromJson(Map<String, dynamic> json) {
    return Geo(
      lat: double.parse(json['lat'] as String),
      lng: double.parse(json['lng'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {'lat': lat?.toString(), 'lng': lng?.toString()};
  }
}
