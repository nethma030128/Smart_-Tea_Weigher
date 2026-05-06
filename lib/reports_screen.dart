import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:fl_chart/fl_chart.dart';
import 'themes/app_theme.dart'; // For theme

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _showChart = true; // Toggle between chart and list view

  // This function will store the data we process
  Map<String, double> _farmerTotals = {};

  // We need a separate ref to look up names
  final DatabaseReference _workersRef = FirebaseDatabase.instance.ref(
    '/workers',
  );

  // Function to show the date picker
  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
      });
    }
  }

  // Helper to format the date string for the database path
  String _getFormattedDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  // Helper to get farmer name from ID
  Future<String> _getFarmerName(String farmerId) async {
    final snapshot = await _workersRef.child('$farmerId/name').get();
    if (snapshot.exists) {
      return snapshot.value.toString();
    }
    return 'Unknown ID: $farmerId';
  }

  // Build the chart view
  Widget _buildChartView(List<MapEntry<String, double>> sortedEntries) {
    if (sortedEntries.isEmpty) {
      return const Center(
        child: Text(
          'No data to display in chart.',
          style: TextStyle(fontSize: 16, color: Colors.grey),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppTheme.cornerRadiusLarge),
          boxShadow: [AppTheme.softShadow],
        ),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: BarChart(
        BarChartData(
          alignment: BarChartAlignment.spaceAround,
          maxY: sortedEntries.first.value * 1.2, // Add some padding to the top
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (group, groupIndex, rod, rodIndex) {
                return BarTooltipItem(
                  '${rod.toY.toStringAsFixed(1)} kg',
                  const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                );
              },
            ),
          ),
          titlesData: FlTitlesData(
            show: true,
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (value, meta) {
                  if (value.toInt() >= 0 && value.toInt() < sortedEntries.length) {
                    return FutureBuilder(
                      future: _getFarmerName(sortedEntries[value.toInt()].key),
                      builder: (context, AsyncSnapshot<String> snapshot) {
                        String name = snapshot.data ?? '...';
                        return Padding(
                          padding: const EdgeInsets.only(top: 8.0),
                          child: Text(
                            name.length > 8 ? '${name.substring(0, 8)}...' : name,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey,
                            ),
                          ),
                        );
                      },
                    );
                  }
                  return const Text('');
                },
                reservedSize: 40,
              ),
            ),
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 40,
                getTitlesWidget: (value, meta) {
                  return Text(
                    '${value.toInt()}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  );
                },
              ),
            ),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
          ),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: sortedEntries.first.value / 5,
            getDrawingHorizontalLine: (value) {
              return FlLine(
                color: Colors.grey.withValues(alpha: 0.3),
                strokeWidth: 1,
              );
            },
          ),
          borderData: FlBorderData(
            show: true,
            border: Border.all(color: Colors.grey.withValues(alpha: 0.3)),
          ),
          barGroups: sortedEntries.asMap().entries.map((entry) {
            int index = entry.key;
            MapEntry<String, double> data = entry.value;
            return BarChartGroupData(
              x: index,
              barRods: [
                BarChartRodData(
                  toY: data.value,
                  color: AppTheme.primaryGreen,
                  width: 20,
                  borderRadius: BorderRadius.circular(4),
                  backDrawRodData: BackgroundBarChartRodData(
                    show: true,
                    toY: sortedEntries.first.value * 1.2,
                    color: Colors.grey.withValues(alpha: 0.1),
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
        ),
      ),
    );
  }

  // Build the list view (original implementation)
  Widget _buildListView(List<MapEntry<String, double>> sortedEntries) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView.builder(
        itemCount: sortedEntries.length,
        itemBuilder: (context, index) {
          String farmerId = sortedEntries[index].key;
          double totalWeight = sortedEntries[index].value;

          // Use a FutureBuilder to get the farmer's name
          return FutureBuilder(
            future: _getFarmerName(farmerId),
            builder: (context, AsyncSnapshot<String> nameSnapshot) {
              String name = nameSnapshot.data ?? 'Loading...';
              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(AppTheme.cornerRadiusMedium),
                  boxShadow: [AppTheme.softShadow],
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.primaryGreen,
                    child: Text(
                      '${index + 1}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  title: Text(
                    name,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  subtitle: Text('ID: $farmerId'),
                  trailing: Text(
                    '${totalWeight.toStringAsFixed(1)} kg',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Reference to the logs for the selected date
    DatabaseReference logRef = FirebaseDatabase.instance.ref(
      '/weighing_logs/${_getFormattedDate(_selectedDate)}',
    );

    return Column(
      // AppBar / Scaffold are provided by MainAppScreen to avoid duplicates.
      children: [
          // Header section with date picker
          Container(
            padding: const EdgeInsets.all(20),
            color: Colors.white,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Daily Report',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.grey,
                      ),
                    ),
                    TextButton.icon(
                      icon: Icon(Icons.calendar_today, color: AppTheme.primaryGreen),
                      label: Text(
                        DateFormat('MMM d, yyyy').format(_selectedDate),
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      onPressed: () => _selectDate(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                // View Toggle
                Row(
                  children: [
                    Expanded(
                      child: ToggleButtons(
                        isSelected: [_showChart, !_showChart],
                        onPressed: (index) {
                          setState(() {
                            _showChart = index == 0;
                          });
                        },
                        borderRadius: BorderRadius.circular(AppTheme.cornerRadiusSmall),
                        selectedColor: Colors.white,
                        fillColor: AppTheme.primaryGreen,
                        borderColor: Colors.grey[300],
                        selectedBorderColor: AppTheme.primaryGreen,
                        children: const [
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            child: Text('Chart View'),
                          ),
                          Padding(
                            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            child: Text('List View'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // StreamBuilder to get the logs for the selected date
          Expanded(
            child: StreamBuilder(
              stream: logRef.onValue,
              builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }
                if (!snapshot.hasData ||
                    snapshot.data!.snapshot.value == null) {
                  return const Center(
                    child: Text(
                      'No data found for this date.',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  );
                }

                // Process the data
                _farmerTotals = {};
                Map<dynamic, dynamic> logs =
                    snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

                logs.forEach((key, value) {
                  String farmerId = value['farmer_id'] ?? 'unknown';
                  double weight = (value['weight'] ?? 0.0).toDouble();

                  _farmerTotals[farmerId] =
                      (_farmerTotals[farmerId] ?? 0.0) + weight;
                });

                // Sort the map by weight (highest first)
                var sortedEntries = _farmerTotals.entries.toList()
                  ..sort((a, b) => b.value.compareTo(a.value));

                if (_showChart) {
                  return _buildChartView(sortedEntries);
                } else {
                  return _buildListView(sortedEntries);
                }
              },
            ),
          ),
        ],
    );
  }
}
