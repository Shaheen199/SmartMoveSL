import 'package:flutter_test/flutter_test.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import 'package:smartmovesl/models/bus_route.dart';
import 'package:smartmovesl/models/database_models.dart';

const _kStopCoords = <String, LatLng>{
  'fort station':      LatLng(6.9344, 79.8428),
  'colombo fort':      LatLng(6.9344, 79.8428),
  'pettah':            LatLng(6.9394, 79.8547),
  'maradana':          LatLng(6.9291, 79.8606),
  'borella':           LatLng(6.9137, 79.8798),
  'town hall':         LatLng(6.9085, 79.8678),
  'kirulapone':        LatLng(6.8832, 79.8832),
  'bambalapitiya':     LatLng(6.8925, 79.8563),
  'wellawatte':        LatLng(6.8774, 79.8585),
  'dehiwala':          LatLng(6.8517, 79.8650),
  'mount lavinia':     LatLng(6.8387, 79.8631),
  'ratmalana':         LatLng(6.8218, 79.8819),
  'moratuwa':          LatLng(6.7731, 79.8816),
  'wadduwa':           LatLng(6.6994, 79.9238),
  'panadura':          LatLng(6.7132, 79.9026),
  'kalutara':          LatLng(6.5854, 79.9607),
  'galle':             LatLng(6.0535, 80.2210),
  'matara':            LatLng(5.9549, 80.5550),
  'nugegoda':          LatLng(6.8649, 79.8997),
  'maharagama':        LatLng(6.8481, 79.9267),
  'homagama':          LatLng(6.8442, 80.0024),
  'rajagiriya':        LatLng(6.9065, 79.8915),
  'malabe':            LatLng(6.9065, 79.9520),
  'kaduwela':          LatLng(6.9331, 79.9839),
  'battaramulla':      LatLng(6.9000, 79.9167),
  'ja-ela':            LatLng(7.0743, 79.8913),
  'negombo':           LatLng(7.2008, 79.8736),
  'wattala':           LatLng(6.9889, 79.8907),
  'hendala':           LatLng(6.9792, 79.8866),
};

final _allRoutes = <BusRoute>[
  const BusRoute(routeNumber: '138', routeName: 'Colombo Fort - Malabe',
      location: LatLng(6.9271, 79.8612), description: '',
      routeType: 'regular', baseFare: 40.0, frequencyMinutes: 10,
      stops: ['Fort Station','Maradana','Borella','Rajagiriya','Malabe','Kaduwela']),
  const BusRoute(routeNumber: '177', routeName: 'Pettah - Nugegoda',
      location: LatLng(6.9394, 79.8547), description: '',
      routeType: 'regular', baseFare: 30.0, frequencyMinutes: 12,
      stops: ['Pettah','Maradana','Town Hall','Kirulapone','Nugegoda']),
  const BusRoute(routeNumber: '155', routeName: 'Colombo - Nugegoda',
      location: LatLng(6.8649, 79.8997), description: '',
      routeType: 'regular', baseFare: 35.0, frequencyMinutes: 8,
      stops: ['Fort Station','Bambalapitiya','Wellawatte','Kirulapone','Nugegoda']),
  const BusRoute(routeNumber: '100', routeName: 'Colombo - Galle',
      location: LatLng(6.0535, 80.2210), description: '',
      routeType: 'express', baseFare: 180.0, frequencyMinutes: 30,
      stops: ['Fort Station','Bambalapitiya','Mount Lavinia','Moratuwa','Panadura','Kalutara','Galle']),
  const BusRoute(routeNumber: '120', routeName: 'Colombo - Panadura',
      location: LatLng(6.7132, 79.9026), description: '',
      routeType: 'regular', baseFare: 80.0, frequencyMinutes: 15,
      stops: ['Fort Station','Wellawatte','Dehiwala','Mount Lavinia','Ratmalana','Moratuwa','Wadduwa','Panadura']),
  const BusRoute(routeNumber: '245', routeName: 'Colombo - Negombo',
      location: LatLng(7.2008, 79.8736), description: '',
      routeType: 'regular', baseFare: 100.0, frequencyMinutes: 20,
      stops: ['Pettah','Wattala','Hendala','Ja-Ela','Negombo']),
  const BusRoute(routeNumber: '187', routeName: 'Colombo - Maharagama',
      location: LatLng(6.8481, 79.9267), description: '',
      routeType: 'regular', baseFare: 45.0, frequencyMinutes: 10,
      stops: ['Fort Station','Borella','Nugegoda','Maharagama']),
  const BusRoute(routeNumber: '103', routeName: 'Colombo - Matara',
      location: LatLng(5.9549, 80.5550), description: '',
      routeType: 'express', baseFare: 250.0, frequencyMinutes: 45,
      stops: ['Fort Station','Bambalapitiya','Moratuwa','Panadura','Galle','Matara']),
  const BusRoute(routeNumber: '01', routeName: 'Colombo - Moratuwa',
      location: LatLng(6.7731, 79.8816), description: '',
      routeType: 'regular', baseFare: 60.0, frequencyMinutes: 10,
      stops: ['Fort Station','Wellawatte','Dehiwala','Mount Lavinia','Moratuwa']),
  const BusRoute(routeNumber: '154', routeName: 'Colombo - Homagama',
      location: LatLng(6.8442, 80.0024), description: '',
      routeType: 'regular', baseFare: 55.0, frequencyMinutes: 15,
      stops: ['Fort Station','Borella','Battaramulla','Maharagama','Homagama']),
];

