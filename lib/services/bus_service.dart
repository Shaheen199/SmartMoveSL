import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import '../models/bus_route.dart';
import '../models/database_models.dart';

class BusService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  static const Map<String, LatLng> _kStopCoords = {
    'fort station':       LatLng(6.9344, 79.8428),
    'colombo fort':       LatLng(6.9344, 79.8428),
    'fort':               LatLng(6.9344, 79.8428),
    'pettah':             LatLng(6.9394, 79.8547),
    'maradana':           LatLng(6.9291, 79.8606),
    'kotahena':           LatLng(6.9481, 79.8578),
    'mattakkuliya':       LatLng(6.9611, 79.8636),
    'borella':            LatLng(6.9137, 79.8798),
    'town hall':          LatLng(6.9085, 79.8678),
    'narahenpita':        LatLng(6.9002, 79.8745),
    'kirulapone':         LatLng(6.8832, 79.8832),
    'thimbirigasyaya':    LatLng(6.8920, 79.8750),
    'bambalapitiya':      LatLng(6.8925, 79.8563),
    'wellawatte':         LatLng(6.8774, 79.8585),
    'wellampitiya':       LatLng(6.9297, 79.8811),
    'kollupitiya':        LatLng(6.9014, 79.8503),
    'kollupitya':         LatLng(6.9014, 79.8503),
    'soysapura':          LatLng(6.7800, 79.8830),

    'dehiwala':           LatLng(6.8517, 79.8650),
    'mount lavinia':      LatLng(6.8387, 79.8631),
    'mt. lavinia':        LatLng(6.8387, 79.8631),
    'ratmalana':          LatLng(6.8218, 79.8819),
    'moratuwa':           LatLng(6.7731, 79.8816),
    'panadura':           LatLng(6.7132, 79.9026),
    'wadduwa':            LatLng(6.6994, 79.9238),
    'kalutara':           LatLng(6.5854, 79.9607),
    'galle':              LatLng(6.0535, 80.2210),
    'matara':             LatLng(5.9549, 80.5550),
    'dikwella':           LatLng(5.9703, 80.3742),
    'tangalle':           LatLng(6.0221, 80.7957),
    'hambantota':         LatLng(6.1241, 81.1185),
    'kataragama':         LatLng(6.4139, 81.3369),
    'ambalangoda':        LatLng(6.2352, 80.0538),

    'nugegoda':           LatLng(6.8649, 79.8997),
    'maharagama':         LatLng(6.8481, 79.9267),
    'homagama':           LatLng(6.8442, 80.0024),
    'kottawa':            LatLng(6.8411, 80.0205),
    'rajagiriya':         LatLng(6.9065, 79.8915),
    'battaramulla':       LatLng(6.9000, 79.9167),
    'malabe':             LatLng(6.9065, 79.9520),
    'kaduwela':           LatLng(6.9331, 79.9839),
    'mattegoda':          LatLng(6.8780, 79.9980),
    'athurugiriya':       LatLng(6.8945, 79.9760),
    'angoda':             LatLng(6.9205, 79.9368),
    'padukka':            LatLng(6.8313, 80.0875),
    'avissawella':        LatLng(6.9536, 80.2128),
    'hanwella':           LatLng(6.9057, 80.0834),
    'piliyandala':        LatLng(6.8009, 79.9208),
    'boralesgamuwa':      LatLng(6.8301, 79.9101),
    'kohuwala':           LatLng(6.8489, 79.9008),
    'nugegoda junction':  LatLng(6.8665, 79.8991),
    'paget road':         LatLng(6.8810, 79.9180),

    'kelaniya':           LatLng(6.9547, 79.9214),
    'wattala':            LatLng(6.9889, 79.8907),
    'hendala':            LatLng(6.9792, 79.8866),
    'ja-ela':             LatLng(7.0743, 79.8913),
    'negombo':            LatLng(7.2008, 79.8736),
    'chillaw':            LatLng(7.5753, 79.7947),
    'minuwangoda':        LatLng(7.1696, 79.9473),
    'giriulla':           LatLng(7.3269, 80.1267),

