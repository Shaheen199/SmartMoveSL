import 'package:flutter/material.dart';
import '../models/database_models.dart';
import '../services/bus_service.dart';
import '../services/auth_service.dart';
import '../models/bus_route.dart';
import '../theme/app_theme.dart';

class FeedbackScreen extends StatefulWidget {
  final String? routeId;
  final String? busId;
  const FeedbackScreen({super.key, this.routeId, this.busId});

  @override
  State<FeedbackScreen> createState() => _FeedbackScreenState();
}

class _FeedbackScreenState extends State<FeedbackScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Feedback'),
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppTheme.primaryPurple,
          indicatorColor: AppTheme.primaryPurple,
          tabs: const [
            Tab(icon: Icon(Icons.rate_review), text: 'Write Review'),
            Tab(icon: Icon(Icons.reviews), text: 'All Reviews'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _SubmitTab(routeId: widget.routeId),
          const _AllReviewsTab(),
        ],
      ),
    );
  }
}

class _SubmitTab extends StatefulWidget {
  final String? routeId;
  const _SubmitTab({this.routeId});

  @override
  State<_SubmitTab> createState() => _SubmitTabState();
}

class _SubmitTabState extends State<_SubmitTab> {
  final BusService _busService = BusService();
  final AuthService _authService = AuthService();
  final _commentController = TextEditingController();

  int _rating = 5;
  int _punctuality = 3;
  int _cleanliness = 3;
  int _driverBehavior = 3;
  int _comfort = 3;
  BusRoute? _selectedRoute;
  List<String> _selectedCategories = [];
  bool _isSubmitting = false;

  final _categories = [
    {'id': 'cleanliness', 'label': 'Cleanliness', 'icon': Icons.cleaning_services_rounded},
    {'id': 'punctuality', 'label': 'Punctuality', 'icon': Icons.access_time_rounded},
    {'id': 'driver_behavior', 'label': 'Driver', 'icon': Icons.person_rounded},
    {'id': 'comfort', 'label': 'Comfort', 'icon': Icons.airline_seat_recline_normal_rounded},
    {'id': 'safety', 'label': 'Safety', 'icon': Icons.security_rounded},
    {'id': 'overcrowding', 'label': 'Crowding', 'icon': Icons.people_rounded},
  ];

  @override
  void initState() {
    super.initState();
    if (widget.routeId != null) {
      _selectedRoute = _busService.getRouteByNumber(widget.routeId!);
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final user = _authService.currentUser;
    if (user == null) {
      _snack('Please log in to submit feedback', isError: true);
      return;
    }
    if (_selectedRoute == null) {
      _snack('Please select a route', isError: true);
      return;
    }

    setState(() => _isSubmitting = true);
    try {
      final feedback = BusFeedback(
        feedbackId: '',
        userId: user.uid,
        userEmail: user.email ?? '',
        routeId: _selectedRoute!.routeNumber,
        routeNumber: _selectedRoute!.routeNumber,
        rating: _rating,
        punctualityRating: _punctuality,
        cleanlinessRating: _cleanliness,
        driverBehaviorRating: _driverBehavior,
        comfortRating: _comfort,
        comment: _commentController.text.trim().isEmpty
            ? null
            : _commentController.text.trim(),
        categories: _selectedCategories,
        createdAt: DateTime.now(),
      );
      await _busService.submitFeedback(feedback);
      if (!mounted) return;
      _snack('Review submitted — thank you!');
      setState(() {
        _rating = 5;
        _punctuality = 3;
        _cleanliness = 3;
        _driverBehavior = 3;
        _comfort = 3;
        _selectedCategories = [];
        _commentController.clear();
      });
    } catch (e) {
      if (!mounted) return;
      _snack('Failed to submit: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _snack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: isError ? AppTheme.errorRed : AppTheme.successGreen,
    ));
  }

  Widget _starRow(String label, int value, void Function(int) onChanged) {
    return Row(children: [
      SizedBox(
        width: 100,
        child: Text(label, style: AppTheme.bodyMedium),
      ),
      ...List.generate(5, (i) => GestureDetector(
        onTap: () => onChanged(i + 1),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          child: Icon(
            i < value ? Icons.star_rounded : Icons.star_outline_rounded,
            color: AppTheme.warningOrange,
            size: 28,
          ),
        ),
      )),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final routes = _busService.getAllRoutes();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [

        DropdownButtonFormField<BusRoute>(
          value: _selectedRoute,
          decoration: const InputDecoration(
            labelText: 'Select Route',
            prefixIcon: Icon(Icons.route),
          ),
          items: routes.map((r) => DropdownMenuItem(
            value: r,
            child: Text('${r.routeNumber} – ${r.routeName}',
                overflow: TextOverflow.ellipsis),
          )).toList(),
          onChanged: (r) => setState(() => _selectedRoute = r),
        ),

        const SizedBox(height: 20),

        Text('Overall Rating', style: AppTheme.headingSmall),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (i) => GestureDetector(
            onTap: () => setState(() => _rating = i + 1),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Icon(
                i < _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                color: AppTheme.warningOrange,
                size: 42,
              ),
            ),
          )),
        ),

        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 12),