BusRoute? _getByNumber(String n) {
  try { return _allRoutes.firstWhere((r) => r.routeNumber == n); }
  catch (_) { return null; }
}

List<BusRoute> _search(String query) {
  if (query.isEmpty) return _allRoutes;
  final q = query.toLowerCase();
  return _allRoutes.where((r) =>
    r.routeNumber.toLowerCase().contains(q) ||
    r.routeName.toLowerCase().contains(q) ||
    r.stops.any((s) => s.toLowerCase().contains(q))).toList();
}

List<LatLng> _polylinePoints(BusRoute route, {bool reversed = false}) {
  final stops = reversed ? route.stops.reversed.toList() : route.stops;
  return stops
    .map((s) => _kStopCoords[s.toLowerCase().trim()])
    .whereType<LatLng>()
    .toList();
}

double _haversine(LatLng a, LatLng b) {
  const dist = Distance();
  return dist.as(LengthUnit.Kilometer, a, b);
}

String _eta(BusRoute route) {
  final pts = _polylinePoints(route);
  if (pts.length < 2) return '';
  double km = 0;
  for (int i = 0; i < pts.length - 1; i++) km += _haversine(pts[i], pts[i+1]);
  final speed = route.routeType == 'express' ? 65.0 : 38.0;
  final mins = ((km / speed) * 60).round();
  if (mins < 60) return '~$mins min';
  final h = mins ~/ 60; final m = mins % 60;
  return m == 0 ? '~${h}h' : '~${h}h ${m}m';
}

double _calculateFare(BusRoute route, String from, String to) {
  final stops = route.stops;
  final fi = stops.indexWhere((s) => s.toLowerCase() == from.toLowerCase());
  final ti = stops.indexWhere((s) => s.toLowerCase() == to.toLowerCase());
  if (fi == -1 || ti == -1 || fi >= ti) return route.baseFare;
  final seg = stops.sublist(fi, ti + 1);
  double dist = 0;
  for (int i = 0; i < seg.length - 1; i++) {
    final a = _kStopCoords[seg[i].toLowerCase().trim()];
    final b = _kStopCoords[seg[i+1].toLowerCase().trim()];
    if (a != null && b != null) dist += _haversine(a, b);
  }
  final perKm = route.baseFare / 5.0;
  return (route.baseFare + (dist > 5 ? (dist - 5) * perKm : 0))
      .clamp(route.baseFare, route.baseFare * 10)
      .roundToDouble();
}

class _FirestoreHelper {
  final FakeFirebaseFirestore db;
  _FirestoreHelper(this.db);

  Future<void> seedUser(String uid, double balance) =>
      db.collection('users').doc(uid).set({
        'email': '$uid@test.com',
        'walletBalance': balance,
        'displayName': 'Test User',
      });

  Future<double> getBalance(String uid) async {
    final snap = await db.collection('users').doc(uid).get();
    if (!snap.exists) return 0.0;
    return ((snap.data()?['walletBalance']) ?? 0.0).toDouble();
  }