    'kandy':              LatLng(7.2906, 80.6337),
    'peradeniya':         LatLng(7.2683, 80.5967),
    'kadawatha':          LatLng(7.0003, 79.9564),
    'warakapola':         LatLng(7.2558, 80.2028),
    'kegalle':            LatLng(7.2513, 80.3464),
    'mawanella':          LatLng(7.2531, 80.4533),
    'kadugannawa':        LatLng(7.2714, 80.5397),
    'gampola':            LatLng(7.1629, 80.5742),
    'nawalapitiya':       LatLng(7.0551, 80.5329),
    'hatton':             LatLng(6.8946, 80.5990),
    'nuwara eliya':       LatLng(6.9497, 80.7891),
    'dambulla':           LatLng(7.8731, 80.6517),
    'kurunegala':         LatLng(7.4863, 80.3647),
    'narammala':          LatLng(7.4239, 80.2378),
    'polgahawela':        LatLng(7.3348, 80.3022),
    'maho':               LatLng(7.9072, 80.2989),
    'anuradhapura':       LatLng(8.3114, 80.4037),
    'dambula':            LatLng(7.8731, 80.6517),
    'kekirawa':           LatLng(8.0273, 80.5891),
    'galenbindunuwewa':   LatLng(8.2189, 80.4508),

    'jaffna':             LatLng(9.6615, 80.0255),
    'vavuniya':           LatLng(8.7514, 80.4978),
    'mannar':             LatLng(8.9818, 79.9022),

    'trincomalee':        LatLng(8.5874, 81.2152),
    'habarana':           LatLng(8.0490, 80.7497),
    'kaduruwela':         LatLng(7.6932, 81.7023),
    'ampara':             LatLng(7.2994, 81.6721),
    'monaragala':         LatLng(6.8728, 81.3496),
    'badulla':            LatLng(6.9895, 81.0557),
    'mahiyanganaya':      LatLng(7.3272, 81.0002),
    'bibile':             LatLng(6.9135, 81.2156),
    'balangoda':          LatLng(6.6491, 80.6956),
    'ratnapura':          LatLng(6.6828, 80.4002),
    'pelmadulla':         LatLng(6.6475, 80.5235),
    'embilipitiya':       LatLng(6.3467, 80.8469),
    'digana':             LatLng(7.2972, 80.7312),
    'kundusale':          LatLng(7.2988, 80.7500),
    'panadura junction':  LatLng(6.7150, 79.9040),
    'panadura town':      LatLng(6.7132, 79.9026),

    'nugegoda town':      LatLng(6.8649, 79.8997),

    'avissawella town':   LatLng(6.9536, 80.2128),
    'kitulgala':          LatLng(6.9896, 80.4127),
    'colombo':            LatLng(6.9271, 79.8612),
    'central bus stand':  LatLng(6.9394, 79.8547),