        Text('Detailed Ratings', style: AppTheme.headingSmall),
        const SizedBox(height: 12),
        _starRow('Punctuality', _punctuality,
            (v) => setState(() => _punctuality = v)),
        const SizedBox(height: 8),
        _starRow('Cleanliness', _cleanliness,
            (v) => setState(() => _cleanliness = v)),
        const SizedBox(height: 8),
        _starRow('Driver', _driverBehavior,
            (v) => setState(() => _driverBehavior = v)),
        const SizedBox(height: 8),
        _starRow('Comfort', _comfort,
            (v) => setState(() => _comfort = v)),

        const SizedBox(height: 20),
        const Divider(),
        const SizedBox(height: 12),

        Text('Issue Categories (optional)', style: AppTheme.headingSmall),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: _categories.map((cat) {
            final selected = _selectedCategories.contains(cat['id'] as String);
            return FilterChip(
              label: Text(cat['label'] as String),
              avatar: Icon(cat['icon'] as IconData,
                  size: 16,
                  color: selected ? Colors.white : AppTheme.primaryPurple),
              selected: selected,
              selectedColor: AppTheme.primaryPurple,
              labelStyle: TextStyle(
                  color: selected ? Colors.white : AppTheme.textDark),
              onSelected: (val) => setState(() {
                if (val) {
                  _selectedCategories.add(cat['id'] as String);
                } else {
                  _selectedCategories.remove(cat['id'] as String);
                }
              }),
            );
          }).toList(),
        ),

        const SizedBox(height: 20),

        TextFormField(
          controller: _commentController,
          maxLines: 4,
          decoration: const InputDecoration(
            labelText: 'Your comment (optional)',
            alignLabelWithHint: true,
            prefixIcon: Padding(
              padding: EdgeInsets.only(bottom: 60),
              child: Icon(Icons.comment),
            ),
          ),
        ),

        const SizedBox(height: 24),

        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: _isSubmitting ? null : _submit,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.primaryPurple,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
            ),
            child: _isSubmitting
                ? const CircularProgressIndicator(color: Colors.white)
                : const Text('Submit Review',
                    style: TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ),
      ]),
    );
  }
}

class _AllReviewsTab extends StatefulWidget {
  const _AllReviewsTab();

  @override
  State<_AllReviewsTab> createState() => _AllReviewsTabState();
}

