import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

class FirebaseAuthTokenProvider {
  Future<String?> call({bool forceRefresh = false}) async {
    if (Firebase.apps.isEmpty) return null;

    final auth = FirebaseAuth.instance;
    final user = await auth.authStateChanges().first;
    return user?.getIdToken(forceRefresh);
  }
}
