import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for NearbyPick Admin App.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  // Web configuration - uses same project, admin web app
  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyCN4LpGuWy3wBhtWkRIES4t12GwiWZC6kI',
    appId: '1:800049861687:web:admin0000000000a95bb2',
    messagingSenderId: '800049861687',
    projectId: 'nearbypick',
    authDomain: 'nearbypick.firebaseapp.com',
    storageBucket: 'nearbypick.firebasestorage.app',
    databaseURL: 'https://nearbypick-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  // Android configuration - reuses user app config for same Firebase project
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCN4LpGuWy3wBhtWkRIES4t12GwiWZC6kI',
    appId: '1:800049861687:android:4ce06f9ebda5a9afa95bb2',
    messagingSenderId: '800049861687',
    projectId: 'nearbypick',
    storageBucket: 'nearbypick.firebasestorage.app',
    databaseURL: 'https://nearbypick-default-rtdb.asia-southeast1.firebasedatabase.app',
  );

  // iOS configuration placeholder
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyCN4LpGuWy3wBhtWkRIES4t12GwiWZC6kI',
    appId: '1:800049861687:android:4ce06f9ebda5a9afa95bb2',
    messagingSenderId: '800049861687',
    projectId: 'nearbypick',
    storageBucket: 'nearbypick.firebasestorage.app',
    iosBundleId: 'com.nearbypick.admin',
  );
}
