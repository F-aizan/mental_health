
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'home.dart';
import 'counsellor_dashboard.dart';

Future<void> navigateByRole(BuildContext context) async {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) return;

  try {
    final document = await FirebaseFirestore.instance
        .collection('Users')
        .doc(user.uid)
        .get();

    if (!context.mounted) return;

    if (!document.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User profile not found.')),
      );
      return;
    }

    final data = document.data()!;
    final role = data['Role']?.toString() ?? 'Client';

    Widget destination;

    if (role == 'Counsellor') {
      destination = const CounsellorDashboard();
    } else {
      destination = const Home();
    }

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => destination),
      (route) => false,
    );
  } catch (e) {
    if (!context.mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Unable to load your account. Please try again.'),
      ),
    );
  }
}
