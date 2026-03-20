import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';

class PaymentTransaction {
  final String transactionId;
  final String userId;
  final String routeId;
  final String routeNumber;
  final String fromStop;
  final String toStop;
  final double amount;
  final String currency;
  final String paymentMethod;
  final String ticketCode;
  final String status;
  final DateTime createdAt;

  PaymentTransaction({
    required this.transactionId,
    required this.userId,
    required this.routeId,
    required this.routeNumber,
    required this.fromStop,
    required this.toStop,
    required this.amount,
    this.currency = 'LKR',
    required this.paymentMethod,
    required this.ticketCode,
    this.status = 'success',
    required this.createdAt,
  });

  factory PaymentTransaction.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return PaymentTransaction(
      transactionId: doc.id,
      userId: data['userId'] ?? '',
      routeId: data['routeId'] ?? '',
      routeNumber: data['routeNumber'] ?? '',
      fromStop: data['fromStop'] ?? '',
      toStop: data['toStop'] ?? '',
      amount: (data['amount'] ?? 0).toDouble(),
      currency: data['currency'] ?? 'LKR',
      paymentMethod: data['paymentMethod'] ?? 'card',
      ticketCode: data['ticketCode'] ?? '',
      status: data['status'] ?? 'success',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'routeId': routeId,
      'routeNumber': routeNumber,
      'fromStop': fromStop,
      'toStop': toStop,
      'amount': amount,
      'currency': currency,
      'paymentMethod': paymentMethod,
      'ticketCode': ticketCode,
      'status': status,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}

class BusFeedback {
  final String feedbackId;
  final String userId;
  final String userEmail;
  final String routeId;
  final String routeNumber;
  final String? busId;
  final int rating;
  final int punctualityRating;
  final int cleanlinessRating;
  final int driverBehaviorRating;
  final int comfortRating;
  final String? comment;
  final List<String> categories;
  final DateTime createdAt;
  final bool isVerified;

  BusFeedback({
    required this.feedbackId,
    required this.userId,
    required this.userEmail,
    required this.routeId,
    required this.routeNumber,
    this.busId,
    required this.rating,
    this.punctualityRating = 3,
    this.cleanlinessRating = 3,
    this.driverBehaviorRating = 3,
    this.comfortRating = 3,
    this.comment,
    this.categories = const [],
    required this.createdAt,
    this.isVerified = false,
  });

  factory BusFeedback.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BusFeedback(
      feedbackId: doc.id,
      userId: data['userId'] ?? '',
      userEmail: data['userEmail'] ?? '',
      routeId: data['routeId'] ?? '',
      routeNumber: data['routeNumber'] ?? '',
      busId: data['busId'],
      rating: data['rating'] ?? 0,
      punctualityRating: data['punctualityRating'] ?? 3,
      cleanlinessRating: data['cleanlinessRating'] ?? 3,
      driverBehaviorRating: data['driverBehaviorRating'] ?? 3,
      comfortRating: data['comfortRating'] ?? 3,
      comment: data['comment'],
      categories: List<String>.from(data['categories'] ?? []),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isVerified: data['isVerified'] ?? false,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'userId': userId,
      'userEmail': userEmail,
      'routeId': routeId,
      'routeNumber': routeNumber,
      'busId': busId,
      'rating': rating,
      'punctualityRating': punctualityRating,
      'cleanlinessRating': cleanlinessRating,
      'driverBehaviorRating': driverBehaviorRating,
      'comfortRating': comfortRating,
      'comment': comment,
      'categories': categories,
      'createdAt': Timestamp.fromDate(createdAt),
      'isVerified': isVerified,
    };
  }
}

class BusTracking {
  final String busId;
  final String routeId;
  final String plateNumber;
  final LatLng currentLocation;
  final String currentStopId;
  final int currentStopSequence;
  final String nextStopId;
  final double speed;
  final int passengerCount;
  final int capacity;
  final DateTime lastUpdated;
  final bool isActive;
  final String? driverName;
  final String? conductorName;

  BusTracking({
    required this.busId,
    required this.routeId,
    required this.plateNumber,
    required this.currentLocation,
    required this.currentStopId,
    required this.currentStopSequence,
    required this.nextStopId,
    required this.speed,
    required this.passengerCount,
    required this.capacity,
    required this.lastUpdated,
    this.isActive = true,
    this.driverName,
    this.conductorName,
  });

  factory BusTracking.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return BusTracking(
      busId: doc.id,
      routeId: data['routeId'] ?? '',
      plateNumber: data['plateNumber'] ?? '',
      currentLocation: LatLng(
        (data['currentLat'] ?? 0.0).toDouble(),
        (data['currentLng'] ?? 0.0).toDouble(),
      ),
      currentStopId: data['currentStopId'] ?? '',
      currentStopSequence: data['currentStopSequence'] ?? 0,
      nextStopId: data['nextStopId'] ?? '',
      speed: (data['speed'] ?? 0).toDouble(),
      passengerCount: data['passengerCount'] ?? 0,
      capacity: data['capacity'] ?? 50,
      lastUpdated: (data['lastUpdated'] as Timestamp?)?.toDate() ?? DateTime.now(),
      isActive: data['isActive'] ?? true,
      driverName: data['driverName'],
      conductorName: data['conductorName'],
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'routeId': routeId,
      'plateNumber': plateNumber,
      'currentLat': currentLocation.latitude,
      'currentLng': currentLocation.longitude,
      'currentStopId': currentStopId,
      'currentStopSequence': currentStopSequence,
      'nextStopId': nextStopId,
      'speed': speed,
      'passengerCount': passengerCount,
      'capacity': capacity,
      'lastUpdated': Timestamp.fromDate(lastUpdated),
      'isActive': isActive,
      'driverName': driverName,
      'conductorName': conductorName,
    };
  }

  double get occupancyPercentage => (passengerCount / capacity) * 100;
  String get occupancyStatus {
    if (occupancyPercentage < 30) return 'Low';
    if (occupancyPercentage < 70) return 'Medium';
    return 'High';
  }
  bool get isMoving => speed > 5.0;
  bool get isDataStale =>
      DateTime.now().difference(lastUpdated).inMinutes > 5;
}

class RouteStop {
  final String stopId;
  final String stopName;
  final LatLng location;
  final int sequenceNumber;
  final double distanceFromOriginKm;
  final int estimatedMinutesFromOrigin;

  RouteStop({
    required this.stopId,
    required this.stopName,
    required this.location,
    required this.sequenceNumber,
    required this.distanceFromOriginKm,
    required this.estimatedMinutesFromOrigin,
  });

  factory RouteStop.fromMap(Map<String, dynamic> map) {
    return RouteStop(
      stopId: map['stopId'] ?? '',
      stopName: map['stopName'] ?? '',
      location: LatLng(
        (map['latitude'] ?? 0.0).toDouble(),
        (map['longitude'] ?? 0.0).toDouble(),
      ),
      sequenceNumber: map['sequenceNumber'] ?? 0,
      distanceFromOriginKm: (map['distanceFromOriginKm'] ?? 0).toDouble(),
      estimatedMinutesFromOrigin: map['estimatedMinutesFromOrigin'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'stopId': stopId,
      'stopName': stopName,
      'latitude': location.latitude,
      'longitude': location.longitude,
      'sequenceNumber': sequenceNumber,
      'distanceFromOriginKm': distanceFromOriginKm,
      'estimatedMinutesFromOrigin': estimatedMinutesFromOrigin,
    };
  }
}