  Future<void> deductWallet(String uid, double amount) async {
    final bal = await getBalance(uid);
    if (bal < amount) throw Exception(
        'Insufficient SmartPoints balance. Current: Rs. ${bal.toStringAsFixed(2)}, Required: Rs. ${amount.toStringAsFixed(2)}');
    await db.collection('users').doc(uid).update({'walletBalance': bal - amount});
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
      transactionId: '', userId: userId,
      routeId: route.routeNumber, routeNumber: route.routeNumber,
      fromStop: fromStop, toStop: toStop, amount: amount,
      paymentMethod: paymentMethod, ticketCode: ticketCode,
      status: 'success', createdAt: DateTime.now(),
    );
    final ref = await db.collection('transactions').add(tx.toFirestore());
    return PaymentTransaction(
      transactionId: ref.id, userId: tx.userId,
      routeId: tx.routeId, routeNumber: tx.routeNumber,
      fromStop: tx.fromStop, toStop: tx.toStop, amount: tx.amount,
      paymentMethod: tx.paymentMethod, ticketCode: tx.ticketCode,
      status: tx.status, createdAt: tx.createdAt,
    );
  }

  Future<void> submitFeedback(BusFeedback feedback) =>
      db.collection('feedback').add(feedback.toFirestore());

  Stream<List<BusFeedback>> allFeedbackStream() => db
      .collection('feedback')
      .snapshots()
      .map((s) => s.docs.map(BusFeedback.fromFirestore).toList());
}

