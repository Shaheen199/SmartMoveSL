import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../models/bus_route.dart';
import '../models/database_models.dart';
import '../services/bus_service.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';

class _LocalWallet {
  static double _balance = 5000.0;
  static double get balance => _balance;
  static bool deduct(double amount) {
    if (_balance < amount) return false;
    _balance -= amount;
    return true;
  }
}

class PaymentScreen extends StatefulWidget {
  final BusRoute route;
  final String fromStop;
  final String toStop;
  final double fare;

  const PaymentScreen({
    super.key,
    required this.route,
    required this.fromStop,
    required this.toStop,
    required this.fare,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen>
    with SingleTickerProviderStateMixin {
  final BusService _busService = BusService();
  final AuthService _authService = AuthService();

  String _paymentMethod = 'card';
  double _walletBalance = _LocalWallet.balance;
  bool _isLoading = false;
  int _quantity = 1;

  final _cardNumberController = TextEditingController();
  final _cardNameController = TextEditingController();
  final _expiryController = TextEditingController();
  final _cvvController = TextEditingController();

  late TabController _tabController;

  double get _totalFare => widget.fare * _quantity;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      setState(() {
        _paymentMethod = _tabController.index == 0 ? 'card' : 'points';
      });
    });

    _loadWallet();
  }

  Future<void> _loadWallet() async {
    try {
      final uid = _authService.currentUser?.uid;
      if (uid != null) {
        final bal = await _busService.getWalletBalance(uid);

        if (bal > 0) _LocalWallet._balance = bal;
      }
    } catch (_) {}
    if (mounted) setState(() => _walletBalance = _LocalWallet.balance);
  }

