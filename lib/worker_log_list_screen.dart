import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'themes/app_theme.dart';
import 'worker_reports_screen.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
// note: don't need pdf.Pdf here

class WorkerLogListScreen extends StatefulWidget {
  final String workerId;
  final String workerName;

  const WorkerLogListScreen({
    super.key,
    required this.workerId,
    required this.workerName,
  });

  @override
  State<WorkerLogListScreen> createState() => _WorkerLogListScreenState();
}

class _WorkerLogListScreenState extends State<WorkerLogListScreen> {
  DateTime _selectedDate = DateTime.now();
  final DatabaseReference _devicesRef = FirebaseDatabase.instance.ref('/devices');

  // Parse timestamp values safely from various DB representations
  int _parseTimestamp(dynamic t) {
    if (t == null) return 0;
    if (t is int) return t;
    if (t is double) return t.toInt();
    if (t is String) return int.tryParse(t) ?? 0;
    return 0;
  }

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

  String _getFormattedDate(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  Future<String> _getDeviceName(String deviceId) async {
    final snapshot = await _devicesRef.child('$deviceId/location_name').get();
    if (snapshot.exists) {
      return snapshot.value.toString();
    }
    return 'Unknown Device';
  }

  @override
  Widget build(BuildContext context) {
    // Reference to logs for the selected date
    DatabaseReference logRef = FirebaseDatabase.instance.ref(
      '/weighing_logs/${_getFormattedDate(_selectedDate)}',
    );

    return Scaffold(
      backgroundColor: AppTheme.lightGreen,
      appBar: AppBar(
        title: Text('${widget.workerName}\'s Logs'),
        actions: [
          IconButton(
            icon: const Icon(Icons.pie_chart),
            tooltip: 'View Report',
            onPressed: () {
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => WorkerReportsScreen(workerId: widget.workerId, workerName: widget.workerName),
              ));
            },
          ),
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Export All Logs (PDF)',
            onPressed: _exportAllLogsPdf,
          ),
        ],
        backgroundColor: AppTheme.primaryGreen,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date Selector Row
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'My Weighing History',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.primaryGreen,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Worker ID: ${widget.workerId}',
                        style: const TextStyle(fontSize: 14, color: Colors.grey),
                      ),
                    ],
                  ),
                ),
                TextButton.icon(
                  icon: Icon(Icons.calendar_today, color: AppTheme.accentOrange, size: 18),
                  label: Text(
                    DateFormat('MMM d').format(_selectedDate),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppTheme.accentOrange,
                    ),
                  ),
                  onPressed: () => _selectDate(context),
                ),
              ],
            ),
            Divider(height: 30, color: Colors.grey[300]),

            // StreamBuilder to get logs filtered for this worker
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
                  if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
                    return Center(
                      child: Text(
                        'No logs found for this date.',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                    );
                  }

                  Map<dynamic, dynamic> logsMap =
                      snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

                  // Convert to a flat list, skipping Logs_ID_ nodes, and filter for this worker
                  List<Map<dynamic, dynamic>> logList = [];
                  logsMap.forEach((key, value) {
                    // Skip Logs_ID_ nodes; store only individual log entries
                    if (!key.toString().startsWith('Logs_ID_') && value is Map) {
                      final Map<dynamic, dynamic> map = Map<dynamic, dynamic>.from(value);
                      map['key'] = key;
                      // Filter for this worker only
                      if (map['farmer_id']?.toString() == widget.workerId) {
                        logList.add(map);
                      }
                    }
                  });

                  if (logList.isEmpty) {
                    return Center(
                      child: Text(
                        'No logs found for you on this date.',
                        style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                      ),
                    );
                  }

                  // Sort by timestamp (newest first)
                  logList.sort((a, b) {
                    final int ta = _parseTimestamp(a['timestamp']);
                    final int tb = _parseTimestamp(b['timestamp']);
                    return tb.compareTo(ta);
                  });

                  return ListView.builder(
                    itemCount: logList.length,
                    itemBuilder: (context, index) {
                      Map<dynamic, dynamic> log = logList[index];
                      String deviceId = log['device_id'] ?? 'N/A';
                      String weight = log['weight']?.toString() ?? '0';
                      int timestamp = _parseTimestamp(log['timestamp']);

                      String formattedTime = 'No timestamp';
                      if (timestamp != 0) {
                        DateTime dt;
                        if (timestamp > 1000000000000) {
                          dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
                        } else {
                          dt = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
                        }
                        formattedTime = DateFormat('hh:mm:ss a').format(dt);
                      }

                      return Card(
                        color: Colors.white,
                        elevation: 1,
                        margin: const EdgeInsets.symmetric(vertical: 8),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 28,
                                backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.12),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      weight,
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.primaryGreen,
                                      ),
                                    ),
                                    const Text(
                                      'kg',
                                      style: TextStyle(fontSize: 10, color: Colors.grey),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      formattedTime,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    FutureBuilder(
                                      future: _getDeviceName(deviceId),
                                      builder: (context, AsyncSnapshot<String> deviceSnapshot) {
                                        String deviceName = deviceSnapshot.data ?? '...';
                                        return Text(
                                          'Device: $deviceName',
                                          style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.check_circle,
                                color: AppTheme.accentOrange,
                                size: 24,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportAllLogsPdf() async {
    try {
      final DatabaseReference rootRef = FirebaseDatabase.instance.ref('/weighing_logs');
      final snapshot = await rootRef.get();
      if (!snapshot.exists || snapshot.value == null) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No logs available')));
        return;
      }

      Map<dynamic, dynamic> allLogs = snapshot.value as Map<dynamic, dynamic>;

      // Collect logs for this worker across dates
      final List<Map<String, dynamic>> rows = [];

      allLogs.forEach((dateKey, dateVal) {
        if (dateVal is Map) {
          dateVal.forEach((entryKey, entryVal) {
            if (entryVal is Map) {
              // Handle nested Logs_ID_<id> nodes
              if (entryKey.toString().startsWith('Logs_ID_')) {
                entryVal.forEach((innerKey, innerVal) {
                  if (innerVal is Map && innerVal['farmer_id']?.toString() == widget.workerId) {
                    rows.add({
                      'date': dateKey.toString(),
                      'time': innerVal['timestamp'],
                      'weight': innerVal['weight'] ?? 0.0,
                      'device': innerVal['device_id'] ?? 'N/A',
                    });
                  }
                });
              } else {
                if (entryVal['farmer_id']?.toString() == widget.workerId) {
                  rows.add({
                    'date': dateKey.toString(),
                    'time': entryVal['timestamp'],
                    'weight': entryVal['weight'] ?? 0.0,
                    'device': entryVal['device_id'] ?? 'N/A',
                  });
                }
              }
            }
          });
        }
      });

      if (rows.isEmpty) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('No logs found for this worker')));
        return;
      }

      // Sort by date/time
      rows.sort((a, b) {
        final ta = a['time'] is int ? a['time'] as int : 0;
        final tb = b['time'] is int ? b['time'] as int : 0;
        return tb.compareTo(ta);
      });

      final pw.Document doc = pw.Document();

      doc.addPage(pw.MultiPage(build: (pw.Context ctx) {
        return [
          pw.Header(level: 0, child: pw.Text('${widget.workerName} - Full Log History', style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold))),
          pw.Text('Export Date: ${DateFormat('yyyy-MM-dd').format(DateTime.now())}'),
          pw.SizedBox(height: 12),
          pw.TableHelper.fromTextArray(
            headers: ['Date', 'Time', 'Device', 'Weight (kg)'],
            data: rows.map((r) {
              // Format timestamp
              String timeStr = 'N/A';
              final t = r['time'];
              if (t != null && t is int && t != 0) {
                DateTime dt = t > 1000000000000 ? DateTime.fromMillisecondsSinceEpoch(t) : DateTime.fromMillisecondsSinceEpoch(t * 1000);
                timeStr = DateFormat('yyyy-MM-dd HH:mm:ss').format(dt);
              }
              return [r['date'].toString(), timeStr, r['device'].toString(), (r['weight'] as num).toStringAsFixed(2)];
            }).toList(),
          ),
        ];
      }));

      final String fileName = 'worker_full_logs_${widget.workerId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await Printing.sharePdf(bytes: await doc.save(), filename: fileName);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Export failed: $e')));
    }
  }
}
