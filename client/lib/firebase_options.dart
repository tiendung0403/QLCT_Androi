import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    return const FirebaseOptions(
      apiKey: 'AIzaSyCRe3S9e5nivEDaSz5rl5aFeWuB0PQkYlM',
      appId: '1:131697889866:web:422b051318ed962d2c4cb3',
      messagingSenderId: '131697889866',
      projectId: 'qlct-qlct',
      authDomain: 'qlct-qlct.firebaseapp.com',
      storageBucket: 'qlct-qlct.firebasestorage.app',
      measurementId: 'G-9R6DGV45NY',
    );
  }
}
