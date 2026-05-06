import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:geolocator/geolocator.dart';
import 'services/pdf_service.dart';
import 'themes/app_theme.dart';

class ManageWorkersScreen extends StatefulWidget {
  const ManageWorkersScreen({super.key});

  @override
  State<ManageWorkersScreen> createState() => _ManageWorkersScreenState();
}

class _ManageWorkersScreenState extends State<ManageWorkersScreen> {
  final DatabaseReference _workersRef = FirebaseDatabase.instance.ref(
    '/workers',
  );

  // This function shows the popup dialog for adding/editing a worker
  void _showWorkerDialog({String? workerId, String? currentName}) async {
    final TextEditingController idController = TextEditingController(
      text: workerId,
    );
    final TextEditingController nameController = TextEditingController(
      text: currentName,
    );
    final TextEditingController phoneController = TextEditingController();

    // If we are editing, 'workerId' will not be null, so disable the ID field
    bool isEditing = workerId != null;

    // If editing, fetch existing phone (and refresh name if needed)
    if (isEditing) {
      try {
        final snap = await _workersRef.child(workerId).get();
        if (snap.exists && snap.value is Map) {
          final data = snap.value as Map<dynamic, dynamic>;
          if (data['phone_number'] != null) {
            phoneController.text = data['phone_number'].toString();
          }
          if (data['name'] != null) {
            nameController.text = data['name'].toString();
          }
        }
      } catch (_) {
        // ignore - optional helper data
      }
    }

    // Only fetch location when adding a new worker (not when editing)
    Position? position;
    if (!isEditing) {
      // Ensure location services are enabled
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location services are disabled. Please enable GPS.')),
          );
        }
        return;
      }

      // Check/request permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are denied. Cannot capture worker location.')),
          );
        }
        return;
      }

      try {
        position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to get location: $e')),
          );
        }
        return;
      }
    }

    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            // helper to re-capture location
            Future<void> recapture() async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                final pos = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
                setState(() {
                  position = pos;
                });
              } catch (e) {
                if (mounted) {
                  messenger.showSnackBar(SnackBar(content: Text('Failed to get location: $e')));
                }
              }
            }

            return AlertDialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              title: Text(isEditing ? 'Edit Worker' : 'Add New Worker'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: idController,
                    enabled: !isEditing, // Disable if editing
                    decoration: const InputDecoration(
                      labelText: 'Farmer ID (e.g., 1234)',
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Farmer Name'),
                  ),
                  const SizedBox(height: 8),
                  TextField(
                    controller: phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone Number (e.g. +94771234567)'),
                  ),
                  const SizedBox(height: 12),
                  if (!isEditing) ...[
                    const Text('Captured location:', style: TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    if (position != null)
                      Text('Lat: ${position!.latitude.toStringAsFixed(6)}, Lon: ${position!.longitude.toStringAsFixed(6)}')
                    else
                      const Text('No location captured'),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        ElevatedButton(
                          onPressed: () async => await recapture(),
                          child: const Text('Re-capture'),
                        ),
                        const SizedBox(width: 8),
                        TextButton(
                          onPressed: () async => await recapture(),
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
              actions: [
                TextButton(
                  child: const Text('Cancel'),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  ),
                  child: const Text('Save'),
                  onPressed: () {
                    String id = idController.text.trim();
                    String name = nameController.text.trim();

                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);

                    if (id.isEmpty || name.isEmpty) {
                      messenger.showSnackBar(const SnackBar(content: Text('Please provide both ID and name.')));
                      return;
                    }

                    if (isEditing) {
                      // Update name and phone if provided
                      final Map<String, dynamic> updateData = {'name': name};
                      if (phoneController.text.trim().isNotEmpty) {
                        updateData['phone_number'] = phoneController.text.trim();
                      }

                      _workersRef.child(id).update(updateData).then((_) {
                        if (!mounted) return;
                        messenger.showSnackBar(const SnackBar(content: Text('Worker updated!')));
                        navigator.pop();
                      }).catchError((error) {
                        if (!mounted) return;
                        messenger.showSnackBar(SnackBar(content: Text('Failed to update: $error')));
                      });
                    } else {
                      if (position == null) {
                        messenger.showSnackBar(const SnackBar(content: Text('Location not available. Cannot add worker.')));
                        return;
                      }

                      final Map<String, dynamic> payload = {
                        'name': name,
                        'home_gps_location': {
                          'latitude': position!.latitude,
                          'longitude': position!.longitude,
                        },
                      };
                      if (phoneController.text.trim().isNotEmpty) {
                        payload['phone_number'] = phoneController.text.trim();
                      }

                      _workersRef.child(id).set(payload).then((_) {
                        if (!mounted) return;
                        messenger.showSnackBar(const SnackBar(content: Text('Worker added!')));
                        navigator.pop();
                      }).catchError((error) {
                        if (!mounted) return;
                        messenger.showSnackBar(SnackBar(content: Text('Failed to add worker: $error')));
                      });
                    }
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }

  // This function handles deleting a worker
  void _deleteWorker(String workerId) {
    // This is the DELETE command
    final messenger = ScaffoldMessenger.of(context);
    _workersRef
        .child(workerId)
        .remove()
        .then((_) {
          if (!mounted) return;
          messenger.showSnackBar(const SnackBar(content: Text('Worker deleted!')));
        })
        .catchError((error) {
          if (!mounted) return;
          messenger.showSnackBar(SnackBar(content: Text('Failed to delete: $error')));
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 1. READ the list of workers
      body: StreamBuilder(
        stream: _workersRef.onValue,
        builder: (context, AsyncSnapshot<DatabaseEvent> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (!snapshot.hasData || snapshot.data!.snapshot.value == null) {
            return const Center(child: Text('No workers found.'));
          }

          Map<dynamic, dynamic> workersMap =
              snapshot.data!.snapshot.value as Map<dynamic, dynamic>;

          return ListView.builder(
            itemCount: workersMap.length,
            itemBuilder: (context, index) {
              String workerId = workersMap.keys.elementAt(index);
              Map<dynamic, dynamic> workerData =
                  workersMap[workerId] as Map<dynamic, dynamic>;
              String workerName = workerData['name'] ?? 'No Name';

              return Card(
                margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
                child: ListTile(
                  title: Text(workerName),
                  isThreeLine: true,
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ID: $workerId'),
                      if (workerData['phone_number'] != null)
                        Text('Phone: ${workerData['phone_number']}', style: const TextStyle(color: Colors.grey)),
                    ],
                  ),
                  // 2. EDIT by tapping
                  onTap: () => _showWorkerDialog(
                    workerId: workerId,
                    currentName: workerName,
                  ),
                  // 3. Actions: PDF export and DELETE
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // PDF export button
                      IconButton(
                        icon: Icon(Icons.picture_as_pdf, color: AppTheme.accentOrange),
                        tooltip: 'Generate PDF History',
                        onPressed: () async {
                          // Capture context before async
                          final messenger = ScaffoldMessenger.of(context);
                          messenger.showSnackBar(
                            const SnackBar(content: Text('Generating PDF...')),
                          );

                          try {
                            await PdfService.generateWorkerLogHistory(
                              workerId: workerId,
                              workerName: workerName,
                            );
                          } catch (e) {
                            messenger.showSnackBar(
                              SnackBar(content: Text('PDF generation failed: $e')),
                            );
                          }
                        },
                      ),
                      // Delete button
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        tooltip: 'Delete Worker',
                        onPressed: () => _deleteWorker(workerId),
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      // 4. ADD a new worker
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showWorkerDialog(),
        tooltip: 'Add New Worker',
        child: const Icon(Icons.add),
      ),
    );
  }
}
