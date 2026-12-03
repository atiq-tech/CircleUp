import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Firebase client configuration for the registered CircleUp Android app.
/// These values identify the Firebase project and are safe to ship in the app.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('CircleUp Firebase is currently configured for Android.');
    }
    return android;
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCO8QwLPkzirJ1oVQ1lw2eOGSuyRXsZu9A',
    appId: '1:181692057855:android:0b2d38b12fc548278ae4ca',
    messagingSenderId: '181692057855',
    projectId: 'circleup-atiq-2026',
    storageBucket: 'circleup-atiq-2026.firebasestorage.app',
  );
}
