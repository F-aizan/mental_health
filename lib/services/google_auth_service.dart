import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  static final FirebaseAuth _auth = FirebaseAuth.instance;
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static final GoogleSignIn _googleSignIn = GoogleSignIn.instance;

  static Future<void>? _initialization;

  static Future<void> _initializeGoogle() async {
    _initialization ??= _googleSignIn.initialize();
    await _initialization!;
  }

  static Future<UserCredential> _authenticate() async {
    await _initializeGoogle();

    final GoogleSignInAccount googleUser = await _googleSignIn.authenticate();

    final GoogleSignInAuthentication googleAuth = googleUser.authentication;

    final String? idToken = googleAuth.idToken;

    if (idToken == null) {
      throw FirebaseAuthException(
        code: 'missing-google-id-token',
        message: 'Google did not return an authentication token.',
      );
    }

    final OAuthCredential credential = GoogleAuthProvider.credential(
      idToken: idToken,
    );

    return await _auth.signInWithCredential(credential);
  }

  // Google login: authenticate only.
  // Existing Firestore profile is checked by navigateByRole().
  static Future<UserCredential> signInWithGoogleForLogin() async {
    return await _authenticate();
  }

  // Google signup: create a Firestore profile for a new user.

  static Future<UserCredential> signInWithGoogleForSignup({
    required String role,
    required DateTime dob,
  }) async {
    if (role != 'Client' && role != 'Counsellor') {
      throw FirebaseAuthException(
        code: 'invalid-role',
        message: 'This account type cannot register publicly.',
      );
    }

    final UserCredential credential = await _authenticate();
    final User? user = credential.user;

    if (user == null) {
      throw FirebaseAuthException(
        code: 'user-not-found',
        message: 'Google authentication failed.',
      );
    }

    final userRef = _firestore.collection('Users').doc(user.uid);
    final userDoc = await userRef.get();

    final selectedDob = Timestamp.fromDate(
      DateTime(dob.year, dob.month, dob.day),
    );

    if (!userDoc.exists) {
      await userRef.set({
        'uid': user.uid,
        'Name': user.displayName ?? 'Google User',
        'Email': user.email ?? '',
        'Role': role,
        'DOB': selectedDob,
        'CreatedAt': FieldValue.serverTimestamp(),
        'ApprovalStatus': role == 'Counsellor' ? 'Pending' : 'Approved',
      });
    } else {
      // Only fill DOB if it is missing.
      // Preserve the existing role and account information.
      final existingData = userDoc.data();

      if (existingData == null || existingData['DOB'] == null) {
        await userRef.update({'DOB': selectedDob});
      }
    }

    return credential;
  }

  static Future<void> signOutGoogle() async {
    await _auth.signOut();
    await _googleSignIn.signOut();
  }
}
