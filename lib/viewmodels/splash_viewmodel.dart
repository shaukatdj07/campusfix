import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../data/local/local_database.dart';
import '../firebase_options.dart';

enum InitStatus { loading, ready, failure }

class SplashViewModel extends ChangeNotifier {
  SplashViewModel(this._localDatabase);

  final LocalDatabase _localDatabase;

  InitStatus _status = InitStatus.loading;
  String? _errorMessage;

  InitStatus get status => _status;
  String? get errorMessage => _errorMessage;

  Future<void> initialize() async {
    _status = InitStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      await _localDatabase.init();
      _status = InitStatus.ready;
    } catch (e) {
      _status = InitStatus.failure;
      _errorMessage = 'CampusFix could not start. Check your connection '
          'and Firebase configuration, then try again.';
      debugPrint('Initialization failed: $e');
    }
    notifyListeners();
  }
}
