import 'dart:io';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:pdf/widgets.dart' show TableHelper;

class PdfService {
  /// Generate a PDF report of worker's log history
  static Future<void> generateWorkerLogHistory({
    required String workerId,
    required String workerName,
  }) async {
    // Fetch all logs for this worker across all dates
    final logsRef = FirebaseDatabase.instance.ref('/weighing_logs');
    final snapshot = await logsRef.get();

    List<Map<String, dynamic>> workerLogs = [];

    if (snapshot.exists) {
      final data = snapshot.value as Map<dynamic, dynamic>;
      
      // Iterate through all dates
      data.forEach((date, logs) {
        if (logs is Map) {
          logs.forEach((logKey, logData) {
            if (logData is Map && logData['farmer_id'] == workerId) {
              workerLogs.add({
                'date': date.toString(),
                'time': logData['timestamp'] ?? 0,
                'weight': logData['weight'] ?? 0,
                'device_id': logData['device_id'] ?? 'N/A',
              });
            }
          });
        }
      });
    }

    // Sort by timestamp descending
    workerLogs.sort((a, b) => (b['time'] as int).compareTo(a['time'] as int));

    // Calculate total weight
    double totalWeight = workerLogs.fold(
      0.0,
      (sum, log) => sum + (log['weight'] as num).toDouble(),
    );

    // Create PDF
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          // Header
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Tea Weighing Log History',
                  style: pw.TextStyle(
                    fontSize: 24,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.SizedBox(height: 8),
                pw.Text(
                  'Worker: $workerName',
                  style: pw.TextStyle(fontSize: 16),
                ),
                pw.Text(
                  'Worker ID: $workerId',
                  style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                ),
                pw.SizedBox(height: 4),
                pw.Text(
                  'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                ),
                pw.Divider(thickness: 2),
              ],
            ),
          ),

          pw.SizedBox(height: 16),

          // Summary
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.green50,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Total Entries',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      '${workerLogs.length}',
                      style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Total Weight',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      '${totalWeight.toStringAsFixed(2)} kg',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          pw.SizedBox(height: 24),

          // Table
          pw.Text(
            'Detailed Log History',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),

          if (workerLogs.isEmpty)
            pw.Text(
              'No weighing logs found for this worker.',
              style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey),
            )
          else
            TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.green700),
              cellAlignment: pw.Alignment.centerLeft,
              cellHeight: 30,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerLeft,
              },
              headers: ['Date', 'Time', 'Weight (kg)', 'Device'],
              data: workerLogs.map((log) {
                final timestamp = log['time'] as int;
                final dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
                return [
                  DateFormat('yyyy-MM-dd').format(dateTime),
                  DateFormat('HH:mm:ss').format(dateTime),
                  (log['weight'] as num).toStringAsFixed(2),
                  log['device_id'],
                ];
              }).toList(),
            ),
        ],
      ),
    );

    // Save and share PDF
    await Printing.layoutPdf(
      onLayout: (format) async => pdf.save(),
      name: 'worker_${workerId}_log_history_${DateFormat('yyyyMMdd').format(DateTime.now())}.pdf',
    );
  }

  /// Alternative method to save PDF to local storage
  static Future<File> saveWorkerLogHistoryToFile({
    required String workerId,
    required String workerName,
  }) async {
    final logsRef = FirebaseDatabase.instance.ref('/weighing_logs');
    final snapshot = await logsRef.get();

    List<Map<String, dynamic>> workerLogs = [];

    if (snapshot.exists) {
      final data = snapshot.value as Map<dynamic, dynamic>;
      
      data.forEach((date, logs) {
        if (logs is Map) {
          logs.forEach((logKey, logData) {
            if (logData is Map && logData['farmer_id'] == workerId) {
              workerLogs.add({
                'date': date.toString(),
                'time': logData['timestamp'] ?? 0,
                'weight': logData['weight'] ?? 0,
                'device_id': logData['device_id'] ?? 'N/A',
              });
            }
          });
        }
      });
    }

    workerLogs.sort((a, b) => (b['time'] as int).compareTo(a['time'] as int));

    double totalWeight = workerLogs.fold(
      0.0,
      (sum, log) => sum + (log['weight'] as num).toDouble(),
    );

    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(
                  'Tea Weighing Log History',
                  style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
                ),
                pw.SizedBox(height: 8),
                pw.Text('Worker: $workerName', style: pw.TextStyle(fontSize: 16)),
                pw.Text(
                  'Worker ID: $workerId',
                  style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey700),
                ),
                pw.Text(
                  'Generated: ${DateFormat('yyyy-MM-dd HH:mm').format(DateTime.now())}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
                ),
                pw.Divider(thickness: 2),
              ],
            ),
          ),
          pw.SizedBox(height: 16),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: pw.BoxDecoration(
              color: PdfColors.green50,
              borderRadius: pw.BorderRadius.circular(8),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      'Total Entries',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      '${workerLogs.length}',
                      style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'Total Weight',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      '${totalWeight.toStringAsFixed(2)} kg',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.green800,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 24),
          pw.Text(
            'Detailed Log History',
            style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 8),
          if (workerLogs.isEmpty)
            pw.Text(
              'No weighing logs found for this worker.',
              style: const pw.TextStyle(fontSize: 12, color: PdfColors.grey),
            )
          else
            TableHelper.fromTextArray(
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.green700),
              cellAlignment: pw.Alignment.centerLeft,
              cellHeight: 30,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerLeft,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerLeft,
              },
              headers: ['Date', 'Time', 'Weight (kg)', 'Device'],
              data: workerLogs.map((log) {
                final timestamp = log['time'] as int;
                final dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp * 1000);
                return [
                  DateFormat('yyyy-MM-dd').format(dateTime),
                  DateFormat('HH:mm:ss').format(dateTime),
                  (log['weight'] as num).toStringAsFixed(2),
                  log['device_id'],
                ];
              }).toList(),
            ),
        ],
      ),
    );

    // Save to device
    final output = await getTemporaryDirectory();
    final file = File(
      '${output.path}/worker_${workerId}_log_${DateFormat('yyyyMMdd_HHmmss').format(DateTime.now())}.pdf',
    );
    await file.writeAsBytes(await pdf.save());

    return file;
  }
}