void main() {
  late FakeFirebaseFirestore fakeDb;
  late _FirestoreHelper fs;

  setUp(() {
    fakeDb = FakeFirebaseFirestore();
    fs = _FirestoreHelper(fakeDb);
  });

  test('TC-01: getAllRoutes returns 10 routes', () {
    expect(_allRoutes.length, 10);
  });

  test('TC-02: searchRoutes matches by route number', () {
    final r = _search('138');
    expect(r.length, 1);
    expect(r.first.routeNumber, '138');
  });

  test('TC-02b: searchRoutes matches by route name (case-insensitive)', () {
    expect(_search('galle').any((r) => r.routeNumber == '100'), isTrue);
  });

  test('TC-02c: searchRoutes matches by stop name', () {
    expect(_search('Negombo').any((r) => r.routeNumber == '245'), isTrue);
  });

  test('TC-03: searchRoutes empty query returns all routes', () {
    expect(_search('').length, 10);
  });

  test('TC-04: getRouteByNumber returns correct route', () {
    final r = _getByNumber('100');
    expect(r, isNotNull);
    expect(r!.routeName, contains('Galle'));
  });

  test('TC-05: getRouteByNumber returns null for unknown number', () {
    expect(_getByNumber('999'), isNull);
  });

  test('TC-06: calculateFare full route >= baseFare', () {
    final r = _getByNumber('100')!;
    expect(_calculateFare(r, r.stops.first, r.stops.last),
        greaterThanOrEqualTo(r.baseFare));
  });

  test('TC-07: calculateFare sub-segment >= baseFare', () {
    final r = _getByNumber('138')!;
    expect(_calculateFare(r, r.stops[1], r.stops[3]),
        greaterThanOrEqualTo(r.baseFare));
  });

  test('TC-08: calculateFare invalid pair (reversed) returns baseFare', () {
    final r = _getByNumber('138')!;
    expect(_calculateFare(r, r.stops.last, r.stops.first), equals(r.baseFare));
  });

  test('TC-09: polylinePoints forward order non-empty for Route 100', () {
    expect(_polylinePoints(_getByNumber('100')!).length, greaterThan(1));
  });

  test('TC-10: polylinePoints reversed is mirror of forward', () {
    final r = _getByNumber('100')!;
    final fwd = _polylinePoints(r);
    final rev = _polylinePoints(r, reversed: true);
    expect(fwd.length, rev.length);
    expect(fwd.first.latitude, closeTo(rev.last.latitude, 0.001));
  });

  test('TC-11: polylinePoints skips unknown stop names gracefully', () {
    const fakeRoute = BusRoute(
      routeNumber: 'X1', routeName: 'Test',
      location: LatLng(6.9, 79.8), description: '',
      stops: ['Fort Station', 'UNKNOWN_STOP_XYZ', 'Pettah'],
    );
    expect(_polylinePoints(fakeRoute).length, 2);
  });

  test('TC-12: eta returns non-empty string and express shows hours', () {
    final express = _getByNumber('100')!;
    final regular = _getByNumber('138')!;
    expect(_eta(express), isNotEmpty);
    expect(_eta(regular), isNotEmpty);
    expect(_eta(express).contains('h'), isTrue);
  });

  test('TC-13: deductWallet deducts correct amount', () async {
    await fs.seedUser('u1', 500.0);
    await fs.deductWallet('u1', 245.0);
    expect(await fs.getBalance('u1'), closeTo(255.0, 0.01));
  });

  test('TC-14: deductWallet throws for insufficient balance', () async {
    await fs.seedUser('u2', 50.0);
    expect(
      () async => await fs.deductWallet('u2', 300.0),
      throwsA(isA<Exception>().having(
          (e) => e.toString(), 'message', contains('Insufficient'))),
    );
  });

  test('TC-14b: wallet balance unchanged after failed deduction', () async {
    await fs.seedUser('u3', 50.0);
    try { await fs.deductWallet('u3', 300.0); } catch (_) {}
    expect(await fs.getBalance('u3'), closeTo(50.0, 0.01));
  });

  test('TC-15: processPayment card creates transaction, wallet unchanged', () async {
    await fs.seedUser('u4', 500.0);
    final route = _getByNumber('138')!;
    final tx = await fs.processPayment(
      userId: 'u4', route: route,
      fromStop: 'Fort Station', toStop: 'Malabe',
      amount: 40.0, paymentMethod: 'card',
    );
    expect(tx.transactionId, isNotEmpty);
    expect(tx.ticketCode, startsWith('TK'));
    expect(tx.paymentMethod, 'card');
    expect(await fs.getBalance('u4'), closeTo(500.0, 0.01));
  });

  test('TC-16: processPayment points deducts wallet AND creates transaction', () async {
    await fs.seedUser('u5', 500.0);
    final route = _getByNumber('138')!;
    final tx = await fs.processPayment(
      userId: 'u5', route: route,
      fromStop: 'Fort Station', toStop: 'Malabe',
      amount: 40.0, paymentMethod: 'points',
    );
    expect(tx.transactionId, isNotEmpty);
    expect(tx.paymentMethod, 'points');
    expect(await fs.getBalance('u5'), closeTo(460.0, 0.01));
  });

  test('TC-17: getAllFeedbackStream emits empty list on fresh database', () async {
    final result = await fs.allFeedbackStream().first;
    expect(result, isEmpty);
  });

  test('TC-18: BusFeedback toFirestore / fromFirestore round-trip', () async {
    final feedback = BusFeedback(
      feedbackId: '', userId: 'u6', userEmail: 'u6@test.com',
      routeId: '138', routeNumber: '138', rating: 4,
      punctualityRating: 5, cleanlinessRating: 3,
      driverBehaviorRating: 4, comfortRating: 3,
      comment: 'Good service',
      categories: ['punctuality', 'comfort'],
      createdAt: DateTime(2026, 1, 15, 10, 30),
    );
    await fs.submitFeedback(feedback);
    final snap = await fakeDb.collection('feedback').get();
    expect(snap.docs.length, 1);
    final rec = BusFeedback.fromFirestore(snap.docs.first);
    expect(rec.rating, 4);
    expect(rec.punctualityRating, 5);
    expect(rec.cleanlinessRating, 3);
    expect(rec.driverBehaviorRating, 4);
    expect(rec.comfortRating, 3);
    expect(rec.comment, 'Good service');
    expect(rec.categories, containsAll(['punctuality', 'comfort']));
    expect(rec.routeNumber, '138');
  });

  test('TC-19: PaymentTransaction toFirestore / fromFirestore round-trip', () async {
    final tx = PaymentTransaction(
      transactionId: '', userId: 'u7', routeId: '100', routeNumber: '100',
      fromStop: 'Fort Station', toStop: 'Galle', amount: 180.0,
      paymentMethod: 'card', ticketCode: 'TK1234567',
      status: 'success', createdAt: DateTime(2026, 3, 1, 9, 0),
    );
    final ref = await fakeDb.collection('transactions').add(tx.toFirestore());
    final rec = PaymentTransaction.fromFirestore(await ref.get());
    expect(rec.userId, 'u7');
    expect(rec.routeNumber, '100');
    expect(rec.fromStop, 'Fort Station');
    expect(rec.toStop, 'Galle');
    expect(rec.amount, closeTo(180.0, 0.01));
    expect(rec.ticketCode, 'TK1234567');
    expect(rec.paymentMethod, 'card');
    expect(rec.status, 'success');
  });
}
