import 'package:latlong2/latlong.dart';

class BusRoute {
  final String routeNumber;
  final String routeName;
  final LatLng location;
  final String description;
  final String routeType;
  final List<String> stops;
  final double baseFare;
  final int frequencyMinutes;
  final String firstBusTime;
  final String lastBusTime;
  final double averageRating;
  final int totalRatings;

  const BusRoute({
    required this.routeNumber,
    required this.routeName,
    required this.location,
    required this.description,
    this.routeType = 'regular',
    this.stops = const [],
    this.baseFare = 40.0,
    this.frequencyMinutes = 15,
    this.firstBusTime = '05:00',
    this.lastBusTime = '22:00',
    this.averageRating = 0.0,
    this.totalRatings = 0,
  });
}