  @override
  void dispose() {
    _cardNumberController.dispose();
    _cardNameController.dispose();
    _expiryController.dispose();
    _cvvController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _payCard() async {
    if (_cardNumberController.text.replaceAll(' ', '').length < 16) {
      _snack('Please enter a valid 16-digit card number', isError: true);
      return;
    }
    if (_cardNameController.text.trim().isEmpty) {
      _snack('Please enter the name on card', isError: true);
      return;
    }
    if (_expiryController.text.length < 5) {
      _snack('Please enter a valid expiry date', isError: true);
      return;
    }

    _showProcessing();

    await Future.delayed(const Duration(seconds: 2));

    final tickets = _buildLocalTickets();

    if (!mounted) return;
    Navigator.pop(context);
    _showReceipt(tickets, paidWithCard: true);
  }

  Future<void> _payPoints() async {
    final ok = _LocalWallet.deduct(_totalFare);
    if (!ok) {
      _snack('Insufficient SmartPoints balance', isError: true);
      return;
    }
    setState(() => _walletBalance = _LocalWallet.balance);

    try {
      final uid = _authService.currentUser?.uid;
      if (uid != null) {
        await _busService.deductWallet(uid, _totalFare);
      }
    } catch (_) {}

    final tickets = _buildLocalTickets();

    try {
      final uid = _authService.currentUser?.uid;
      if (uid != null) {
        for (final tx in tickets) {
          await _busService.processPayment(
            userId: uid,
            route: widget.route,
            fromStop: widget.fromStop,
            toStop: widget.toStop,
            amount: widget.fare,
            paymentMethod: 'points',
          );
        }
      }
    } catch (_) {}

    if (!mounted) return;
    _showReceipt(tickets, paidWithCard: false);
  }

  Future<void> _pay() async {
    setState(() => _isLoading = true);
    try {
      if (_paymentMethod == 'card') {
        await _payCard();
      } else {
        await _payPoints();
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<_LocalTicket> _buildLocalTickets() {
    final now = DateTime.now();
    return List.generate(_quantity, (i) {
      final code =
          'TK${now.millisecondsSinceEpoch.toString().substring(5)}${i.toString().padLeft(2, '0')}';
      return _LocalTicket(
        code: code,
        route: widget.route,
        fromStop: widget.fromStop,
        toStop: widget.toStop,
        fare: widget.fare,
        paymentMethod: _paymentMethod,
        issuedAt: now,
      );
    });
  }

  void _showProcessing() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 36),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(color: AppTheme.primaryPurple),
            const SizedBox(height: 20),
            const Text('Processing Payment',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textDark)),
            const SizedBox(height: 8),
            Text('Please wait…',
                style:
                    TextStyle(fontSize: 13, color: Colors.grey.shade500)),
          ]),
        ),
      ),
    );
  }

  void _showReceipt(List<_LocalTicket> tickets,
      {required bool paidWithCard}) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _ReceiptDialog(
        tickets: tickets,
        totalFare: _totalFare,
        paidWithCard: paidWithCard,
        cardLastFour: paidWithCard
            ? _cardNumberController.text.replaceAll(' ', '').length >= 4
                ? _cardNumberController.text
                    .replaceAll(' ', '')
                    .substring(
                        _cardNumberController.text.replaceAll(' ', '').length -
                            4)
                : '****'
            : null,
        walletBalanceAfter: paidWithCard ? null : _LocalWallet.balance,
        onDone: () {
          Navigator.pop(context);
          Navigator.pop(context);
        },
      ),
    );
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppTheme.errorRed : AppTheme.successGreen,
      behavior: SnackBarBehavior.floating,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final insufficient =
        _paymentMethod == 'points' && _walletBalance < _totalFare;

    return Scaffold(
      appBar: AppBar(title: const Text('Purchase Ticket')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

          _SummaryCard(
            route: widget.route,
            fromStop: widget.fromStop,
            toStop: widget.toStop,
            farePer: widget.fare,
            totalFare: _totalFare,
          ),

          const SizedBox(height: 14),

          Card(
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentLavender,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.confirmation_num_rounded,
                      color: AppTheme.primaryPurple, size: 22),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text('Number of Tickets',
                        style: TextStyle(
                            fontWeight: FontWeight.w600, fontSize: 14)),
                    Text('Maximum 10 tickets per purchase',
                        style:
                            TextStyle(fontSize: 11, color: Colors.grey)),
                  ]),
                ),
                _QuantityStepper(
                  value: _quantity,
                  min: 1,
                  max: 10,
                  onChanged: (v) => setState(() => _quantity = v),
                ),
              ]),
            ),
          ),

          const SizedBox(height: 14),

          TabBar(
            controller: _tabController,
            labelColor: AppTheme.primaryPurple,
            indicatorColor: AppTheme.primaryPurple,
            unselectedLabelColor: Colors.grey,
            tabs: const [
              Tab(icon: Icon(Icons.credit_card), text: 'Card'),
              Tab(
                  icon: Icon(Icons.account_balance_wallet),
                  text: 'SmartPoints'),
            ],
          ),

          const SizedBox(height: 14),

          if (_paymentMethod == 'card') ...[
            _CardPreview(
              number: _cardNumberController.text,
              name: _cardNameController.text,
              expiry: _expiryController.text,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _cardNumberController,
              decoration: const InputDecoration(
                  labelText: 'Card Number',
                  prefixIcon: Icon(Icons.credit_card)),
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                _CardNumberFormatter(),
              ],
              maxLength: 19,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _cardNameController,
              decoration: const InputDecoration(
                  labelText: 'Name on Card',
                  prefixIcon: Icon(Icons.person)),
              textCapitalization: TextCapitalization.words,
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(
                child: TextFormField(
                  controller: _expiryController,
                  decoration: const InputDecoration(
                      labelText: 'MM/YY',
                      prefixIcon: Icon(Icons.date_range)),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    _ExpiryFormatter(),
                  ],
                  maxLength: 5,
                  onChanged: (_) => setState(() {}),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _cvvController,
                  decoration: const InputDecoration(
                      labelText: 'CVV',
                      prefixIcon: Icon(Icons.lock_outline)),
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly
                  ],
                  maxLength: 3,
                  obscureText: true,
                ),
              ),
            ]),
          ],

          if (_paymentMethod == 'points') ...[
            Card(
              child: Padding(
                padding: const EdgeInsets.all(22),
                child: Column(children: [

                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(colors: [
                        AppTheme.primaryPurple,
                        AppTheme.primaryPurpleLight
                      ]),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.account_balance_wallet,
                        color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 12),
                  const Text('SmartPoints Balance',
                      style: TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 6),
                  Text(
                    'Rs. ${_walletBalance.toStringAsFixed(0)}',
                    style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.bold,
                        color: insufficient
                            ? AppTheme.errorRed
                            : AppTheme.successGreen),
                  ),
                  const SizedBox(height: 18),
                  const Divider(),
                  const SizedBox(height: 10),
                  _Row('Fare per ticket',
                      'Rs. ${widget.fare.toStringAsFixed(0)}'),
                  const SizedBox(height: 6),
                  _Row(
                    '× $_quantity ticket${_quantity > 1 ? 's' : ''}',
                    'Rs. ${_totalFare.toStringAsFixed(0)}',
                    bold: true,
                  ),
                  const SizedBox(height: 6),
                  _Row(
                    'Balance after payment',
                    'Rs. ${(_walletBalance - _totalFare).toStringAsFixed(0)}',
                    valueColor: insufficient
                        ? AppTheme.errorRed
                        : AppTheme.textDark,
                  ),
                  if (insufficient) ...[
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.errorRed.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                            color: AppTheme.errorRed.withOpacity(0.3)),
                      ),
                      child: Row(children: [
                        Icon(Icons.warning_amber_rounded,
                            color: AppTheme.errorRed, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Insufficient SmartPoints. Need Rs. ${(_totalFare - _walletBalance).toStringAsFixed(0)} more.',
                            style: TextStyle(
                                color: AppTheme.errorRed, fontSize: 12),
                          ),
                        ),
                      ]),
                    ),
                  ],
                ]),
              ),
            ),
          ],

          const SizedBox(height: 28),

          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton(
              onPressed: (_isLoading || insufficient) ? null : _pay,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.primaryPurple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 3,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2.5))
                  : Text(
                      _quantity == 1
                          ? 'Pay  Rs. ${_totalFare.toStringAsFixed(0)}'
                          : 'Pay  Rs. ${_totalFare.toStringAsFixed(0)}  (${_quantity} tickets)',
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ]),
      ),
    );
  }
}

