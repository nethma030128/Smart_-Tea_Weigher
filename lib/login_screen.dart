import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'widgets/app_button.dart';
import 'widgets/app_input.dart';
import 'themes/app_theme.dart';
import 'main_app_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

// Phone auth removed — email-only login screen

class _LoginScreenState extends State<LoginScreen> {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Email controllers
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  String _errorMessage = '';
  bool _isLoading = false;

  // Simple helper to show snackbars
  void _showMessage(String message, {Color? color}) {
    final scaffold = ScaffoldMessenger.of(context);
    scaffold.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
      ),
    );
  }

  Future<void> _signInWithEmail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });
    try {
      await _auth.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      // On success, clear sensitive fields and show a brief message
      if (mounted) {
        _onSignInSuccess();
      }
    } on FirebaseAuthException catch (e) {
      // Log the exact Firebase error code and message for diagnostics
      debugPrint('FirebaseAuth email sign-in failed: ${e.code} - ${e.message}');
      setState(() {
        _errorMessage = _mapAuthError(e.code, e.message);
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Phone auth removed: _startPhoneAuth deleted

  // Phone auth removed: _startResendCooldown deleted

  // Phone auth removed: _resendOtp deleted

  // Phone auth removed: _verifySmsCode deleted

  void _onSignInSuccess() {
    // Clear sensitive inputs and provide a short confirmation. Navigation is
    // handled by `AuthWrapper` which listens to Firebase auth state changes.
    _passwordController.clear();
    _emailController.clear();
    _showMessage('Signed in successfully', color: Colors.green);
    // Navigate to manager dashboard immediately
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (context) => const MainAppScreen()),
      );
    }
  }

  String _mapAuthError(String code, String? message) {
    // Map common FirebaseAuthException codes to friendly user messages.
    switch (code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled. Contact the administrator.';
      case 'user-not-found':
        return 'No user found for that email.';
      case 'wrong-password':
        return 'Incorrect password. Try again or reset your password.';
      case 'invalid-verification-code':
      case 'session-expired':
        return 'The verification code is invalid or has expired.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return message ?? 'Authentication failed. Please try again.';
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: AppTheme.spacingLarge,
        horizontal: AppTheme.spacingMedium,
      ),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryGreen, AppTheme.primaryGreen.withValues(alpha: 0.8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppTheme.cornerRadiusLarge),
        boxShadow: [AppTheme.mediumShadow],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.spa,
              size: 54,
              color: Colors.white,
            ),
          ),
          SizedBox(height: AppTheme.spacingMedium),
          Text(
            'Smart Tea Weigher',
            style: AppTheme.heading.copyWith(
              fontSize: 28,
              color: Colors.white,
            ),
          ),
          SizedBox(height: AppTheme.spacingSmall),
          Text(
            'Manager Portal',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.85),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.lightGreen,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppTheme.spacingLarge),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Header with gradient background
                  _buildHeader(),

                  SizedBox(height: AppTheme.spacingLarge),

                  SizedBox(height: AppTheme.spacingLarge),

                  // Email sign-in (phone auth removed)
                  Container(
                    padding: EdgeInsets.all(AppTheme.spacingLarge),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(AppTheme.cornerRadiusLarge),
                      boxShadow: [AppTheme.softShadow],
                    ),
                    child: Column(
                      children: [
                        AppInput(
                          controller: _emailController,
                          keyboardType: TextInputType.emailAddress,
                          labelText: 'Email Address',
                          prefixIcon: Icon(Icons.email_outlined, color: AppTheme.primaryGreen),
                        ),
                        SizedBox(height: AppTheme.spacingMedium),
                        AppInput(
                          controller: _passwordController,
                          obscureText: true,
                          labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outlined, color: AppTheme.primaryGreen),
                        ),
                        SizedBox(height: AppTheme.spacingMedium),
                        if (_errorMessage.isNotEmpty)
                          Container(
                            padding: EdgeInsets.all(AppTheme.spacingMedium),
                            decoration: BoxDecoration(
                              color: Colors.red.shade50,
                              borderRadius: BorderRadius.circular(AppTheme.cornerRadiusSmall),
                              border: Border.all(color: Colors.red.shade200),
                            ),
                            child: Text(
                              _errorMessage,
                              style: TextStyle(color: Colors.red.shade700, fontSize: 14),
                            ),
                          ),
                        if (_errorMessage.isNotEmpty) SizedBox(height: AppTheme.spacingMedium),
                        SizedBox(
                          width: double.infinity,
                          child: _isLoading
                              ? Padding(
                                  padding: const EdgeInsets.symmetric(vertical: 12),
                                  child: SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 3,
                                      valueColor: AlwaysStoppedAnimation<Color>(AppTheme.primaryGreen),
                                    ),
                                  ),
                                )
                              : AppButton(
                                  onPressed: _signInWithEmail,
                                  gradient: AppTheme.primaryGradient,
                                  child: Text(
                                    'Sign In',
                                    style: AppTheme.buttonText.copyWith(fontSize: 14),
                                  ),
                                ),
                        ),
                      ],
                    ),
                  ),

                  SizedBox(height: AppTheme.spacingLarge),

                  // Forgot password link
                  TextButton(
                    onPressed: () => _showMessage('Password reset not yet implemented.'),
                    child: Text(
                      'Forgot your password?',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),

                  
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
