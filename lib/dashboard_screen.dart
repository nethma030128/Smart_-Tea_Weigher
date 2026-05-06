import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'themes/app_theme.dart'; // To use AppTheme

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final DatabaseReference _latestRef = FirebaseDatabase.instance.ref(
    '/latest_reading',
  );

  // Reference to all logs — we'll filter client-side for the current week
  final DatabaseReference _weekLogsRef =
      FirebaseDatabase.instance.ref('/weighing_logs');

  @override
  Widget build(BuildContext context) {
    // Dashboard content is intended to be displayed inside the main
    // application's Scaffold (MainAppScreen). Do not create a nested
    // Scaffold here to avoid duplicate app bars. Return the page body
    // as a plain widget instead.
    return Container(
      color: const Color(0xFFF5F5F5),
      child: SingleChildScrollView(
        padding: EdgeInsets.all(AppTheme.spacingMedium),
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header info section
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(AppTheme.spacingLarge),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryGreen, Color(0xFF2E7D32)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(AppTheme.cornerRadiusLarge),
                  boxShadow: [AppTheme.mediumShadow],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Weekly Summary',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withValues(alpha: 0.8),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    SizedBox(height: AppTheme.spacingSmall),
                    Text(
                      'Week: ${DateFormat('MMM d').format(DateTime.now().subtract(const Duration(days: 6)))} - ${DateFormat('MMM d, yyyy').format(DateTime.now())}',
                      style: const TextStyle(
                        fontSize: 13,
                        color: Colors.white,
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),

              SizedBox(height: AppTheme.spacingLarge),

              // Live Weight Card
              StreamBuilder(
                stream: _latestRef.onValue,
                builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                  String liveWeight = "0.0";
                  String lastFarmer = "-";

                  if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                    Map<dynamic, dynamic> data =
                        snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                    liveWeight = data['weight']?.toString() ?? '0.0';
                    lastFarmer = data['farmer_id']?.toString() ?? '-';
                  }

                  return Container(
                    padding: EdgeInsets.all(AppTheme.spacingLarge),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTheme.cornerRadiusLarge),
                      boxShadow: [AppTheme.softShadow],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Live Weight',
                              style: TextStyle(
                                fontSize: 14,
                                color: Colors.grey[600],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            Container(
                              padding: EdgeInsets.symmetric(
                                horizontal: AppTheme.spacingSmall,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.green.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.fiber_manual_record,
                                      size: 8, color: Colors.green),
                                  SizedBox(width: 4),
                                  Text('Live',
                                      style: TextStyle(fontSize: 11, color: Colors.green)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: AppTheme.spacingMedium),
                        Text(
                          '$liveWeight kg',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                        ),
                        SizedBox(height: AppTheme.spacingSmall),
                        Text(
                          'Last reading from Farmer $lastFarmer',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[500],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),

              SizedBox(height: AppTheme.spacingLarge),

              // Stats Grid
              Text(
                'This Week Statistics',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),

              SizedBox(height: AppTheme.spacingMedium),

              StreamBuilder(
                stream: _weekLogsRef.onValue,
                builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                  double totalWeight = 0.0;
                  int totalWeighIns = 0;
                  final today = DateTime.now();
                  final weekStart = DateTime(today.year, today.month, today.day)
                      .subtract(const Duration(days: 6));

                  if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
                    Map<dynamic, dynamic> allLogs =
                        snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

                    for (var entry in allLogs.entries) {
                      final key = entry.key?.toString() ?? '';
                      DateTime? entryDate;
                      try {
                        entryDate = DateFormat('yyyy-MM-dd').parse(key);
                      } catch (_) {
                        continue;
                      }

                      if (entryDate.isBefore(weekStart) || entryDate.isAfter(today)) {
                        continue;
                      }

                      final dayLogs = entry.value as Map<dynamic, dynamic>?;
                      if (dayLogs == null) continue;

                      for (var log in dayLogs.values) {
                        totalWeighIns += 1;
                        totalWeight += (log['weight'] ?? 0.0).toDouble();
                      }
                    }
                  }

                  return Row(
                    children: [
                      Expanded(
                        child: _StatTile(
                          title: 'Total Weight',
                          value: '${totalWeight.toStringAsFixed(1)} kg',
                          icon: Icons.scale,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      SizedBox(width: AppTheme.spacingMedium),
                      Expanded(
                        child: _StatTile(
                          title: 'Weigh-ins',
                          value: '$totalWeighIns',
                          icon: Icons.shopping_bag,
                          color: AppTheme.secondaryGreen,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
    );
  }
}

// Simple stat tile widget for the dashboard
class _StatTile extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatTile({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppTheme.spacingMedium),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cornerRadiusMedium),
        boxShadow: [AppTheme.softShadow],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(AppTheme.cornerRadiusSmall),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          SizedBox(height: AppTheme.spacingMedium),
          Text(
            value,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          SizedBox(height: AppTheme.spacingSmall),
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

