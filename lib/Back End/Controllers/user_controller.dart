import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:ees_calculator/Back%20End/Models/user.dart' as user;
import 'package:firebase_auth/firebase_auth.dart';

enum SignInProblem { wrongDetails, tooManyAttempts, network, noProfile, other }

class SignInException implements Exception {
  const SignInException(this.problem);
  final SignInProblem problem;
}

class AuthService {
  // Looked up on use, because Firebase starts after the app does.
  FirebaseAuth get _auth => FirebaseAuth.instance;

  /// Throws [SignInException] when the person cannot be signed in.
  Future<user.User> signIn(String email, String password) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      final profile = await _loadProfile([email, credential.user?.email]);
      if (profile != null) return profile;
    } on FirebaseAuthException catch (e) {
      throw SignInException(switch (e.code) {
        'invalid-credential' ||
        'invalid-login-credentials' ||
        'wrong-password' ||
        'user-not-found' ||
        'invalid-email' ||
        'user-disabled' =>
          SignInProblem.wrongDetails,
        'too-many-requests' => SignInProblem.tooManyAttempts,
        'network-request-failed' => SignInProblem.network,
        _ => SignInProblem.other,
      });
    } on FirebaseException catch (e) {
      await signOut();
      throw SignInException(e.code == 'unavailable'
          ? SignInProblem.network
          : SignInProblem.other);
    }
    await signOut();
    throw const SignInException(SignInProblem.noProfile);
  }

  /// The person who is still signed in from last time, if any.
  Future<user.User?> restoreSession() async {
    final current = await _auth.authStateChanges().first;
    if (current == null) return null;
    return _loadProfile([current.email]);
  }

  Future<void> signOut() => _auth.signOut();

  Future<user.User?> _loadProfile(List<String?> emails) async {
    for (final email in emails.nonNulls.toSet()) {
      final result = await FirebaseFirestore.instance
          .collection('User')
          .where('email', isEqualTo: email)
          .limit(1)
          .get();
      if (result.docs.isNotEmpty) {
        final doc = result.docs.first;
        return user.User.fromMap(doc.data(), doc.id);
      }
    }
    return null;
  }
}
