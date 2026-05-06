# iot_tea

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Lab: Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Cookbook: Useful Flutter samples](https://docs.flutter.dev/cookbook)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Phone OTP (Firebase) — testing & setup notes

This project now supports Phone OTP sign-in (Firebase) in the redesigned login screen.

To test and use Phone OTP locally:

1. Enable Phone provider in Firebase Console (Authentication → Sign-in method → Phone).
2. For development you should add at least one test phone number in the Firebase Console to avoid consuming SMS quota (Auth → Sign-in method → Phone → Add test phone number). Enter a phone number and a test code.
3. On Android, ensure your app SHA-1 is added to the Firebase project (Project Settings → Add Fingerprint) to allow verification using Google Play services.
4. On iOS, ensure proper APNs setup if you use silent push auto-retrieval (not required for manual SMS entry).
5. Web requires reCAPTCHA verification and is not covered by the mobile OTP UI in this demo.

Using the app UI:

- Enter a phone number in international format (e.g. +94123456789) and tap "Send OTP".
- When OTP is sent, the UI shows an entry field and a "Resend OTP" button.
- "Resend OTP" is rate-limited (60s cooldown) to prevent abuse. The button shows a countdown while disabled.

Notes:

- The app uses `FirebaseAuth.verifyPhoneNumber` under the hood. In production, make sure to follow Firebase's safety and quota recommendations.
- To fully enable production SMS delivery, configure your Firebase project's phone auth settings and provide any required app verification credentials.
