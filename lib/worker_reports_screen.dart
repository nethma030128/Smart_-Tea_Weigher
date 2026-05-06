import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'role_selection_screen.dart';
import 'themes/app_theme.dart';

class WorkerReportsScreen extends StatefulWidget {
  final String workerId;
  final String workerName;

  const WorkerReportsScreen({super.key, required this.workerId, required this.workerName});

  @override
  State<WorkerReportsScreen> createState() => _WorkerReportsScreenState();
}

class _WorkerReportsScreenState extends State<WorkerReportsScreen> {
  DateTime _selectedDate = DateTime.now();
  bool _showWeek = false;
  final DatabaseReference _devicesRef = FirebaseDatabase.instance.ref('/devices');
  final GlobalKey _chartKey = GlobalKey();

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

  Future<Map<String, double>> _computeWeekTotals() async {
    final Map<String, double> totals = {};
    final today = _selectedDate;
    for (int i = 6; i >= 0; i--) {
      final day = today.subtract(Duration(days: i));
      final dateKey = _getFormattedDate(day);
      final snap = await FirebaseDatabase.instance.ref('/weighing_logs/$dateKey').get();
      double sum = 0.0;
      if (snap.exists && snap.value != null) {
        final Map<dynamic, dynamic> logs = snap.value as Map<dynamic, dynamic>;
        logs.forEach((key, value) {
          // Skip Logs_ID_ nodes; sum only individual log entries
          if (!key.toString().startsWith('Logs_ID_') && value is Map) {
            if (value['farmer_id']?.toString() == widget.workerId) {
              sum += (value['weight'] ?? 0.0).toDouble();
            }
          }
        });
      }
      totals[dateKey] = sum;
    }
    return totals;
  }

  String _getFormattedDate(DateTime date) => DateFormat('yyyy-MM-dd').format(date);

