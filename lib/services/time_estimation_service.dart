import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/database_models.dart';
import 'dart:math' show cos, sqrt, asin;

class TimeEstimationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const double _avgSpeedUrban = 25.0;
  static const double _avgSpeedHighway = 50.0;
  static const double _avgStopDwellTime = 2.0;

  double calculateDistance(double lat1, double lon1, double lat2, double lon2) {
    const p = 0.017453292519943295;
    final a = 0.5 - cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  Future<ArrivalEstimate> calculateArrivalTime({
    required String busId,
    required String routeId,
    required String targetStopId,
  }) async {
    try {
      final busDoc = await _firestore.collection('buses').doc(busId).get();
      if (!busDoc.exists) {
        throw Exception('Bus not found');
      }

      final bus = BusTracking.fromFirestore(busDoc);

      final routeDoc = await _firestore.collection('routes').doc(routeId).get();
      if (!routeDoc.exists) {
        throw Exception('Route not found');
      }

      final route = RouteSchedule.fromFirestore(routeDoc);

      final targetStop = route.stops.firstWhere(
        (stop) => stop.stopId == targetStopId,
        orElse: () => throw Exception('Stop not found on route'),
      );

      final currentStop = route.stops.firstWhere(
        (stop) => stop.sequenceNumber == bus.currentStopSequence,
        orElse: () => throw Exception('Current stop not found'),
      );

      if (bus.currentStopSequence > targetStop.sequenceNumber) {
        return ArrivalEstimate(
          estimatedArrivalTime: null,
          status: ArrivalStatus.passed,
          minutesUntilArrival: null,
          distanceToStop: null,
          stopsRemaining: 0,
          message: 'Bus has already passed this stop',
        );
      }

      if (bus.currentStopSequence == targetStop.sequenceNumber) {
        return ArrivalEstimate(
          estimatedArrivalTime: DateTime.now(),
          status: ArrivalStatus.atStop,
          minutesUntilArrival: 0,
          distanceToStop: 0,
          stopsRemaining: 0,
          message: 'Bus is currently at this stop',
        );
      }

      final distance = calculateDistance(
        bus.currentLocation.latitude,
        bus.currentLocation.longitude,
        targetStop.location.latitude,
        targetStop.location.longitude,
      );

      final stopsRemaining = targetStop.sequenceNumber - bus.currentStopSequence;

      double travelTimeMinutes;
      if (bus.speed > 5.0) {
        travelTimeMinutes = (distance / bus.speed) * 60;
      } else {
        travelTimeMinutes = (distance / _avgSpeedUrban) * 60;
      }

      final dwellTimeMinutes = (stopsRemaining - 1) * _avgStopDwellTime;

      final totalMinutes = (travelTimeMinutes + dwellTimeMinutes).ceil();

      final estimatedArrival = DateTime.now().add(
        Duration(minutes: totalMinutes),
      );

      return ArrivalEstimate(
        estimatedArrivalTime: estimatedArrival,
        status: ArrivalStatus.approaching,
        minutesUntilArrival: totalMinutes,
        distanceToStop: distance,
        stopsRemaining: stopsRemaining,
        message: _generateArrivalMessage(totalMinutes, stopsRemaining),
        busSpeed: bus.speed,
        busOccupancy: bus.occupancyPercentage,
      );
    } catch (e) {
      throw Exception('Error calculating arrival time: $e');
    }
  }

  Future<DepartureEstimate> calculateDepartureTime({
    required String routeId,
    required String stopId,
  }) async {
    try {
      final routeDoc = await _firestore.collection('routes').doc(routeId).get();
      if (!routeDoc.exists) {
        throw Exception('Route not found');
      }

      final route = RouteSchedule.fromFirestore(routeDoc);

      final stop = route.stops.firstWhere(
        (s) => s.stopId == stopId,
        orElse: () => throw Exception('Stop not found'),
      );

      final now = DateTime.now();
      final currentMinutes = now.hour * 60 + now.minute;

      final firstBusParts = route.firstBusTime.split(':');
      final firstBusMinutes = int.parse(firstBusParts[0]) * 60 + int.parse(firstBusParts[1]);

      final lastBusParts = route.lastBusTime.split(':');
      final lastBusMinutes = int.parse(lastBusParts[0]) * 60 + int.parse(lastBusParts[1]);

      if (currentMinutes < firstBusMinutes) {
        final minutesUntil = firstBusMinutes - currentMinutes;
        return DepartureEstimate(
          nextDepartureTime: _minutesToTime(firstBusMinutes),
          minutesUntilDeparture: minutesUntil,
          isOperating: false,
          message: 'Service starts at ${route.firstBusTime}',
        );
      } else if (currentMinutes > lastBusMinutes) {
        return DepartureEstimate(
          nextDepartureTime: null,
          minutesUntilDeparture: null,
          isOperating: false,
          message: 'Service ended at ${route.lastBusTime}',
        );
      } else {
        final timeToStop = stop.estimatedMinutesFromOrigin;

        int nextDepartureMinutes = firstBusMinutes + timeToStop;
        while (nextDepartureMinutes < currentMinutes) {
          nextDepartureMinutes += route.frequencyMinutes;
        }

        final minutesUntil = nextDepartureMinutes - currentMinutes;

        return DepartureEstimate(
          nextDepartureTime: _minutesToTime(nextDepartureMinutes),
          minutesUntilDeparture: minutesUntil,
          isOperating: true,
          message: 'Next bus in $minutesUntil minutes',
          frequency: route.frequencyMinutes,
        );
      }
    } catch (e) {
      throw Exception('Error calculating departure time: $e');
    }
  }

  Future<List<BusArrivalInfo>> getAllBusETAs({
    required String routeId,
    required String stopId,
  }) async {
    try {
      final busesSnapshot = await _firestore
          .collection('buses')
          .where('routeId', isEqualTo: routeId)
          .where('isActive', isEqualTo: true)
          .get();

      final List<BusArrivalInfo> busArrivals = [];

      for (final busDoc in busesSnapshot.docs) {
        try {
          final bus = BusTracking.fromFirestore(busDoc);
          final estimate = await calculateArrivalTime(
            busId: bus.busId,
            routeId: routeId,
            targetStopId: stopId,
          );

          busArrivals.add(BusArrivalInfo(
            bus: bus,
            estimate: estimate,
          ));
        } catch (e) {
          continue;
        }
      }

      busArrivals.sort((a, b) {
        if (a.estimate.minutesUntilArrival == null) return 1;
        if (b.estimate.minutesUntilArrival == null) return -1;
        return a.estimate.minutesUntilArrival!.compareTo(b.estimate.minutesUntilArrival!);
      });

      return busArrivals;
    } catch (e) {
      throw Exception('Error getting bus ETAs: $e');
    }
  }

  String _generateArrivalMessage(int minutes, int stops) {
    if (minutes <= 2) {
      return 'Arriving now!';
    } else if (minutes <= 5) {
      return 'Arriving very soon';
    } else if (minutes <= 10) {
      return 'Arriving in about $minutes minutes';
    } else {
      return 'Arriving in $minutes minutes ($stops stops away)';
    }
  }

  DateTime _minutesToTime(int minutes) {
    final now = DateTime.now();
    final hours = minutes ~/ 60;
    final mins = minutes % 60;
    return DateTime(now.year, now.month, now.day, hours, mins);
  }

  Stream<ArrivalEstimate> streamArrivalUpdates({
    required String busId,
    required String routeId,
    required String targetStopId,
  }) {
    return _firestore.collection('buses').doc(busId).snapshots().asyncMap(
      (busDoc) async {
        if (!busDoc.exists) {
          throw Exception('Bus not found');
        }

        return await calculateArrivalTime(
          busId: busId,
          routeId: routeId,
          targetStopId: targetStopId,
        );
      },
    );
  }
}

