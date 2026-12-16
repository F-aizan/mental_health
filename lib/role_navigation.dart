
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'home.dart';
import 'counsellor_dashboard.dart';
import 'admin/admin_dashboard.dart';


Future<void> navigateByRole(BuildContext context) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    return;
  }

  try {
    // Fetch the logged-in user's Firestore profile.
    final doc = await FirebaseFirestore.instance
        .collection('Users')
        .doc(user.uid)
        .get();

    if (!context.mounted) return;

    // Check whether the user profile exists.
    if (!doc.exists || doc.data() == null) {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'User profile not found. Please contact the administrator.',
          ),
        ),
      );

      return;
    }

    final data = doc.data()!;
    final role = data['Role']?.toString().trim();

    Widget destination;

    // Navigate according to the user's role.
    switch (role) {
      case 'Admin':
        destination = const AdminDashboard();
        break;

      case 'Counsellor':
        destination = const CounsellorDashboard();
        break;

      case 'Client':
        destination = const Home();
        break;

      default:
        await FirebaseAuth.instance.signOut();

        if (!context.mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Invalid account role. Please contact the administrator.',
            ),
          ),
        );

        return;
    }

    if (!context.mounted) return;

    // Clear the login screen and previous navigation history.
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (context) => destination,
      ),
      (route) => false,
    );
  } on FirebaseException catch (e) {
    debugPrint('Firestore navigation error: ${e.message}');

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to connect to the server. Please check your internet connection and try again.',
        ),
      ),
    );
  } catch (e) {
    debugPrint('Navigation error: $e');

    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Something went wrong while verifying your account.',
        ),
      ),
    );
  }
}