  @override
  Widget build(BuildContext context) {
    final DatabaseReference logRef = FirebaseDatabase.instance.ref('/weighing_logs/${_getFormattedDate(_selectedDate)}');

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          tooltip: 'Back',
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('${widget.workerName} - Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export PDF',
            onPressed: () => _exportReportPdf(_selectedDate, _showWeek),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign out',
            onPressed: _signOut,
          ),
        ],
        backgroundColor: AppTheme.primaryGreen,
        elevation: 0,
      ),
      backgroundColor: AppTheme.lightGreen,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _showWeek ? 'Weekly Totals' : 'Daily Distribution',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen),
                ),
                TextButton.icon(
                  icon: Icon(Icons.calendar_today, color: AppTheme.primaryGreen),
                  label: Text(DateFormat('MMM d, yyyy').format(_selectedDate), style: TextStyle(color: AppTheme.primaryGreen, fontWeight: FontWeight.bold)),
                  onPressed: () => _selectDate(context),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                ToggleButtons(
                  isSelected: [_showWeek, !_showWeek],
                  onPressed: (idx) {
                    setState(() {
                      _showWeek = idx == 0;
                    });
                  },
                  children: const [
                    Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Week View')),
                    Padding(padding: EdgeInsets.symmetric(horizontal: 12), child: Text('Day View'))
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _showWeek
                  ? FutureBuilder<Map<String, double>>(
                      future: _computeWeekTotals(),
                      builder: (context, snap) {
                        if (snap.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                        if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
                        final Map<String, double>? weekTotals = snap.data;
                        if (weekTotals == null || weekTotals.isEmpty) return Center(child: Text('No data for the selected week.', style: TextStyle(color: Colors.grey[700])));

                        final labels = weekTotals.keys.toList();
                        final values = weekTotals.values.toList();
                        final max = values.reduce((a, b) => a > b ? a : b);
                        final totalWeek = values.fold(0.0, (sum, val) => sum + val);

                        return Card(
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 2,
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                  decoration: BoxDecoration(
                                    color: AppTheme.lightGreen,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Column(
                                    children: [
                                      Text('Weekly Total', style: TextStyle(color: Colors.grey[700], fontSize: 12)),
                                      const SizedBox(height: 4),
                                      Text('${totalWeek.toStringAsFixed(1)} kg', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: BarChart(
                                    BarChartData(
                                      alignment: BarChartAlignment.spaceAround,
                                      maxY: max * 1.3,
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
                                      barGroups: List.generate(values.length, (i) => BarChartGroupData(
                                        x: i,
                                        barRods: [
                                          BarChartRodData(
                                            toY: values[i],
                                            color: AppTheme.primaryGreen,
                                            width: 22,
                                            borderRadius: BorderRadius.circular(4),
                                            backDrawRodData: BackgroundBarChartRodData(
                                              show: true,
                                              toY: max * 1.3,
                                              color: Colors.grey.withValues(alpha: 0.1),
                                            ),
                                          )
                                        ],
                                      )),
                                      titlesData: FlTitlesData(
                                        bottomTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            getTitlesWidget: (value, meta) {
                                              final idx = value.toInt();
                                              if (idx < 0 || idx >= labels.length) return const Text('');
                                              final dateParts = labels[idx].split('-');
                                              return Padding(
                                                padding: const EdgeInsets.only(top: 8.0),
                                                child: Text('${dateParts[1]}-${dateParts[2]}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500)),
                                              );
                                            },
                                            reservedSize: 40,
                                          ),
                                        ),
                                        leftTitles: AxisTitles(
                                          sideTitles: SideTitles(
                                            showTitles: true,
                                            reservedSize: 50,
                                            getTitlesWidget: (value, meta) {
                                              return Text('${value.toInt()}', style: const TextStyle(fontSize: 11, color: Colors.grey));
                                            },
                                          ),
                                        ),
                                        topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                        rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                      ),
                                      gridData: FlGridData(
                                        show: true,
                                        drawVerticalLine: false,
                                        horizontalInterval: max / 5,
                                        getDrawingHorizontalLine: (value) {
                                          return FlLine(color: Colors.grey.withValues(alpha: 0.2), strokeWidth: 1);
                                        },
                                      ),
                                      borderData: FlBorderData(show: false),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      })
                  : StreamBuilder(
                      stream: logRef.onValue,
                      builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                        if (snapshot.hasError) return Center(child: Text('Error: ${snapshot.error}'));
                        if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                          return Center(child: Text('No logs for this date.', style: TextStyle(color: Colors.grey[700])));
                        }

                        Map<dynamic, dynamic> logs = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
                        final Map<String, double> deviceTotals = {};

                        logs.forEach((key, value) {
                          // Skip Logs_ID_ nodes; sum only individual log entries
                          if (!key.toString().startsWith('Logs_ID_') && value is Map) {
                            if (value['farmer_id']?.toString() == widget.workerId) {
                              final String deviceId = value['device_id']?.toString() ?? 'Unknown';
                              final double weight = (value['weight'] ?? 0.0).toDouble();
                              deviceTotals[deviceId] = (deviceTotals[deviceId] ?? 0.0) + weight;
                            }
                          }
                        });

                        if (deviceTotals.isEmpty) {
                          return Center(child: Text('No records found for ${widget.workerName} on this date.', style: TextStyle(color: Colors.grey[700])));
                        }

                        final total = deviceTotals.values.fold(0.0, (p, e) => p + e);
                        final sections = <PieChartSectionData>[];
                        final colors = [AppTheme.primaryGreen, AppTheme.secondaryGreen, AppTheme.accentOrange, Colors.teal, Colors.blueGrey];
                        int i = 0;
                        deviceTotals.forEach((device, weight) {
                          final double percentage = total > 0 ? (weight / total) * 100.0 : 0.0;
                          sections.add(PieChartSectionData(
                            color: colors[i % colors.length],
                            value: weight,
                            title: '${percentage.toStringAsFixed(1)}%',
                            radius: 100,
                            showTitle: true,
                            titleStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 2, color: Colors.black26)]),
                          ));
                          i += 1;
                        });

                        return Column(
                          children: [
                            Expanded(
                              child: Card(
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                elevation: 3,
                                child: Padding(
                                  padding: const EdgeInsets.all(16.0),
                                  child: Column(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                                        decoration: BoxDecoration(
                                          color: AppTheme.lightGreen,
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Column(
                                          children: [
                                            Text('Daily Total', style: TextStyle(color: Colors.grey[700], fontSize: 12)),
                                            const SizedBox(height: 4),
                                            Text('${total.toStringAsFixed(1)} kg', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      Expanded(
                                        child: RepaintBoundary(
                                          key: _chartKey,
                                          child: Stack(
                                            alignment: Alignment.center,
                                            children: [
                                              PieChart(
                                                PieChartData(
                                                  sections: sections,
                                                  centerSpaceRadius: 70,
                                                  sectionsSpace: 8,
                                                  borderData: FlBorderData(show: false),
                                                  pieTouchData: PieTouchData(enabled: true),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Card(
                              elevation: 1,
                              color: Colors.white,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: Padding(
                                padding: const EdgeInsets.all(16.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Device Breakdown', style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppTheme.primaryGreen)),
                                    const SizedBox(height: 12),
                                    ...deviceTotals.entries.map((e) {
                                      final idx = deviceTotals.keys.toList().indexOf(e.key);
                                      final color = colors[idx % colors.length];
                                      final percent = total > 0 ? (e.value / total) * 100 : 0.0;
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 8.0),
                                        child: Row(
                                          children: [
                                            Container(width: 16, height: 16, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(3))),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: FutureBuilder(
                                                future: _devicesRef.child('${e.key}/location_name').get(),
                                                builder: (context, snap) {
                                                  String name = e.key;
                                                  if (snap.hasData && snap.data!.value != null) {
                                                    name = snap.data!.value.toString();
                                                  }
                                                  return Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(name, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                                      const SizedBox(height: 2),
                                                      Text('${e.value.toStringAsFixed(1)} kg (${percent.toStringAsFixed(1)}%)', style: TextStyle(fontSize: 12, color: Colors.grey[600])),
                                                    ],
                                                  );
                                                },
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }),
                                  ],
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                          ],
                        );
                      }),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
        (route) => false,
      );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Sign out failed: $e')));
    }
  }

  Future<void> _exportReportPdf(DateTime selectedDate, bool isWeekView) async {
    try {
      final pw.Document doc = pw.Document();

      if (isWeekView) {
        final Map<String, double> weekTotals = await _computeWeekTotals();
        final totalWeek = weekTotals.values.fold(0.0, (sum, val) => sum + val);
        final labels = weekTotals.keys.toList();
        final values = weekTotals.values.toList();
        final data = List.generate(values.length, (i) {
          return [labels[i], values[i].toStringAsFixed(2)];
        });

        doc.addPage(pw.MultiPage(build: (pw.Context ctx) {
          return [
            pw.Header(level: 0, child: pw.Text('${widget.workerName} - Weekly Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
            pw.Text('Export Date: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 11)),
            pw.SizedBox(height: 12),
            pw.Text('Weekly Total: ${totalWeek.toStringAsFixed(2)} kg', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: ['Date', 'Total Weight (kg)'],
              data: data,
            ),
          ];
        }));
      } else {
        final DatabaseReference logRef = FirebaseDatabase.instance.ref('/weighing_logs/${_getFormattedDate(selectedDate)}');
        final snapshot = await logRef.get();

        if (!snapshot.exists || snapshot.value == null) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No logs for this date')));
          return;
        }

        Map<dynamic, dynamic> logs = snapshot.value as Map<dynamic, dynamic>;
        final Map<String, double> deviceTotals = {};

        logs.forEach((key, value) {
          // Skip Logs_ID_ nodes; sum only individual log entries
          if (!key.toString().startsWith('Logs_ID_') && value is Map) {
            if (value['farmer_id']?.toString() == widget.workerId) {
              final String deviceId = value['device_id']?.toString() ?? 'Unknown';
              final double weight = (value['weight'] ?? 0.0).toDouble();
              deviceTotals[deviceId] = (deviceTotals[deviceId] ?? 0.0) + weight;
            }
          }
        });

        if (deviceTotals.isEmpty) {
          if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No records for this date')));
          return;
        }

        final total = deviceTotals.values.fold(0.0, (p, e) => p + e);
        final data = deviceTotals.entries.map((e) {
          final percent = total > 0 ? (e.value / total) * 100 : 0.0;
          return [e.key, e.value.toStringAsFixed(2), percent.toStringAsFixed(1)];
        }).toList();

        doc.addPage(pw.MultiPage(build: (pw.Context ctx) {
          return [
            pw.Header(level: 0, child: pw.Text('${widget.workerName} - Daily Distribution Report', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
            pw.Text('Date: ${DateFormat('yyyy-MM-dd').format(selectedDate)}', style: const pw.TextStyle(fontSize: 11)),
            pw.Text('Export Date: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}', style: const pw.TextStyle(fontSize: 11)),
            pw.SizedBox(height: 12),
            pw.Text('Daily Total: ${total.toStringAsFixed(2)} kg', style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: ['Device', 'Weight (kg)', 'Percentage (%)'],
              data: data,
            ),
          ];
        }));
      }

      final String fileName = 'worker_report_${widget.workerId}_${_getFormattedDate(selectedDate)}.pdf';
      await Printing.sharePdf(bytes: await doc.save(), filename: fileName);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }
}

