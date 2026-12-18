// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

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
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for linux - '
          'you can reconfigure this by running the FlutterFire CLI again.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyA5wdWqDetSn3R1FGDM6doOWEp-OY-x6-Q',
    appId: '1:881526964182:web:05c15a057c4fc15d2dee77',
    messagingSenderId: '881526964182',
    projectId: 'zitaconecta',
    authDomain: 'zitaconecta.firebaseapp.com',
    storageBucket: 'zitaconecta.firebasestorage.app',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCS_oqta7lvNJnL9LNaRaRhCbVyLrCXxAE',
    appId: '1:881526964182:android:24633ca0ffc22b3f2dee77',
    messagingSenderId: '881526964182',
    projectId: 'zitaconecta',
    storageBucket: 'zitaconecta.firebasestorage.app',
  );
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyADkZRq7hd09hiNJIh9oy3cLkxdf5yZq-4',
    appId: '1:881526964182:ios:3826ffb9cb9e72912dee77',
    messagingSenderId: '881526964182',
    projectId: 'zitaconecta',
    storageBucket: 'zitaconecta.firebasestorage.app',
    iosClientId:
        '881526964182-6q2gj5rt5rddn6hqa9d2kif2amopjg3i.apps.googleusercontent.com',
    iosBundleId: 'com.example.flutterFirebaseLogin',
  );
  static const FirebaseOptions macos = FirebaseOptions(
    apiKey: 'AIzaSyADkZRq7hd09hiNJIh9oy3cLkxdf5yZq-4',
    appId: '1:881526964182:ios:3826ffb9cb9e72912dee77',
    messagingSenderId: '881526964182',
    projectId: 'zitaconecta',
    storageBucket: 'zitaconecta.firebasestorage.app',
    iosClientId:
        '881526964182-6q2gj5rt5rddn6hqa9d2kif2amopjg3i.apps.googleusercontent.com',
    iosBundleId: 'com.example.flutterFirebaseLogin',
  );

  static const FirebaseOptions windows = FirebaseOptions(
    apiKey: 'AIzaSyA5wdWqDetSn3R1FGDM6doOWEp-OY-x6-Q',
    appId: '1:881526964182:web:54ffd9e958ba62e12dee77',
    messagingSenderId: '881526964182',
    projectId: 'zitaconecta',
    authDomain: 'zitaconecta.firebaseapp.com',
    storageBucket: 'zitaconecta.firebasestorage.app',
  );
}
