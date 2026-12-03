import 'package:firebase_auth/firebase_auth.dart';

abstract class Session {
  Future<String> ensureSignedIn();
}

class FirebaseSession implements Session {
  FirebaseSession(this._auth);

  final FirebaseAuth _auth;

  @override
  Future<String> ensureSignedIn() async {
    final current = _auth.currentUser;
    if (current != null) return current.uid;
    final credential = await _auth.signInAnonymously();
    return credential.user!.uid;
  }
}