class _AllReviewsTabState extends State<_AllReviewsTab> {
  final BusService _busService = BusService();
  final _searchController = TextEditingController();
  String _query = '';
  int? _starFilter;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<BusFeedback> _filterReviews(List<BusFeedback> docs) {
    var result = docs;
    if (_query.isNotEmpty) {
      final q = _query.toLowerCase();
      result = result.where((d) =>
        (d.comment?.toLowerCase().contains(q) ?? false) ||
        d.routeNumber.toLowerCase().contains(q) ||
        d.userEmail.toLowerCase().contains(q)
      ).toList();
    }
    if (_starFilter != null) {
      result = result.where((d) => d.rating == _starFilter).toList();
    }
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return Column(children: [

      Padding(
        padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
        child: TextField(
          controller: _searchController,
          decoration: InputDecoration(
            hintText: 'Search by route, comment…',
            prefixIcon: const Icon(Icons.search),
            suffixIcon: _query.isNotEmpty
                ? IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () {
                      _searchController.clear();
                      setState(() => _query = '');
                    })
                : null,
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
      ),

      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _chip('All', null),
            ...[1, 2, 3, 4, 5].map((s) => _chip('${'★' * s}', s)),
          ]),
        ),
      ),

      const Divider(height: 1),

      Expanded(
        child: StreamBuilder<List<BusFeedback>>(
          stream: _busService.getAllFeedbackStream(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(child: Text('Error: ${snap.error}'));
            }
            final reviews = _filterReviews(snap.data ?? []);
            if (reviews.isEmpty) {
              return const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.reviews_outlined, size: 64, color: Colors.grey),
                    SizedBox(height: 12),
                    Text('No reviews found', style: TextStyle(color: Colors.grey)),
                  ],
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: reviews.length,
              itemBuilder: (_, i) => _ReviewCard(review: reviews[i]),
            );
          },
        ),
      ),
    ]);
  }

  Widget _chip(String label, int? value) {
    final selected = _starFilter == value;
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        selectedColor: AppTheme.primaryPurple,
        labelStyle: TextStyle(
            color: selected ? Colors.white : AppTheme.textDark,
            fontSize: 12),
        onSelected: (_) => setState(() => _starFilter = value),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final BusFeedback review;
  const _ReviewCard({required this.review});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.primaryPurple,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text('Route ${review.routeNumber}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.bold)),
            ),
            const Spacer(),
            ...List.generate(5, (i) => Icon(
              i < review.rating ? Icons.star_rounded : Icons.star_outline_rounded,
              color: AppTheme.warningOrange,
              size: 16,
            )),
          ]),
          const SizedBox(height: 8),

          Row(children: [
            _subRating('⏰', review.punctualityRating),
            const SizedBox(width: 8),
            _subRating('🧹', review.cleanlinessRating),
            const SizedBox(width: 8),
            _subRating('🚗', review.driverBehaviorRating),
            const SizedBox(width: 8),
            _subRating('💺', review.comfortRating),
          ]),

          if (review.categories.isNotEmpty) ...[
            const SizedBox(height: 8),
            Wrap(
              spacing: 4,
              children: review.categories
                  .map((c) => Chip(
                        label: Text(c,
                            style: const TextStyle(fontSize: 10)),
                        padding: EdgeInsets.zero,
                        materialTapTargetSize:
                            MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                      ))
                  .toList(),
            ),
          ],

          if (review.comment != null && review.comment!.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(review.comment!,
                style: AppTheme.bodyMedium,
                maxLines: 3,
                overflow: TextOverflow.ellipsis),
          ],

          const SizedBox(height: 6),
          Text(
            '${review.userEmail}  ·  ${_fmt(review.createdAt)}',
            style: const TextStyle(fontSize: 10, color: Colors.grey),
          ),
        ]),
      ),
    );
  }

  Widget _subRating(String icon, int value) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Text(icon, style: const TextStyle(fontSize: 11)),
      const SizedBox(width: 2),
      Text('$value', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
    ]);
  }

  String _fmt(DateTime dt) {
    return '${dt.day}/${dt.month}/${dt.year}';
  }
}