class _LocalTicket {
  final String code;
  final BusRoute route;
  final String fromStop;
  final String toStop;
  final double fare;
  final String paymentMethod;
  final DateTime issuedAt;
  _LocalTicket({
    required this.code,
    required this.route,
    required this.fromStop,
    required this.toStop,
    required this.fare,
    required this.paymentMethod,
    required this.issuedAt,
  });
}

class _ReceiptDialog extends StatelessWidget {
  final List<_LocalTicket> tickets;
  final double totalFare;
  final bool paidWithCard;
  final String? cardLastFour;
  final double? walletBalanceAfter;
  final VoidCallback onDone;

  const _ReceiptDialog({
    required this.tickets,
    required this.totalFare,
    required this.paidWithCard,
    this.cardLastFour,
    this.walletBalanceAfter,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final t = tickets.first;
    final now = t.issuedAt;
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}/${now.month.toString().padLeft(2, '0')}/${now.year}  '
        '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.88),
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [

            Container(
              width: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppTheme.successGreen, Color(0xFF00c97e)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius:
                    BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(children: [
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.25),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check_rounded,
                      color: Colors.white, size: 40),
                ),
                const SizedBox(height: 12),
                Text(
                  paidWithCard
                      ? 'Thank you!'
                      : 'Payment Successful!',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                Text(
                  paidWithCard
                      ? 'Your card payment was approved'
                      : 'SmartPoints deducted successfully',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.88),
                      fontSize: 13),
                ),
                const SizedBox(height: 16),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    'Rs. ${totalFare.toStringAsFixed(0)}',
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1),
                  ),
                ),
              ]),
            ),

            Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                _ReceiptSection(
                  title: 'Journey Details',
                  icon: Icons.directions_bus_rounded,
                  child: Column(children: [
                    _ReceiptRow('Route',
                        '${t.route.routeNumber}  •  ${t.route.routeName}'),
                    _ReceiptRow('From', t.fromStop),
                    _ReceiptRow('To', t.toStop),
                    _ReceiptRow('Date & Time', dateStr),
                    _ReceiptRow(
                        'Tickets', '${tickets.length}'),
                  ]),
                ),

                const SizedBox(height: 16),

                _ReceiptSection(
                  title: 'Payment',
                  icon: Icons.receipt_long_rounded,
                  child: Column(children: [
                    _ReceiptRow(
                      'Method',
                      paidWithCard
                          ? 'Card  ••••${cardLastFour ?? '****'}'
                          : 'SmartPoints',
                    ),
                    if (tickets.length > 1)
                      _ReceiptRow('Per Ticket',
                          'Rs. ${t.fare.toStringAsFixed(0)}'),
                    _ReceiptRow('Total Paid',
                        'Rs. ${totalFare.toStringAsFixed(0)}',
                        bold: true,
                        valueColor: AppTheme.primaryPurple),
                    if (!paidWithCard && walletBalanceAfter != null)
                      _ReceiptRow('Remaining Balance',
                          'Rs. ${walletBalanceAfter!.toStringAsFixed(0)}',
                          valueColor: AppTheme.successGreen),
                  ]),
                ),

                const SizedBox(height: 16),

                _ReceiptSection(
                  title: tickets.length == 1
                      ? 'Your Ticket'
                      : 'Your Tickets (${tickets.length})',
                  icon: Icons.confirmation_num_rounded,
                  child: Column(
                    children: tickets.asMap().entries.map((e) {
                      final idx = e.key;
                      final tk = e.value;
                      return Column(children: [
                        if (tickets.length > 1)
                          Padding(
                            padding: const EdgeInsets.only(top: 6, bottom: 4),
                            child: Row(children: [
                              Text('Ticket ${idx + 1}',
                                  style: TextStyle(
                                      fontSize: 11,
                                      color: Colors.grey.shade500)),
                            ]),
                          ),
                        Container(
                          width: double.infinity,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.symmetric(
                              vertical: 14, horizontal: 12),
                          decoration: BoxDecoration(
                            color: AppTheme.accentLavender,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                                color: AppTheme.primaryPurple
                                    .withOpacity(0.2)),
                          ),
                          child: Text(
                            tk.code,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryPurple,
                                letterSpacing: 5),
                          ),
                        ),
                        Text(
                          'Show this code to the conductor',
                          style: TextStyle(
                              fontSize: 10,
                              color: Colors.grey.shade500),
                        ),
                      ]);
                    }).toList(),
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: onDone,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.primaryPurple,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    child: const Text('Done',
                        style: TextStyle(
                            fontSize: 15, fontWeight: FontWeight.bold)),
                  ),
                ),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _ReceiptSection extends StatelessWidget {
  final String title;
  final IconData icon;
  final Widget child;
  const _ReceiptSection(
      {required this.title, required this.icon, required this.child});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, size: 15, color: AppTheme.primaryPurple),
        const SizedBox(width: 6),
        Text(title.toUpperCase(),
            style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: Colors.grey.shade500,
                letterSpacing: 0.8)),
      ]),
      const SizedBox(height: 8),
      Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border:
              Border.all(color: Colors.grey.shade200, width: 0.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: child,
      ),
    ]);
  }
}

