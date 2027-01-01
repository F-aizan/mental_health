import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'package:mindcare_mentalwellness/first_screen.dart';
import 'package:mindcare_mentalwellness/home.dart';
import 'admin/admin_dashboard.dart';
import 'counsellor_dashboard.dart';

const Color appPurple = Color(0xFF6558A5);
const Color appLavender = Color(0xFF9285C9);
const Color appBackground = Color(0xFFF7F6FC);

class StartupGate extends StatelessWidget {
  const StartupGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: appBackground,
            body: Center(child: CircularProgressIndicator(color: appPurple)),
          );
        }

        final user = authSnapshot.data;

        if (user == null) {
          return const FirstScreen();
        }

        return RoleGate(key: ValueKey(user.uid), uid: user.uid);
      },
    );
  }
}

class RoleGate extends StatefulWidget {
  final String uid;

  const RoleGate({super.key, required this.uid});

  @override
  State<RoleGate> createState() => _RoleGateState();
}

class _RoleGateState extends State<RoleGate> with WidgetsBindingObserver {
  late Future<String?> _roleFuture;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _roleFuture = _fetchRole();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<String?> _fetchRole() async {
    final userRef = FirebaseFirestore.instance
        .collection('Users')
        .doc(widget.uid);

    for (int attempt = 1; attempt <= 8; attempt++) {
      try {
        final doc = await userRef.get(const GetOptions(source: Source.server));

        if (doc.exists && doc.data() != null) {
          final data = doc.data()!;

          final role = data['Role']?.toString().trim();
          final approvalStatus = data['ApprovalStatus']?.toString().trim();

          debugPrint('Role fetch attempt $attempt: $role');

          if (role == 'Client' || role == 'Admin') {
            return role;
          }

          if (role == 'Counsellor') {
            return approvalStatus == 'Approved'
                ? 'Counsellor'
                : 'CounsellorPending';
          }
        }

        debugPrint('User profile or role not available yet.');
      } catch (e) {
        debugPrint('Role fetch error on attempt $attempt: $e');

        if (attempt == 8) {
          rethrow;
        }
      }

      if (attempt < 8) {
        await Future.delayed(const Duration(seconds: 1));
      }
    }

    return null;
  }

  void _refreshRole() {
    if (!mounted) return;

    setState(() {
      _roleFuture = _fetchRole();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshRole();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String?>(
      future: _roleFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: appBackground,
            body: Center(child: CircularProgressIndicator(color: appPurple)),
          );
        }

        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: appBackground,
            body: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to verify your account.'),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: _refreshRole,
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        switch (snapshot.data) {
          case 'Admin':
            return const AdminDashboard();

          case 'Counsellor':
          case 'CounsellorPending':
            return const CounsellorDashboard();

          case 'Client':
            return Home();

          default:
            return Scaffold(
              backgroundColor: appBackground,
              body: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Your account role could not be verified.'),
                    const SizedBox(height: 12),
                    ElevatedButton(
                      onPressed: () async {
                        await FirebaseAuth.instance.signOut();
                      },
                      child: const Text('Sign out'),
                    ),
                  ],
                ),
              ),
            );
        }
      },
    );
  }
}