    'kiribathgoda':       LatLng(6.9797, 79.9499),
    'peliyagoda':         LatLng(6.9709, 79.8986),
    'grandpass':          LatLng(6.9463, 79.8672),
    'mutwal':             LatLng(6.9559, 79.8551),
    'dematagoda':         LatLng(6.9323, 79.8872),
  };

  static final List<BusRoute> _allRoutes = [

    BusRoute(
      routeNumber: '1',
      routeName: 'Colombo - Kandy',
      location: const LatLng(7.2906, 80.6337),
      description: 'Main inter-provincial route via A1 highway',
      routeType: 'express',
      baseFare: 380.0,
      frequencyMinutes: 30,
      firstBusTime: '05:00',
      lastBusTime: '20:00',
      stops: ['Pettah','Kadawatha','Warakapola','Kegalle','Mawanella','Kadugannawa','Kandy'],
    ),

    BusRoute(
      routeNumber: '2',
      routeName: 'Colombo - Matara',
      location: const LatLng(5.9549, 80.5550),
      description: 'Coastal southern highway via Galle and Ambalangoda',
      routeType: 'express',
      baseFare: 520.0,
      frequencyMinutes: 45,
      firstBusTime: '05:00',
      lastBusTime: '18:00',
      stops: ['Pettah','Dehiwala','Panadura','Ambalangoda','Galle','Dikwella','Matara'],
    ),

    BusRoute(
      routeNumber: '3',
      routeName: 'Colombo - Embilipitiya',
      location: const LatLng(6.3467, 80.8469),
      description: 'Southern route via Ratnapura and Pelmadulla',
      routeType: 'express',
      baseFare: 620.0,
      frequencyMinutes: 60,
      firstBusTime: '05:30',
      lastBusTime: '17:00',
      stops: ['Pettah','Nugegoda','Ratnapura','Pelmadulla','Embilipitiya'],
    ),

    BusRoute(
      routeNumber: '4',
      routeName: 'Colombo - Mannar',
      location: const LatLng(8.9818, 79.9022),
      description: 'Northern route via Negombo and Chilaw',
      routeType: 'express',
      baseFare: 950.0,
      frequencyMinutes: 90,
      firstBusTime: '05:30',
      lastBusTime: '15:00',
      stops: ['Pettah','Negombo','Chillaw','Anuradhapura','Mannar'],
    ),

    BusRoute(
      routeNumber: '5',
      routeName: 'Colombo - Kurunegala',
      location: const LatLng(7.4863, 80.3647),
      description: 'Via Giriulla and Narammala',
      routeType: 'express',
      baseFare: 300.0,
      frequencyMinutes: 30,
      firstBusTime: '05:00',
      lastBusTime: '21:00',
      stops: ['Pettah','Kadawatha','Giriulla','Narammala','Kurunegala'],
    ),

    BusRoute(
      routeNumber: '6',
      routeName: 'Colombo - Kurunegala (Alt)',
      location: const LatLng(7.4863, 80.3647),
      description: 'Via Minuwangoda alternate road',
      routeType: 'express',
      baseFare: 300.0,
      frequencyMinutes: 35,
      firstBusTime: '05:30',
      lastBusTime: '20:00',
      stops: ['Pettah','Wattala','Minuwangoda','Polgahawela','Kurunegala'],
    ),

    BusRoute(
      routeNumber: '8',
      routeName: 'Colombo - Matale',
      location: const LatLng(7.4683, 80.6234),
      description: 'Via Kandy and Akurana',
      routeType: 'express',
      baseFare: 420.0,
      frequencyMinutes: 45,
      firstBusTime: '05:00',
      lastBusTime: '19:00',
      stops: ['Pettah','Kadawatha','Kegalle','Kandy','Dambulla'],
    ),

    BusRoute(
      routeNumber: '9',
      routeName: 'Colombo - Digana',
      location: const LatLng(7.2972, 80.7312),
      description: 'Via Kandy and Kundusale',
      routeType: 'express',
      baseFare: 390.0,
      frequencyMinutes: 45,
      firstBusTime: '05:30',
      lastBusTime: '18:00',
      stops: ['Pettah','Kegalle','Kandy','Kundusale','Digana'],
    ),

    BusRoute(
      routeNumber: '11',
      routeName: 'Matara - Embilipitiya',
      location: const LatLng(6.3467, 80.8469),
      description: 'Via Dikwella and Tangalle',
      routeType: 'regular',
      baseFare: 360.0,
      frequencyMinutes: 60,
      firstBusTime: '06:00',
      lastBusTime: '17:00',
      stops: ['Matara','Dikwella','Tangalle','Hambantota','Embilipitiya'],
    ),

    BusRoute(
      routeNumber: '15',
      routeName: 'Colombo - Anuradhapura',
      location: const LatLng(8.3114, 80.4037),
      description: 'Via Kurunegala and Dambulla',
      routeType: 'express',
      baseFare: 680.0,
      frequencyMinutes: 60,
      firstBusTime: '05:00',
      lastBusTime: '17:00',
      stops: ['Pettah','Kadawatha','Kurunegala','Dambulla','Galenbindunuwewa','Anuradhapura'],
    ),

    BusRoute(
      routeNumber: '17',
      routeName: 'Panadura - Kandy',
      location: const LatLng(7.2906, 80.6337),
      description: 'Via Nugegoda and Kaduwela',
      routeType: 'express',
      baseFare: 400.0,
      frequencyMinutes: 45,
      firstBusTime: '05:30',
      lastBusTime: '18:00',
      stops: ['Panadura','Moratuwa','Nugegoda','Maharagama','Kaduwela','Kandy'],
    ),

    BusRoute(
      routeNumber: '18',
      routeName: 'Colombo - Hatton',
      location: const LatLng(6.8946, 80.5990),
      description: 'Via Avissawella and Kitulgala',
      routeType: 'express',
      baseFare: 460.0,
      frequencyMinutes: 60,
      firstBusTime: '05:30',
      lastBusTime: '16:00',
      stops: ['Pettah','Avissawella','Kitulgala','Hatton'],
    ),

    BusRoute(
      routeNumber: '21',
      routeName: 'Colombo - Badulla',
      location: const LatLng(6.9895, 81.0557),
      description: 'Via Ratnapura and Balangoda',
      routeType: 'express',
      baseFare: 820.0,
      frequencyMinutes: 90,
      firstBusTime: '05:00',
      lastBusTime: '14:00',
      stops: ['Pettah','Ratnapura','Balangoda','Badulla'],
    ),

    BusRoute(
      routeNumber: '22',
      routeName: 'Kandy - Ampara',
      location: const LatLng(7.2994, 81.6721),
      description: 'Via Mahiyanganaya',
      routeType: 'express',
      baseFare: 530.0,
      frequencyMinutes: 90,
      firstBusTime: '06:00',
      lastBusTime: '15:00',
      stops: ['Kandy','Mahiyanganaya','Ampara'],
    ),

    BusRoute(
      routeNumber: '32',
      routeName: 'Colombo - Kataragama',
      location: const LatLng(6.4139, 81.3369),
      description: 'Via Galle, Matara and Tangalle',
      routeType: 'express',
      baseFare: 850.0,
      frequencyMinutes: 120,
      firstBusTime: '05:00',
      lastBusTime: '13:00',
      stops: ['Pettah','Galle','Matara','Tangalle','Hambantota','Kataragama'],
    ),

    BusRoute(
      routeNumber: '42',
      routeName: 'Kandy - Anuradhapura',
      location: const LatLng(8.3114, 80.4037),
      description: 'Via Dambulla and Kekirawa',
      routeType: 'express',
      baseFare: 430.0,
      frequencyMinutes: 60,
      firstBusTime: '06:00',
      lastBusTime: '17:00',
      stops: ['Kandy','Dambulla','Kekirawa','Anuradhapura'],
    ),

    BusRoute(
      routeNumber: '43',
      routeName: 'Colombo - Anuradhapura (North)',
      location: const LatLng(8.3114, 80.4037),
      description: 'Via Negombo and Chilaw',
      routeType: 'express',
      baseFare: 720.0,
      frequencyMinutes: 90,
      firstBusTime: '05:30',
      lastBusTime: '16:00',
      stops: ['Pettah','Negombo','Chillaw','Maho','Anuradhapura'],
    ),

    BusRoute(
      routeNumber: '45',
      routeName: 'Kandy - Trincomalee',
      location: const LatLng(8.5874, 81.2152),
      description: 'Via Matale and Dambulla',
      routeType: 'express',
      baseFare: 590.0,
      frequencyMinutes: 90,
      firstBusTime: '06:00',
      lastBusTime: '14:00',
      stops: ['Kandy','Dambulla','Habarana','Trincomalee'],
    ),

    BusRoute(
      routeNumber: '48',
      routeName: 'Colombo - Kaduruwela',
      location: const LatLng(7.6932, 81.7023),
      description: 'Via Kurunegala and Dambulla',
      routeType: 'express',
      baseFare: 750.0,
      frequencyMinutes: 90,
      firstBusTime: '05:30',
      lastBusTime: '15:00',
      stops: ['Pettah','Kurunegala','Dambulla','Habarana','Kaduruwela'],
    ),

    BusRoute(
      routeNumber: '49',
      routeName: 'Colombo - Trincomalee',
      location: const LatLng(8.5874, 81.2152),
      description: 'Via Kurunegala and Dambulla',
      routeType: 'express',
      baseFare: 790.0,
      frequencyMinutes: 120,
      firstBusTime: '05:30',
      lastBusTime: '14:00',
      stops: ['Pettah','Kurunegala','Dambulla','Habarana','Trincomalee'],
    ),

    BusRoute(
      routeNumber: '57',
      routeName: 'Colombo - Anuradhapura (Gal)',
      location: const LatLng(8.3114, 80.4037),
      description: 'Via Kurunegala and Galgamuwa',
      routeType: 'express',
      baseFare: 650.0,
      frequencyMinutes: 90,
      firstBusTime: '05:30',
      lastBusTime: '16:00',
      stops: ['Pettah','Kurunegala','Dambulla','Anuradhapura'],
    ),

    BusRoute(
      routeNumber: '60',
      routeName: 'Colombo - Monaragala',
      location: const LatLng(6.8728, 81.3496),
      description: 'Via Ratnapura and Pelmadulla',
      routeType: 'express',
      baseFare: 810.0,
      frequencyMinutes: 90,
      firstBusTime: '05:30',
      lastBusTime: '14:00',
      stops: ['Pettah','Ratnapura','Pelmadulla','Bibile','Monaragala'],
    ),

    BusRoute(
      routeNumber: '69',
      routeName: 'Kandy - Maharagama',
      location: const LatLng(6.8481, 79.9267),
      description: 'Via Mawanella and Kegalle',
      routeType: 'regular',
      baseFare: 320.0,
      frequencyMinutes: 45,
      firstBusTime: '05:30',
      lastBusTime: '20:00',
      stops: ['Kandy','Mawanella','Kegalle','Kaduwela','Maharagama'],
    ),

    BusRoute(
      routeNumber: '79',
      routeName: 'Colombo - Nuwara Eliya',
      location: const LatLng(6.9497, 80.7891),
      description: 'Via Avissawella and Hatton',
      routeType: 'express',
      baseFare: 620.0,
      frequencyMinutes: 60,
      firstBusTime: '05:30',
      lastBusTime: '16:00',
      stops: ['Pettah','Avissawella','Hatton','Nuwara Eliya'],
    ),

    BusRoute(
      routeNumber: '87',
      routeName: 'Colombo - Jaffna',
      location: const LatLng(9.6615, 80.0255),
      description: 'Via Anuradhapura and Vavuniya',
      routeType: 'express',
      baseFare: 1400.0,
      frequencyMinutes: 120,
      firstBusTime: '05:00',
      lastBusTime: '13:00',
      stops: ['Pettah','Kurunegala','Anuradhapura','Vavuniya','Jaffna'],
    ),

    BusRoute(
      routeNumber: '98',
      routeName: 'Colombo - Ampara',
      location: const LatLng(7.2994, 81.6721),
      description: 'Via Ratnapura and Monaragala',
      routeType: 'express',
      baseFare: 1050.0,
      frequencyMinutes: 120,
      firstBusTime: '05:00',
      lastBusTime: '13:00',
      stops: ['Pettah','Ratnapura','Monaragala','Ampara'],
    ),

    BusRoute(
      routeNumber: '99',
      routeName: 'Colombo - Badulla (Alt)',
      location: const LatLng(6.9895, 81.0557),
      description: 'Via Ratnapura and Balangoda',
      routeType: 'express',
      baseFare: 820.0,
      frequencyMinutes: 90,
      firstBusTime: '05:00',
      lastBusTime: '14:00',
      stops: ['Pettah','Ratnapura','Balangoda','Badulla'],
    ),

    BusRoute(
      routeNumber: '100',
      routeName: 'Panadura - Pettah',
      location: const LatLng(6.8000, 79.8900),
      description: 'Via Moratuwa and Ratmalana',
      routeType: 'regular',
      baseFare: 145.0,
      frequencyMinutes: 10,
      firstBusTime: '05:00',
      lastBusTime: '22:00',
      stops: ['Panadura','Moratuwa','Ratmalana','Dehiwala','Mount Lavinia','Wellawatte','Bambalapitiya','Pettah'],
    ),

    BusRoute(
      routeNumber: '101',
      routeName: 'Moratuwa - Pettah',
      location: const LatLng(6.8200, 79.8650),
      description: 'Via Dehiwala and Wellawatte',
      routeType: 'regular',
      baseFare: 100.0,
      frequencyMinutes: 8,
      firstBusTime: '05:00',
      lastBusTime: '22:30',
      stops: ['Moratuwa','Ratmalana','Dehiwala','Wellawatte','Bambalapitiya','Pettah'],
    ),

    BusRoute(
      routeNumber: '102',
      routeName: 'Moratuwa - Kotahena',
      location: const LatLng(6.8700, 79.8700),
      description: 'Via Mt. Lavinia and Dehiwala',
      routeType: 'regular',
      baseFare: 115.0,
      frequencyMinutes: 12,
      firstBusTime: '05:15',
      lastBusTime: '22:00',
      stops: ['Moratuwa','Mount Lavinia','Dehiwala','Wellawatte','Bambalapitiya','Borella','Kotahena'],
    ),

    BusRoute(
      routeNumber: '103',
      routeName: 'Narahenpita - Fort',
      location: const LatLng(6.9200, 79.8600),
      description: 'Via Borella and Town Hall',
      routeType: 'regular',
      baseFare: 55.0,
      frequencyMinutes: 6,
      firstBusTime: '05:00',
      lastBusTime: '23:00',
      stops: ['Narahenpita','Town Hall','Borella','Maradana','Fort'],
    ),

    BusRoute(
      routeNumber: '120',
      routeName: 'Piliyandala - Pettah',
      location: const LatLng(6.8100, 79.9000),
      description: 'Via Boralesgamuwa and Nugegoda',
      routeType: 'regular',
      baseFare: 105.0,
      frequencyMinutes: 10,
      firstBusTime: '05:00',
      lastBusTime: '22:00',
      stops: ['Piliyandala','Boralesgamuwa','Nugegoda','Borella','Maradana','Pettah'],
    ),

    BusRoute(
      routeNumber: '122',
      routeName: 'Avissawella - Pettah',
      location: const LatLng(6.9200, 79.9500),
      description: 'Via Maharagama and Kottawa',
      routeType: 'regular',
      baseFare: 230.0,
      frequencyMinutes: 20,
      firstBusTime: '05:00',
      lastBusTime: '21:00',
      stops: ['Avissawella','Hanwella','Kottawa','Maharagama','Nugegoda','Borella','Pettah'],
    ),

    BusRoute(
      routeNumber: '125',
      routeName: 'Padukka - Pettah',
      location: const LatLng(6.8600, 79.9400),
      description: 'Via Maharagama and Kottawa',
      routeType: 'regular',
      baseFare: 170.0,
      frequencyMinutes: 15,
      firstBusTime: '05:15',
      lastBusTime: '21:30',
      stops: ['Padukka','Kottawa','Maharagama','Nugegoda','Borella','Pettah'],
    ),

    BusRoute(
      routeNumber: '135',
      routeName: 'Kohuwala - Kelaniya',
      location: const LatLng(6.8900, 79.9100),
      description: 'Via Nugegoda and Borella',
      routeType: 'regular',
      baseFare: 105.0,
      frequencyMinutes: 12,
      firstBusTime: '05:30',
      lastBusTime: '21:00',
      stops: ['Kohuwala','Nugegoda','Borella','Maradana','Grandpass','Kelaniya'],
    ),

    BusRoute(
      routeNumber: '138',
      routeName: 'Homagama - Pettah',
      location: const LatLng(6.8700, 79.9500),
      description: 'Via Maharagama and Nugegoda',
      routeType: 'regular',
      baseFare: 130.0,
      frequencyMinutes: 8,
      firstBusTime: '05:00',
      lastBusTime: '22:30',
      stops: ['Homagama','Kottawa','Maharagama','Nugegoda','Borella','Maradana','Pettah'],
    ),

    BusRoute(
      routeNumber: '138/2',
      routeName: 'Mattegoda - Pettah',
      location: const LatLng(6.8780, 79.9980),
      description: 'Via Kottawa and Maharagama',
      routeType: 'regular',
      baseFare: 145.0,
      frequencyMinutes: 15,
      firstBusTime: '05:30',
      lastBusTime: '21:30',
      stops: ['Mattegoda','Kottawa','Maharagama','Nugegoda','Borella','Maradana','Pettah'],
    ),

    BusRoute(
      routeNumber: '140',
      routeName: 'Kollupitiya - Wellampitiya',
      location: const LatLng(6.9150, 79.8700),
      description: 'Via Town Hall and Borella',
      routeType: 'regular',
      baseFare: 85.0,
      frequencyMinutes: 8,
      firstBusTime: '05:00',
      lastBusTime: '22:30',
      stops: ['Kollupitiya','Town Hall','Borella','Maradana','Wellampitiya'],
    ),

    BusRoute(
      routeNumber: '141',
      routeName: 'Wellawatte - Narahenpita',
      location: const LatLng(6.8900, 79.8700),
      description: 'Via Kirulapone and Thimbirigasyaya',
      routeType: 'regular',
      baseFare: 45.0,
      frequencyMinutes: 6,
      firstBusTime: '05:00',
      lastBusTime: '23:00',
      stops: ['Wellawatte','Kirulapone','Thimbirigasyaya','Narahenpita'],
    ),

    BusRoute(
      routeNumber: '143',
      routeName: 'Hanwella - Pettah',
      location: const LatLng(6.9200, 79.9400),
      description: 'Via Kaduwela and Wellampitiya',
      routeType: 'regular',
      baseFare: 155.0,
      frequencyMinutes: 15,
      firstBusTime: '05:00',
      lastBusTime: '21:30',
      stops: ['Hanwella','Kaduwela','Malabe','Battaramulla','Wellampitiya','Maradana','Pettah'],
    ),

    BusRoute(
      routeNumber: '144',
      routeName: 'Rajagiriya - Fort',
      location: const LatLng(6.9100, 79.8700),
      description: 'Via Borella and Maradana',
      routeType: 'regular',
      baseFare: 65.0,
      frequencyMinutes: 8,
      firstBusTime: '05:00',
      lastBusTime: '23:00',
      stops: ['Rajagiriya','Borella','Maradana','Fort'],
    ),

    BusRoute(
      routeNumber: '154',
      routeName: 'Mt. Lavinia - Angoda',
      location: const LatLng(6.8700, 79.9100),
      description: 'Via Bambalapitiya and Borella',
      routeType: 'regular',
      baseFare: 135.0,
      frequencyMinutes: 12,
      firstBusTime: '05:15',
      lastBusTime: '22:00',
      stops: ['Mount Lavinia','Dehiwala','Bambalapitiya','Borella','Battaramulla','Angoda'],
    ),

    BusRoute(
      routeNumber: '155',
      routeName: 'Soysapura - Mattakkuliya',
      location: const LatLng(6.8700, 79.9000),
      description: 'Via Ratmalana and Galle Road',
      routeType: 'regular',
      baseFare: 155.0,
      frequencyMinutes: 15,
      firstBusTime: '05:00',
      lastBusTime: '21:30',
      stops: ['Soysapura','Ratmalana','Dehiwala','Bambalapitiya','Pettah','Mattakkuliya'],
    ),

    BusRoute(
      routeNumber: '163',
      routeName: 'Dehiwala - Battaramulla',
      location: const LatLng(6.8700, 79.9100),
      description: 'Via Nugegoda and Paget Road',
      routeType: 'regular',
      baseFare: 105.0,
      frequencyMinutes: 12,
      firstBusTime: '05:15',
      lastBusTime: '22:00',
      stops: ['Dehiwala','Nugegoda','Paget Road','Battaramulla'],
    ),

    BusRoute(
      routeNumber: '168',
      routeName: 'Nugegoda - Kotahena',
      location: const LatLng(6.9100, 79.8700),
      description: 'Via Kohuwala and Bambalapitiya',
      routeType: 'regular',
      baseFare: 105.0,
      frequencyMinutes: 10,
      firstBusTime: '05:00',
      lastBusTime: '22:30',
      stops: ['Nugegoda','Kohuwala','Bambalapitiya','Borella','Maradana','Kotahena'],
    ),

    BusRoute(
      routeNumber: '170',
      routeName: 'Athurugiriya - Pettah',
      location: const LatLng(6.9100, 79.9400),
      description: 'Via Malabe and Battaramulla',
      routeType: 'regular',
      baseFare: 145.0,
      frequencyMinutes: 15,
      firstBusTime: '05:00',
      lastBusTime: '22:00',
      stops: ['Athurugiriya','Malabe','Battaramulla','Rajagiriya','Borella','Maradana','Pettah'],
    ),

    BusRoute(
      routeNumber: '177',
      routeName: 'Kaduwela - Kollupitiya',
      location: const LatLng(6.9100, 79.8800),
      description: 'Via Malabe and Battaramulla',
      routeType: 'regular',
      baseFare: 145.0,
      frequencyMinutes: 10,
      firstBusTime: '05:00',
      lastBusTime: '22:30',
      stops: ['Kaduwela','Malabe','Battaramulla','Borella','Town Hall','Kollupitiya'],
    ),
  ];

  List<BusRoute> getAllRoutes() => List.unmodifiable(_allRoutes);

  List<BusRoute> searchRoutes(String query) {
    if (query.isEmpty) return getAllRoutes();
    final q = query.toLowerCase();
    return _allRoutes.where((r) =>
        r.routeNumber.toLowerCase().contains(q) ||
        r.routeName.toLowerCase().contains(q) ||
        r.stops.any((s) => s.toLowerCase().contains(q))).toList();
  }

  BusRoute? getRouteByNumber(String routeNumber) {
    try {
      return _allRoutes.firstWhere((r) => r.routeNumber == routeNumber);
    } catch (_) {
      return null;
    }
  }

  List<BusRoute> getNearbyRoutes(LatLng userLocation, {double radiusKm = 5.0}) {
    const dist = Distance();
    return _allRoutes.where((r) =>
        dist.as(LengthUnit.Kilometer, userLocation, r.location) <= radiusKm
    ).toList();
  }

  List<LatLng> polylinePoints(BusRoute route, {bool reversed = false}) {
    final stops = reversed ? route.stops.reversed.toList() : route.stops;
    final points = <LatLng>[];
    for (final stop in stops) {
      final coord = _kStopCoords[stop.toLowerCase().trim()];
      if (coord != null) points.add(coord);
    }
    return points;
  }

  double _haversineKm(LatLng a, LatLng b) {
    const dist = Distance();
    return dist.as(LengthUnit.Kilometer, a, b);
  }

  String eta(BusRoute route) {
    final points = polylinePoints(route);
    if (points.length < 2) return '';
    double totalKm = 0;
    for (int i = 0; i < points.length - 1; i++) {
      totalKm += _haversineKm(points[i], points[i + 1]);
    }
    final speedKmh = route.routeType == 'express' ? 65.0 : 38.0;
    final minutes = ((totalKm / speedKmh) * 60).round();
    if (minutes < 60) return '~$minutes min';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    return m == 0 ? '~${h}h' : '~${h}h ${m}m';
  }

  double calculateFare(BusRoute route, String fromStop, String toStop) {
    final stops = route.stops;
    final fromIdx = stops.indexWhere((s) => s.toLowerCase() == fromStop.toLowerCase());
    final toIdx = stops.indexWhere((s) => s.toLowerCase() == toStop.toLowerCase());
    if (fromIdx == -1 || toIdx == -1 || fromIdx >= toIdx) return route.baseFare;
    final segmentStops = stops.sublist(fromIdx, toIdx + 1);
    double dist = 0;
    for (int i = 0; i < segmentStops.length - 1; i++) {
      final a = _kStopCoords[segmentStops[i].toLowerCase().trim()];
      final b = _kStopCoords[segmentStops[i + 1].toLowerCase().trim()];
      if (a != null && b != null) dist += _haversineKm(a, b);
    }
    final perKm = route.baseFare / 5.0;
    return (route.baseFare + (dist > 5 ? (dist - 5) * perKm : 0))
        .clamp(route.baseFare, route.baseFare * 10)
        .roundToDouble();
  }

  Stream<double> walletBalanceStream(String userId) {
    return _db.collection('users').doc(userId).snapshots().map((snap) {
      if (!snap.exists) return 0.0;
      return ((snap.data()?['walletBalance']) ?? 0.0).toDouble();
    });
  }

  Future<double> getWalletBalance(String userId) async {
    final snap = await _db.collection('users').doc(userId).get();
    if (!snap.exists) return 0.0;
    return ((snap.data()?['walletBalance']) ?? 0.0).toDouble();
  }

  Future<void> deductWallet(String userId, double amount) async {
    final balance = await getWalletBalance(userId);
    if (balance < amount) {
      throw Exception(
          'Insufficient SmartPoints balance. Current: Rs. ${balance.toStringAsFixed(2)}, Required: Rs. ${amount.toStringAsFixed(2)}');
    }
    await _db.collection('users').doc(userId).update({'walletBalance': balance - amount});
  }

  Future<PaymentTransaction> processPayment({
    required String userId,
    required BusRoute route,
    required String fromStop,
    required String toStop,
    required double amount,
    required String paymentMethod,
  }) async {
    if (paymentMethod == 'points') await deductWallet(userId, amount);
    final ticketCode = 'TK${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    final tx = PaymentTransaction(
      transactionId: '',
      userId: userId,
      routeId: route.routeNumber,
      routeNumber: route.routeNumber,
      fromStop: fromStop,
      toStop: toStop,
      amount: amount,
      paymentMethod: paymentMethod,
      ticketCode: ticketCode,
      status: 'success',
      createdAt: DateTime.now(),
    );
    final docRef = await _db.collection('transactions').add(tx.toFirestore());
    return PaymentTransaction(
      transactionId: docRef.id,
      userId: tx.userId,
      routeId: tx.routeId,
      routeNumber: tx.routeNumber,
      fromStop: tx.fromStop,
      toStop: tx.toStop,
      amount: tx.amount,
      paymentMethod: tx.paymentMethod,
      ticketCode: tx.ticketCode,
      status: tx.status,
      createdAt: tx.createdAt,
    );
  }

  Stream<List<PaymentTransaction>> getUserTransactions(String userId) {
    return _db
        .collection('transactions')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map(PaymentTransaction.fromFirestore).toList());
  }

  Future<void> submitFeedback(BusFeedback feedback) async {
    await _db.collection('feedback').add(feedback.toFirestore());
  }

  Stream<List<BusFeedback>> getFeedbackForRoute(String routeNumber) {
    return _db
        .collection('feedback')
        .where('routeNumber', isEqualTo: routeNumber)
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots()
        .map((snap) => snap.docs.map(BusFeedback.fromFirestore).toList());
  }

  Stream<List<BusFeedback>> getAllFeedbackStream() {
    return _db
        .collection('feedback')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots()
        .map((snap) => snap.docs.map(BusFeedback.fromFirestore).toList());
  }
}