class _ReceiptRow extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  const _ReceiptRow(this.label, this.value,
      {this.bold = false, this.valueColor});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
        Text(label,
            style: TextStyle(
                fontSize: 13, color: Colors.grey.shade600)),
        Flexible(
          child: Text(value,
              textAlign: TextAlign.right,
              style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      bold ? FontWeight.bold : FontWeight.w500,
                  color: valueColor ?? AppTheme.textDark)),
        ),
      ]),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final BusRoute route;
  final String fromStop;
  final String toStop;
  final double farePer;
  final double totalFare;
  const _SummaryCard(
      {required this.route,
      required this.fromStop,
      required this.toStop,
      required this.farePer,
      required this.totalFare});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Route ${route.routeNumber}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16)),
              Text(route.routeName,
                  style: TextStyle(
                      fontSize: 12, color: Colors.grey.shade600)),
            ]),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Rs. ${farePer.toStringAsFixed(0)} / ticket',
                  style: TextStyle(
                      fontSize: 11, color: Colors.grey.shade500)),
              Text('Rs. ${totalFare.toStringAsFixed(0)}',
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryPurple)),
            ]),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(
                child: Text(fromStop,
                    style: const TextStyle(fontWeight: FontWeight.w500))),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.arrow_forward,
                  size: 16, color: Colors.grey.shade400),
            ),
            Expanded(
                child: Text(toStop,
                    textAlign: TextAlign.right,
                    style:
                        const TextStyle(fontWeight: FontWeight.w500))),
          ]),
        ]),
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final void Function(int) onChanged;
  const _QuantityStepper(
      {required this.value,
      required this.min,
      required this.max,
      required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.accentLavender,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _Btn(
          icon: Icons.remove_rounded,
          enabled: value > min,
          onTap: () => onChanged(value - 1),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text('$value',
              style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryPurple)),
        ),
        _Btn(
          icon: Icons.add_rounded,
          enabled: value < max,
          onTap: () => onChanged(value + 1),
        ),
      ]),
    );
  }
}

