class RoutePoint {
  const RoutePoint({
    required this.latitude,
    required this.longitude,
    this.altitude,
    required this.timestampMs,
  });

  final double latitude;
  final double longitude;
  final double? altitude;
  final int timestampMs;

  Map<String, dynamic> toJson() => {
        'latitude': latitude,
        'longitude': longitude,
        'altitude': altitude,
        'timestampMs': timestampMs,
      };

  factory RoutePoint.fromJson(Map<String, dynamic> json) => RoutePoint(
        latitude: (json['latitude'] as num).toDouble(),
        longitude: (json['longitude'] as num).toDouble(),
        altitude: (json['altitude'] as num?)?.toDouble(),
        timestampMs: (json['timestampMs'] as num).toInt(),
      );
}

class RunSession {
  const RunSession({
    required this.id,
    required this.title,
    required this.dateISO,
    required this.distanceKm,
    required this.durationSec,
    required this.calories,
    required this.elevationGainM,
    required this.routePoints,
    this.activityType = 'Running',
    this.isIndoor = false,
  });

  final String id;
  final String title;
  final String dateISO;
  final double distanceKm;
  final int durationSec;
  final int calories;
  final int elevationGainM;
  final List<RoutePoint> routePoints;
  final String activityType;
  final bool isIndoor;

  RunSession copyWith({
    String? id,
    String? title,
    String? dateISO,
    double? distanceKm,
    int? durationSec,
    int? calories,
    int? elevationGainM,
    List<RoutePoint>? routePoints,
    String? activityType,
    bool? isIndoor,
  }) {
    return RunSession(
      id: id ?? this.id,
      title: title ?? this.title,
      dateISO: dateISO ?? this.dateISO,
      distanceKm: distanceKm ?? this.distanceKm,
      durationSec: durationSec ?? this.durationSec,
      calories: calories ?? this.calories,
      elevationGainM: elevationGainM ?? this.elevationGainM,
      routePoints: routePoints ?? this.routePoints,
      activityType: activityType ?? this.activityType,
      isIndoor: isIndoor ?? this.isIndoor,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'dateISO': dateISO,
        'distanceKm': distanceKm,
        'durationSec': durationSec,
        'calories': calories,
        'elevationGainM': elevationGainM,
        'routePoints': routePoints.map((p) => p.toJson()).toList(),
        'activityType': activityType,
        'isIndoor': isIndoor,
      };

  factory RunSession.fromJson(Map<String, dynamic> json) {
    final title = json['title'] as String;
    final inferredType = _inferLegacyActivityType(title);
    final activityType = (json['activityType'] as String?) ?? inferredType;
    final isIndoor = (json['isIndoor'] as bool?) ??
        (activityType.toLowerCase() == 'treadmill' ||
            title.toLowerCase().contains('indoor'));

    return RunSession(
      id: json['id'] as String,
      title: title,
      dateISO: json['dateISO'] as String,
      distanceKm: (json['distanceKm'] as num).toDouble(),
      durationSec: (json['durationSec'] as num).toInt(),
      calories: (json['calories'] as num).toInt(),
      elevationGainM: (json['elevationGainM'] as num).toInt(),
      routePoints: (json['routePoints'] as List<dynamic>? ?? [])
          .map((e) => RoutePoint.fromJson(e as Map<String, dynamic>))
          .toList(),
      activityType: activityType,
      isIndoor: isIndoor,
    );
  }

  static String _inferLegacyActivityType(String title) {
    final lower = title.toLowerCase();
    if (lower.contains('cycling') ||
        lower.contains('sepeda') ||
        lower.contains('bike')) {
      return 'Cycling';
    }
    if (lower.contains('treadmill') || lower.contains('indoor')) {
      return 'Treadmill';
    }
    if (lower.contains('walk') || lower.contains('jalan')) {
      return 'Walking';
    }
    return 'Running';
  }
}
