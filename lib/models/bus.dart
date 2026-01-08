import 'package:latlong2/latlong.dart';

class Bus {
  String id;
  String routeId;
  LatLng position;

  Bus({required this.id, required this.routeId, required this.position});
}