class _Btn extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;
  const _Btn(
      {required this.icon, required this.enabled, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Padding(
        padding: const EdgeInsets.all(9),
        child: Icon(icon,
            size: 20,
            color: enabled
                ? AppTheme.primaryPurple
                : Colors.grey.shade400),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;
  final bool bold;
  final Color? valueColor;
  const _Row(this.label, this.value,
      {this.bold = false, this.valueColor});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
        Text(label,
            style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
                fontWeight:
                    bold ? FontWeight.bold : FontWeight.normal)),
        Text(value,
            style: TextStyle(
                fontSize: 13,
                fontWeight:
                    bold ? FontWeight.bold : FontWeight.normal,
                color: valueColor ?? AppTheme.textDark)),
      ]),
    );
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue nv) {
    final d = nv.text.replaceAll(' ', '');
    final b = StringBuffer();
    for (int i = 0; i < d.length; i++) {
      if (i > 0 && i % 4 == 0) b.write(' ');
      b.write(d[i]);
    }
    final s = b.toString();
    return nv.copyWith(
        text: s, selection: TextSelection.collapsed(offset: s.length));
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue old, TextEditingValue nv) {
    final d = nv.text.replaceAll('/', '');
    if (d.length <= 2) return nv.copyWith(text: d);
    final s = '${d.substring(0, 2)}/${d.substring(2)}';
    return nv.copyWith(
        text: s, selection: TextSelection.collapsed(offset: s.length));
  }
}

class _CardPreview extends StatelessWidget {
  final String number;
  final String name;
  final String expiry;
  const _CardPreview(
      {required this.number, required this.name, required this.expiry});
  @override
  Widget build(BuildContext context) {
    final dn = number.isEmpty
        ? '•••• •••• •••• ••••'
        : number.padRight(19, '•').substring(0, 19);
    return Container(
      height: 170,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [AppTheme.primaryPurple, AppTheme.secondaryBlue],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: AppTheme.mediumShadow,
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('SmartMoveSL',
              style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 15)),
          const Icon(Icons.credit_card, color: Colors.white70, size: 28),
        ]),
        Text(dn,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                letterSpacing: 2,
                fontWeight: FontWeight.w500)),
        Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('CARD HOLDER',
                style: TextStyle(color: Colors.white54, fontSize: 9)),
            Text(name.isEmpty ? '—' : name.toUpperCase(),
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 12)),
          ]),
          Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
            const Text('EXPIRES',
                style: TextStyle(color: Colors.white54, fontSize: 9)),
            Text(expiry.isEmpty ? 'MM/YY' : expiry,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w500,
                    fontSize: 12)),
          ]),
        ]),
      ]),
    );
  }
}
