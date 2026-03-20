import 'package:latlong2/latlong.dart';

class Bus {
  final String busId;
  final String routeNumber;
  final String plateNumber;
  final LatLng currentLocation;
  final bool isActive;
  final int passengerCount;
  final int capacity;
  final double speed;
  final DateTime lastUpdated;

  Bus({
    required this.busId,
    required this.routeNumber,
    required this.plateNumber,
    required this.currentLocation,
    this.isActive = true,
    this.passengerCount = 0,
    this.capacity = 50,
    this.speed = 0.0,
    required this.lastUpdated,
  });

  double get occupancyPercentage {
    if (capacity == 0) return 0;
    return (passengerCount / capacity) * 100;
  }

  String get occupancyStatus {
    final percentage = occupancyPercentage;
    if (percentage < 30) return 'Low';
    if (percentage < 70) return 'Medium';
    return 'High';
  }

  bool get isMoving => speed > 5.0;
}
