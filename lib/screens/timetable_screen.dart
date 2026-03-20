import 'package:flutter/material.dart';
import '../models/bus_route.dart';
import '../services/bus_service.dart';
import '../theme/app_theme.dart';

class TimetableScreen extends StatefulWidget {
  const TimetableScreen({super.key});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen>
    with SingleTickerProviderStateMixin {
  final BusService _busService = BusService();

  late TabController _tabController;
  BusRoute? _selectedRoute;
  late List<BusRoute> _routes;

  bool get _isWeekend {
    final day = DateTime.now().weekday;
    return day == DateTime.saturday || day == DateTime.sunday;
  }

  @override
  void initState() {
    super.initState();
    _routes = _busService.getAllRoutes();
    _selectedRoute = _routes.first;

    _tabController = TabController(length: 2, vsync: this);

    if (_isWeekend) _tabController.animateTo(1);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<TimeOfDay> _departures(BusRoute route) {
    final parts = route.firstBusTime.split(':');
    final lastParts = route.lastBusTime.split(':');
    int h = int.parse(parts[0]);
    int m = int.parse(parts[1]);
    final endH = int.parse(lastParts[0]);
    final endM = int.parse(lastParts[1]);
    final endTotal = endH * 60 + endM;

    final times = <TimeOfDay>[];
    while (h * 60 + m <= endTotal) {
      times.add(TimeOfDay(hour: h, minute: m));
      m += route.frequencyMinutes;
      while (m >= 60) {
        m -= 60;
        h++;
      }
    }
    return times;
  }

  List<TimeOfDay> _weekendDepartures(BusRoute route) {
    final parts = route.firstBusTime.split(':');

    int h = int.parse(parts[0]);
    int m = int.parse(parts[1]) + 30;
    while (m >= 60) { m -= 60; h++; }

    final lastParts = route.lastBusTime.split(':');
    final endTotal = int.parse(lastParts[0]) * 60 + int.parse(lastParts[1]) - 30;

    final freq = route.frequencyMinutes + 5;
    final times = <TimeOfDay>[];
    while (h * 60 + m <= endTotal) {
      times.add(TimeOfDay(hour: h, minute: m));
      m += freq;
      while (m >= 60) { m -= 60; h++; }
    }
    return times;
  }

  int? _nextIndex(List<TimeOfDay> times) {
    final now = TimeOfDay.now();
    final nowMin = now.hour * 60 + now.minute;
    for (int i = 0; i < times.length; i++) {
      if (times[i].hour * 60 + times[i].minute >= nowMin) return i;
    }
    return null;
  }

  String _fmt(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Widget _buildDepartureList(List<TimeOfDay> times) {
    final nextIdx = _nextIndex(times);
    if (times.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('No departures available'),
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: times.length,
      itemBuilder: (_, i) {
        final t = times[i];
        final isNext = i == nextIdx;
        final isPast = nextIdx != null ? i < nextIdx : true;

        return Container(
          margin: const EdgeInsets.only(bottom: 6),
          decoration: BoxDecoration(
            color: isNext
                ? AppTheme.primaryPurple
                : isPast
                    ? AppTheme.accentLavender.withOpacity(0.4)
                    : AppTheme.accentLavender,
            borderRadius: BorderRadius.circular(10),
            border: isNext
                ? null
                : Border.all(
                    color: AppTheme.primaryPurple.withOpacity(0.15),
                    width: 0.5),
          ),
          child: ListTile(
            dense: true,
            leading: Icon(
              isNext
                  ? Icons.directions_bus
                  : isPast
                      ? Icons.check_circle_outline
                      : Icons.schedule,
              color: isNext
                  ? Colors.white
                  : isPast
                      ? Colors.grey
                      : AppTheme.primaryPurple,
              size: 20,
            ),
            title: Text(
              _fmt(t),
              style: TextStyle(
                fontSize: 16,
                fontWeight:
                    isNext ? FontWeight.bold : FontWeight.normal,
                color: isNext
                    ? Colors.white
                    : isPast
                        ? Colors.grey
                        : AppTheme.textDark,
              ),
            ),
            trailing: isNext
                ? Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text(
                      'NEXT',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  )
                : isPast
                    ? Text('Departed',
                        style: TextStyle(
                            color: Colors.grey.shade400, fontSize: 11))
                    : null,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final weekdayTimes =
        _selectedRoute != null ? _departures(_selectedRoute!) : <TimeOfDay>[];
    final weekendTimes = _selectedRoute != null
        ? _weekendDepartures(_selectedRoute!)
        : <TimeOfDay>[];
    final nextWeekday = _nextIndex(weekdayTimes);
    final nextWeekend = _nextIndex(weekendTimes);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppTheme.backgroundGradient),
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [

              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusMedium),
                      boxShadow: AppTheme.softShadow,
                    ),
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back_rounded),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Text('Timetable', style: AppTheme.headingMedium),
                ]),
              ),

              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMedium),
                    boxShadow: AppTheme.softShadow,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<BusRoute>(
                      value: _selectedRoute,
                      isExpanded: true,
                      icon: const Icon(Icons.expand_more),
                      items: _routes.map((r) {
                        return DropdownMenuItem(
                          value: r,
                          child: Row(children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: r.routeType == 'express'
                                    ? AppTheme.warningOrange
                                    : AppTheme.primaryPurple,
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(r.routeNumber,
                                  style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                                child: Text(r.routeName,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14))),
                          ]),
                        );
                      }).toList(),
                      onChanged: (r) => setState(() => _selectedRoute = r),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 12),

              if (_selectedRoute != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    _InfoChip(
                        icon: Icons.access_time,
                        label:
                            '${_selectedRoute!.firstBusTime} – ${_selectedRoute!.lastBusTime}'),
                    const SizedBox(width: 8),
                    _InfoChip(
                        icon: Icons.repeat,
                        label:
                            'Every ${_selectedRoute!.frequencyMinutes} min'),
                    const SizedBox(width: 8),
                    _InfoChip(
                        icon: _selectedRoute!.routeType == 'express'
                            ? Icons.flash_on
                            : Icons.directions_bus,
                        label: _selectedRoute!.routeType == 'express'
                            ? 'Express'
                            : 'Regular'),
                  ]),
                ),

              const SizedBox(height: 12),

              if (_selectedRoute != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: AppTheme.successGreen.withOpacity(0.12),
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusMedium),
                      border: Border.all(
                          color: AppTheme.successGreen.withOpacity(0.3),
                          width: 0.5),
                    ),
                    child: Row(children: [
                      Icon(Icons.directions_bus,
                          color: AppTheme.successGreen, size: 20),
                      const SizedBox(width: 10),
                      Expanded(
                        child: () {
                          final todayTimes = _isWeekend
                              ? weekendTimes
                              : weekdayTimes;
                          final nextI = _isWeekend ? nextWeekend : nextWeekday;
                          if (nextI == null) {
                            return Text('No more buses today',
                                style: TextStyle(
                                    color: AppTheme.successGreen,
                                    fontWeight: FontWeight.w500));
                          }
                          final next = todayTimes[nextI];
                          final nowMin = TimeOfDay.now().hour * 60 +
                              TimeOfDay.now().minute;
                          final diff =
                              next.hour * 60 + next.minute - nowMin;
                          return Text(
                            'Next bus at ${_fmt(next)} — in $diff min',
                            style: TextStyle(
                                color: AppTheme.successGreen,
                                fontWeight: FontWeight.w600,
                                fontSize: 14),
                          );
                        }(),
                      ),
                    ]),
                  ),
                ),

              const SizedBox(height: 12),

              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: AppTheme.accentLavender,
                  borderRadius:
                      BorderRadius.circular(AppTheme.radiusMedium),
                ),
                child: TabBar(
                  controller: _tabController,
                  indicator: BoxDecoration(
                    color: AppTheme.primaryPurple,
                    borderRadius:
                        BorderRadius.circular(AppTheme.radiusMedium),
                  ),
                  labelColor: Colors.white,
                  unselectedLabelColor: AppTheme.primaryPurple,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w600),
                  tabs: [
                    Tab(
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.work_outline, size: 16),
                            const SizedBox(width: 6),
                            Text(_isWeekend ? 'Weekday' : 'Weekday (today)'),
                          ]),
                    ),
                    Tab(
                      child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.weekend_outlined, size: 16),
                            const SizedBox(width: 6),
                            Text(_isWeekend ? 'Weekend (today)' : 'Weekend'),
                          ]),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    _buildDepartureList(weekdayTimes),
                    _buildDepartureList(weekendTimes),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.softShadow,
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: AppTheme.primaryPurple),
        const SizedBox(width: 5),
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: AppTheme.textDark)),
      ]),
    );
  }
}
