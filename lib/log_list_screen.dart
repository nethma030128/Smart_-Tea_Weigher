import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'themes/app_theme.dart'; // For theme

class LogListScreen extends StatefulWidget {
  const LogListScreen({super.key});

  @override
  State<LogListScreen> createState() => _LogListScreenState();
}

class _LogListScreenState extends State<LogListScreen> {
  DateTime _selectedDate = DateTime.now();

  // Parse timestamp values safely from various DB representations.
  int _parseTimestamp(dynamic t) {
    if (t == null) return 0;
    if (t is int) return t;
    if (t is double) return t.toInt();
    if (t is String) return int.tryParse(t) ?? 0;
    return 0;
  }

  // We need these refs to look up names
  final DatabaseReference _workersRef = FirebaseDatabase.instance.ref(
    '/workers',
  );
  final DatabaseReference _devicesRef = FirebaseDatabase.instance.ref(
    '/devices',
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

  // Helper to get device name from ID
  Future<String> _getDeviceName(String deviceId) async {
    final snapshot = await _devicesRef.child('$deviceId/location_name').get();
    if (snapshot.exists) {
      return snapshot.value.toString();
    }
    return 'Unknown Device';
  }

  @override
  Widget build(BuildContext context) {
    // Reference to the logs for the selected date
    DatabaseReference logRef = FirebaseDatabase.instance.ref(
      '/weighing_logs/${_getFormattedDate(_selectedDate)}',
    );

    return Container(
      color: AppTheme.lightGreen,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Date Selector Row
          LayoutBuilder(
            builder: (context, constraints) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Flexible(
                    flex: 2,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Weighing History',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                          ),
                          softWrap: true,
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'All logs for the selected day',
                          style: TextStyle(fontSize: 14, color: Colors.grey),
                          softWrap: true,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    flex: 1,
                    child: Align(
                      alignment: Alignment.topRight,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 130),
                        child: TextButton.icon(
                          icon: Icon(Icons.calendar_today, color: AppTheme.accentOrange, size: 18),
                          label: Text(
                            DateFormat('MMM d, yyyy').format(_selectedDate),
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: AppTheme.accentOrange,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                          onPressed: () => _selectDate(context),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          Divider(height: 30, color: Colors.grey[300]),

          // StreamBuilder to get the logs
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
                  return Center(
                    child: Text(
                      'No logs found for this date.',
                      style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                    ),
                  );
                }

                // Process the data
                Map<dynamic, dynamic> logsMap =
                    snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

                // Convert to a flat list, skipping any Logs_ID_ parent nodes
                List<Map<dynamic, dynamic>> logList = [];
                logsMap.forEach((key, value) {
                  // Skip Logs_ID_ nodes; store only individual log entries
                  if (!key.toString().startsWith('Logs_ID_') && value is Map) {
                    final Map<dynamic, dynamic> map = Map<dynamic, dynamic>.from(value);
                    map['key'] = key;
                    logList.add(map);
                  }
                });

                // Sort by timestamp (newest first) with null-safe parsing
                logList.sort((a, b) {
                  final int ta = _parseTimestamp(a['timestamp']);
                  final int tb = _parseTimestamp(b['timestamp']);
                  return tb.compareTo(ta);
                });

                return ListView.builder(
                  itemCount: logList.length,
                  itemBuilder: (context, index) {
                    Map<dynamic, dynamic> log = logList[index];
                    String farmerId = log['farmer_id'] ?? 'N/A';
                    String deviceId = log['device_id'] ?? 'N/A';
                    String weight = log['weight']?.toString() ?? '0';
                    int timestamp = _parseTimestamp(log['timestamp']);

                    String formattedTime = 'No timestamp';
                    if (timestamp != 0) {
                      // Detect if timestamp is milliseconds or seconds
                      DateTime dt;
                      if (timestamp > 1000000000000) {
                        // Already milliseconds
                        dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
                      } else {
                        // Likely seconds
                        dt = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
                      }
                      formattedTime = DateFormat('hh:mm:ss a').format(dt);
                    }

                    return Card(
                      color: Colors.white,
                      elevation: 1,
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 22,
                              backgroundColor: AppTheme.primaryGreen.withValues(alpha: 0.12),
                              child: Text(
                                weight,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryGreen,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Textual content expands and wraps
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  FutureBuilder(
                                    future: _getFarmerName(farmerId),
                                    builder: (context, AsyncSnapshot<String> nameSnapshot) {
                                      String name = nameSnapshot.data ?? '...';
                                      return Text(
                                        name,
                                        style: const TextStyle(fontWeight: FontWeight.bold),
                                        softWrap: true,
                                        overflow: TextOverflow.visible,
                                      );
                                    },
                                  ),
                                  Text(
                                    'ID: $farmerId',
                                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                                  ),
                                  const SizedBox(height: 4),
                                  FutureBuilder(
                                    future: _getDeviceName(deviceId),
                                    builder: (context, AsyncSnapshot<String> deviceSnapshot) {
                                      String deviceName = deviceSnapshot.data ?? '...';
                                      return Text(
                                        'At $formattedTime on $deviceName',
                                        style: TextStyle(fontSize: 12, color: Colors.grey[800]),
                                        softWrap: true,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            // Trailing weight constrained to avoid overflow
                            ConstrainedBox(
                              constraints: const BoxConstraints(minWidth: 60),
                              child: Align(
                                alignment: Alignment.topRight,
                                child: Text(
                                  '$weight kg',
                                  style: TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.accentOrange,
                                  ),
                                  textAlign: TextAlign.right,
                                ),
                              ),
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
}
