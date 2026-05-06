import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:iot_tea/dashboard_screen.dart';
import 'package:iot_tea/log_list_screen.dart';
import 'package:iot_tea/manage_workers_screen.dart';
import 'package:iot_tea/map_screen.dart';
import 'package:iot_tea/reports_screen.dart';
import 'package:iot_tea/smart_weighing_screen.dart';
import 'themes/app_theme.dart';
import 'role_selection_screen.dart';

class MainAppScreen extends StatefulWidget {
  const MainAppScreen({super.key});

  @override
  State<MainAppScreen> createState() => _MainAppScreenState();
}

class _MainAppScreenState extends State<MainAppScreen> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  // Keep a simple history of previously selected tabs so back button
  // navigates to the last active tab instead of popping the whole app.
  final List<int> _tabHistory = [];

  // This title will change when you tap a bottom bar icon
  String _currentTitle = 'Dashboard';

  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;

  // The list of all your main pages
  static final List<Widget> _widgetOptions = <Widget>[
    DashboardScreen(),
    LogListScreen(),
    ReportsScreen(),
    MapScreen(),
    SmartWeighingScreen(),
    ManageWorkersScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: AppTheme.normalAnimation,
      vsync: this,
    );
    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeIn,
    ));
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // This function is called when you tap an icon
  void _onItemTapped(int index) {
    if (_selectedIndex != index) {
      // record the current tab so back can return to it
      _tabHistory.add(_selectedIndex);
      _animationController.reverse().then((_) {
        setState(() {
          _selectedIndex = index;
          // Update the title based on the selected index
          switch (index) {
            case 0:
              _currentTitle = 'Dashboard';
              break;
            case 1:
              _currentTitle = 'History';
              break;
            case 2:
              _currentTitle = 'Reports';
              break;
            case 3:
              _currentTitle = 'Map';
              break;
            case 4:
              _currentTitle = 'Smart Weighing';
              break;
            case 5:
              _currentTitle = 'Manage Workers';
              break;
          }
        });
        _animationController.forward();
      });
    }
  }

  // --- THIS IS THE NEW LOGOUT FUNCTION ---
  Future<void> _signOut() async {
    // Capture messenger before awaiting to avoid using BuildContext across async gaps
    final messenger = ScaffoldMessenger.of(context);
    try {
      // This single line signs the user out of Firebase
      await FirebaseAuth.instance.signOut();
      // After sign out, replace the entire navigation stack with the
      // role selection screen so users can choose Manager or Worker.
      if (mounted) {
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const RoleSelectionScreen()),
          (route) => false,
        );
      }
    } catch (e) {
      // Handle error, e.g., show a snackbar
      messenger.showSnackBar(
        SnackBar(content: Text('Error signing out: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // --- THIS IS THE NEW APPBAR WITH LOGOUT BUTTON ---
      appBar: AppBar(
        leading: _tabHistory.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  // Navigate back to the previous tab without recording history
                  if (_tabHistory.isNotEmpty) {
                    final previous = _tabHistory.removeLast();
                    setState(() {
                      _selectedIndex = previous;
                      switch (previous) {
                        case 0:
                          _currentTitle = 'Dashboard';
                          break;
                        case 1:
                          _currentTitle = 'History';
                          break;
                        case 2:
                          _currentTitle = 'Reports';
                          break;
                        case 3:
                          _currentTitle = 'Map';
                          break;
                        case 4:
                          _currentTitle = 'Smart Weighing';
                          break;
                        case 5:
                          _currentTitle = 'Manage Workers';
                          break;
                      }
                    });
                  }
                },
              )
            : null,
        title: Text(_currentTitle),
        // This is the main color from your theme
        backgroundColor: Theme.of(context).primaryColor,
        actions: [
          // This is the new button
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Sign Out',
            onPressed: () {
              // Ask the user to confirm before logging out
              showDialog(
                context: context,
                builder: (BuildContext dialogContext) {
                  return AlertDialog(
                    title: const Text('Sign Out'),
                    content: const Text('Are you sure you want to sign out?'),
                    actions: <Widget>[
                      TextButton(
                        child: const Text('Cancel'),
                        onPressed: () {
                          Navigator.of(dialogContext).pop(); // Close the dialog
                        },
                      ),
                      TextButton(
                        child: const Text('Sign Out'),
                        onPressed: () {
                          Navigator.of(dialogContext).pop(); // Close the dialog
                          _signOut(); // Call the sign-out function
                        },
                      ),
                    ],
                  );
                },
              );
            },
          ),
        ],
      ),

      // --- END OF NEW APPBAR ---
      body: FadeTransition(
        opacity: _fadeAnimation,
        child: IndexedStack(index: _selectedIndex, children: _widgetOptions),
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          gradient: AppTheme.cardGradient,
          boxShadow: [AppTheme.softShadow],
        ),
        child: BottomNavigationBar(
          // This makes the icons always show their text
          type: BottomNavigationBarType.shifting,
          backgroundColor: Colors.transparent,
          elevation: 0,
          items: const <BottomNavigationBarItem>[
            BottomNavigationBarItem(
              icon: Icon(Icons.dashboard),
              label: 'Dashboard',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.history), label: 'History'),
            BottomNavigationBarItem(
              icon: Icon(Icons.bar_chart),
              label: 'Reports',
            ),
            BottomNavigationBarItem(icon: Icon(Icons.map), label: 'Map'),
            BottomNavigationBarItem(icon: Icon(Icons.scale), label: 'Weighing'),
            BottomNavigationBarItem(icon: Icon(Icons.people), label: 'Workers'),
          ],
          currentIndex: _selectedIndex,
          selectedItemColor: AppTheme.primaryGreen,
          unselectedItemColor: Colors.grey[600],
          selectedIconTheme: const IconThemeData(size: 28),
          unselectedIconTheme: const IconThemeData(size: 24),
          onTap: _onItemTapped,
        ),
      ),
    );
  }
}
