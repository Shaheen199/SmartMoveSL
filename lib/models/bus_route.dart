import 'package:latlong2/latlong.dart';

class BusRoute {
  final String id;
  final String name;
  final List<LatLng> stops;

  BusRoute({required this.id, required this.name, required this.stops});
}
