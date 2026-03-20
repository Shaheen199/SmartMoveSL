import 'package:flutter/material.dart';
import '../services/auth_service.dart';
import '../theme/app_theme.dart';
import '../widgets/modern_widgets.dart';
import 'map_screen.dart';
import 'profile_screen.dart';
import 'route_search_screen.dart';
import 'fare_calculator_screen.dart';
import 'feedback_screen.dart';
import 'timetable_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late AnimationController _animationController;
  late List<Animation<double>> _cardAnimations;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    _cardAnimations = List.generate(7, (index) {
      return Tween<double>(begin: 0.0, end: 1.0).animate(
        CurvedAnimation(
          parent: _animationController,
          curve: Interval(
            index * 0.15,
            0.6 + (index * 0.15),
            curve: Curves.easeOut,
          ),
        ),
      );
    });

    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authService = AuthService();
    final user = authService.currentUserModel;
    final userName = user?.displayName ??
        (user?.email != null ? user!.email!.split('@')[0] : 'User');

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: AppTheme.backgroundGradient,
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [

              SliverToBoxAdapter(
                child: Container(
                  padding: const EdgeInsets.all(AppTheme.spacing24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Welcome back,',
                                style: AppTheme.bodyLarge.copyWith(
                                  color: AppTheme.textLight,
                                ),
                              ),
                              const SizedBox(height: AppTheme.spacing4),
                              Text(
                                userName,
                                style: AppTheme.headingLarge.copyWith(
                                  color: AppTheme.primaryPurple,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.all(AppTheme.spacing12),
                            decoration: BoxDecoration(
                              gradient: AppTheme.primaryGradient,
                              borderRadius:
                                  BorderRadius.circular(AppTheme.radiusMedium),
                              boxShadow: AppTheme.softShadow,
                            ),
                            child: const Icon(
                              Icons.directions_bus_rounded,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              SliverPadding(
                padding: const EdgeInsets.all(AppTheme.spacing16),
                sliver: SliverGrid(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: AppTheme.spacing16,
                    mainAxisSpacing: AppTheme.spacing16,
                    childAspectRatio: 1.0,
                  ),
                  delegate: SliverChildListDelegate([
                    _buildAnimatedCard(0, context),
                    _buildAnimatedCard(1, context),
                    _buildAnimatedCard(2, context),
                    _buildAnimatedCard(3, context),
                    _buildAnimatedCard(4, context),
                    _buildAnimatedCard(5, context),
                  ]),
                ),
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(AppTheme.spacing24),
                  child: ModernButton(
                    text: 'Logout',
                    icon: Icons.logout,
                    isOutlined: true,
                    onPressed: () async {
                      final shouldLogout = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(AppTheme.radiusLarge),
                          ),
                          title: const Text('Logout'),
                          content: const Text('Are you sure you want to logout?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(context, false),
                              child: const Text('Cancel'),
                            ),
                            ModernButton(
                              text: 'Logout',
                              onPressed: () => Navigator.pop(context, true),
                            ),
                          ],
                        ),
                      );

                      if (shouldLogout == true) {
                        await authService.signOut();
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedCard(int index, BuildContext context) {
    final cards = [
      {
        'icon': Icons.map_rounded,
        'title': 'Map',
        'subtitle': 'View routes',
        'color': AppTheme.primaryPurple,
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const MapScreen()),
            ),
      },
      {
        'icon': Icons.route_rounded,
        'title': 'Routes',
        'subtitle': 'Search routes',
        'color': AppTheme.secondaryBlue,
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const RouteSearchScreen()),
            ),
      },
      {
        'icon': Icons.calculate_rounded,
        'title': 'Fare Calculator',
        'subtitle': 'Estimate cost',
        'color': const Color(0xFFa29bfe),
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const FareCalculatorScreen()),
            ),
      },
      {
        'icon': Icons.schedule_rounded,
        'title': 'Timetable',
        'subtitle': 'Departure times',
        'color': const Color(0xFF6C5CE7),
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const TimetableScreen()),
            ),
      },
      {
        'icon': Icons.rate_review_rounded,
        'title': 'Feedback',
        'subtitle': 'Share experience',
        'color': AppTheme.warningOrange,
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const FeedbackScreen()),
            ),
      },
      {
        'icon': Icons.confirmation_num_rounded,
        'title': 'My Tickets',
        'subtitle': 'Ticket history',
        'color': const Color(0xFF00B894),
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            ),
      },
      {
        'icon': Icons.person_rounded,
        'title': 'Profile',
        'subtitle': 'Your account',
        'color': AppTheme.successGreen,
        'onTap': () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const ProfileScreen()),
            ),
      },
    ];

    final card = cards[index];

    return FadeTransition(
      opacity: _cardAnimations[index],
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0, 0.3),
          end: Offset.zero,
        ).animate(_cardAnimations[index]),
        child: DashboardCard(
          icon: card['icon'] as IconData,
          title: card['title'] as String,
          subtitle: card['subtitle'] as String,
          color: card['color'] as Color,
          onTap: card['onTap'] as VoidCallback,
        ),
      ),
    );
  }
}
