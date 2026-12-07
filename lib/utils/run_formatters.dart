import 'dart:math' as math;

String formatDuration(int totalSeconds) {
  final safe = math.max(0, totalSeconds);
  final hours = safe ~/ 3600;
  final minutes = (safe % 3600) ~/ 60;
  final seconds = safe % 60;

  String pad(int n) => n.toString().padLeft(2, '0');
  if (hours > 0) {
    return '${pad(hours)}:${pad(minutes)}:${pad(seconds)}';
  }
  return '${pad(minutes)}:${pad(seconds)}';
}

String formatPace(double distanceKm, int durationSec) {
  if (distanceKm < 0.02 || durationSec <= 0) {
    return "--'--\"";
  }
  final secPerKm = durationSec / distanceKm;
  if (secPerKm > 3600) {
    return "--'--\"";
  }
  final mins = (secPerKm ~/ 60);
  final secs = (secPerKm % 60).floor();
  return "$mins'${secs.toString().padLeft(2, '0')}\"";
}

int estimateCalories(double distanceKm) => (distanceKm * 62).round();

double haversineDistanceKm(
  double lat1,
  double lon1,
  double lat2,
  double lon2,
) {
  double toRad(double deg) => deg * math.pi / 180.0;
  const earthRadiusKm = 6371.0;
  final dLat = toRad(lat2 - lat1);
  final dLon = toRad(lon2 - lon1);
  final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(toRad(lat1)) *
          math.cos(toRad(lat2)) *
          math.sin(dLon / 2) *
          math.sin(dLon / 2);
  final c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  return earthRadiusKm * c;
}

const _weekdays = ['Sun', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat'];
const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String formatRunDate(String dateISO) {
  final dt = DateTime.tryParse(dateISO)?.toLocal() ?? DateTime.now();
  final dayName = _weekdays[dt.weekday % 7];
  final monthName = _months[dt.month - 1];
  return '$dayName, ${dt.day} $monthName';
}

String getDefaultRouteTitle() {
  final hour = DateTime.now().hour;
  if (hour < 11) return 'Morning Run';
  if (hour < 15) return 'Midday Run';
  if (hour < 18) return 'Afternoon Run';
  return 'Evening Run';
}
