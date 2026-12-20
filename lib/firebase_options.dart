import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;
    if (defaultTargetPlatform == TargetPlatform.android) {
      return android;
    }
    throw UnsupportedError(
      'Firebase qaabeyntiisa hadda waxaa loo diyaariyay Web iyo Android oo keliya.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyAe5W8nO8GPcd_5u0CpusLVQQl3e5yEGGA',
    appId: '1:617156596621:web:48993aa43e5199fa9b23c4',
    messagingSenderId: '617156596621',
    projectId: 'testexam-44060',
    authDomain: 'testexam-44060.firebaseapp.com',
    storageBucket: 'testexam-44060.firebasestorage.app',
    measurementId: 'G-RG6HCVPYNX',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCu6Ujnt3oEJJ447m25FTYpiCHx93s4Tpo',
    appId: '1:617156596621:android:d0a6df57b5b7aded9b23c4',
    messagingSenderId: '617156596621',
    projectId: 'testexam-44060',
    storageBucket: 'testexam-44060.firebasestorage.app',
  );
}
