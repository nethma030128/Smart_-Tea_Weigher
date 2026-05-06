// ignore_for_file: file_names
// This legacy file has been replaced by `lib/auth_wrapper.dart` (lowercase).
// Kept as a placeholder for OSs or tools that rely on the old filename.

// Please import 'package:iot_tea/auth_wrapper.dart' or use
// the lowercase file in the project root.
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'role_selection_screen.dart';
import 'main_app_screen.dart';

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // User is logged in
        if (snapshot.hasData) {
          return const MainAppScreen();
        }
        // User is not logged in
        return const RoleSelectionScreen();
      },
    );
  }
}
