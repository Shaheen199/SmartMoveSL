import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../services/bus_service.dart';
import '../models/database_models.dart';
import '../theme/app_theme.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen>
    with SingleTickerProviderStateMixin {
  final AuthService _authService = AuthService();
  final BusService _busService = BusService();

  late TabController _tabController;
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final user = _authService.currentUserModel;
    _nameController.text = user?.displayName ?? '';
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_nameController.text.trim().isEmpty) return;
    setState(() => _isSaving = true);
    try {
      await _authService.updateProfile(
        name: _nameController.text.trim(),
        phone: _phoneController.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: const Text('Profile updated'),
            backgroundColor: AppTheme.successGreen),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppTheme.errorRed),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = _authService.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryPurple,
          indicatorColor: AppTheme.primaryPurple,
          tabs: const [
            Tab(icon: Icon(Icons.person), text: 'Profile'),
            Tab(icon: Icon(Icons.history), text: 'My Tickets'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [

          StreamBuilder(
            stream: _authService.userStream(),
            builder: (context, snap) {
              final user = snap.data;
              if (user != null) {
                if (_nameController.text.isEmpty) {
                  _nameController.text = user.displayName ?? '';
                  _phoneController.text = user.phone ?? '';
                }
              }
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    Center(
                      child: Column(children: [
                        CircleAvatar(
                          radius: 50,
                          backgroundColor:
                              AppTheme.primaryPurple.withOpacity(0.12),
                          backgroundImage: user?.photoURL != null
                              ? NetworkImage(user!.photoURL!)
                              : null,
                          child: user?.photoURL == null
                              ? Icon(Icons.person,
                                  size: 50, color: AppTheme.primaryPurple)
                              : null,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          user?.displayName ?? user?.email ?? 'User',
                          style: AppTheme.headingMedium,
                        ),
                        Text(user?.email ?? '',
                            style: AppTheme.bodyMedium),
                      ]),
                    ),

                    const SizedBox(height: 24),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            AppTheme.primaryPurple,
                            AppTheme.primaryPurpleLight
                          ],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: AppTheme.mediumShadow,
                      ),
                      child: Column(children: [
                        const Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('SmartPoints Wallet',
                                  style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500)),
                              Icon(Icons.account_balance_wallet,
                                  color: Colors.white70, size: 24),
                            ]),
                        const SizedBox(height: 12),
                        Text(
                          'Rs. ${(user?.walletBalance ?? 0.0).toStringAsFixed(2)}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 36,
                              fontWeight: FontWeight.bold),
                        ),
                        const SizedBox(height: 4),
                        const Text('Available Balance',
                            style: TextStyle(
                                color: Colors.white60, fontSize: 12)),
                      ]),
                    ),

                    const SizedBox(height: 24),

                    Text('Edit Profile', style: AppTheme.headingSmall),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: 'Display Name',
                        prefixIcon: Icon(Icons.person_outline),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneController,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        prefixIcon: Icon(Icons.phone_outlined),
                      ),
                      keyboardType: TextInputType.phone,
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: _isSaving ? null : _saveProfile,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryPurple,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                        child: _isSaving
                            ? const CircularProgressIndicator(
                                color: Colors.white)
                            : const Text('Save Changes',
                                style: TextStyle(
                                    fontWeight: FontWeight.bold)),
                      ),
                    ),

                    const SizedBox(height: 24),

                    Text('Account Info', style: AppTheme.headingSmall),
                    const SizedBox(height: 8),
                    _infoTile(Icons.badge_outlined, 'User ID',
                        user?.uid ?? '—'),
                    _infoTile(Icons.email_outlined, 'Email',
                        user?.email ?? '—'),

                    const SizedBox(height: 24),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        onPressed: () async {
                          final ok = await showDialog<bool>(
                            context: context,
                            builder: (_) => AlertDialog(
                              title: const Text('Logout'),
                              content: const Text(
                                  'Are you sure you want to logout?'),
                              actions: [
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, false),
                                    child: const Text('Cancel')),
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(context, true),
                                    style: TextButton.styleFrom(
                                        foregroundColor: AppTheme.errorRed),
                                    child: const Text('Logout')),
                              ],
                            ),
                          );
                          if (ok == true) await _authService.signOut();
                        },
                        icon: const Icon(Icons.logout),
                        label: const Text('Logout'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.errorRed,
                          side: BorderSide(color: AppTheme.errorRed),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14)),
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          ),

          uid == null
              ? const Center(child: Text('Please log in to view tickets'))
              : StreamBuilder<List<PaymentTransaction>>(
                  stream: _busService.getUserTransactions(uid),
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final tickets = snap.data ?? [];
                    if (tickets.isEmpty) {
                      return const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.confirmation_num_outlined,
                                size: 64, color: Colors.grey),
                            SizedBox(height: 12),
                            Text('No tickets yet',
                                style: TextStyle(color: Colors.grey)),
                            SizedBox(height: 4),
                            Text('Purchase a ticket to see it here',
                                style: TextStyle(
                                    color: Colors.grey, fontSize: 12)),
                          ],
                        ),
                      );
                    }
                    return ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: tickets.length,
                      itemBuilder: (_, i) => _TicketCard(ticket: tickets[i]),
                    );
                  },
                ),
        ],
      ),
    );
  }

  Widget _infoTile(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(children: [
        Icon(icon, size: 18, color: AppTheme.primaryPurple),
        const SizedBox(width: 12),
        SizedBox(
            width: 80,
            child: Text(label,
                style: TextStyle(color: AppTheme.textLight, fontSize: 13))),
        Expanded(
            child: Text(value,
                style: const TextStyle(
                    fontWeight: FontWeight.w500, fontSize: 13),
                overflow: TextOverflow.ellipsis)),
      ]),
    );
  }
}

class _TicketCard extends StatelessWidget {
  final PaymentTransaction ticket;
  const _TicketCard({required this.ticket});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.primaryPurple,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text('Route ${ticket.routeNumber}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12)),
            ),
            const Spacer(),
            Text('Rs. ${ticket.amount.toStringAsFixed(2)}',
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.primaryPurple)),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(
                child: Text(ticket.fromStop,
                    style: const TextStyle(fontWeight: FontWeight.w500))),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.arrow_forward, size: 14, color: Colors.grey),
            ),
            Expanded(
                child: Text(ticket.toStop,
                    textAlign: TextAlign.right,
                    style: const TextStyle(fontWeight: FontWeight.w500))),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            Icon(
              ticket.paymentMethod == 'points'
                  ? Icons.account_balance_wallet_outlined
                  : Icons.credit_card_outlined,
              size: 14,
              color: Colors.grey,
            ),
            const SizedBox(width: 4),
            Text(
              ticket.paymentMethod == 'points' ? 'SmartPoints' : 'Card',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const Spacer(),
            Text(
              ticket.ticketCode,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryPurple,
                  letterSpacing: 1),
            ),
          ]),
          const SizedBox(height: 4),
          Text(
            _fmt(ticket.createdAt),
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ]),
      ),
    );
  }

  String _fmt(DateTime dt) =>
      '${dt.day}/${dt.month}/${dt.year}  ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
}