enum ArrivalStatus {
  approaching,
  atStop,
  passed,
  unknown,
}

class ArrivalEstimate {
  final DateTime? estimatedArrivalTime;
  final ArrivalStatus status;
  final int? minutesUntilArrival;
  final double? distanceToStop;
  final int stopsRemaining;
  final String message;
  final double? busSpeed;
  final double? busOccupancy;

  ArrivalEstimate({
    required this.estimatedArrivalTime,
    required this.status,
    required this.minutesUntilArrival,
    required this.distanceToStop,
    required this.stopsRemaining,
    required this.message,
    this.busSpeed,
    this.busOccupancy,
  });

  String get formattedArrivalTime {
    if (estimatedArrivalTime == null) return '--:--';
    final time = estimatedArrivalTime!;
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class DepartureEstimate {
  final DateTime? nextDepartureTime;
  final int? minutesUntilDeparture;
  final bool isOperating;
  final String message;
  final int? frequency;

  DepartureEstimate({
    required this.nextDepartureTime,
    required this.minutesUntilDeparture,
    required this.isOperating,
    required this.message,
    this.frequency,
  });

  String get formattedDepartureTime {
    if (nextDepartureTime == null) return '--:--';
    final time = nextDepartureTime!;
    return '${time.hour.toString().padLeft(2, '0')}:${time.minute.toString().padLeft(2, '0')}';
  }
}

class BusArrivalInfo {
  final BusTracking bus;
  final ArrivalEstimate estimate;

  BusArrivalInfo({
    required this.bus,
    required this.estimate,
  });
}
