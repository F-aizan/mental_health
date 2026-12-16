import 'package:mindcare_mentalwellness/notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:mindcare_mentalwellness/login.dart';

const Color adminPurple = Color(0xFF6558A5);
const Color adminLavender = Color(0xFF9285C9);
const Color adminBackground = Color(0xFFF7F6FC);

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const Login()),
        (route) => false,
      );
    } catch (e) {
      debugPrint('Logout error: $e');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to log out. Try again.')),
      );
    }
  }

  Future<void> _updateCounsellorApproval(
    BuildContext context,
    String uid,
    String status,
  ) async {
    try {
      await FirebaseFirestore.instance.collection('Users').doc(uid).update({
        'ApprovalStatus': status,
        'ApprovalUpdatedAt': FieldValue.serverTimestamp(),
        'ApprovalUpdatedBy': FirebaseAuth.instance.currentUser?.uid,
      });

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Counsellor $status successfully.')),
      );
    } catch (e) {
      debugPrint('Approval update error: $e');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not update counsellor approval.')),
      );
    }
  }

  Future<void> _cancelAppointment(
    BuildContext context,
    String appointmentId,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancel appointment?'),
        content: const Text(
          'Are you sure you want to cancel this appointment?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Keep'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Cancel appointment'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('Appointments')
          .doc(appointmentId)
          .update({
            'status': 'Cancelled',
            'statusUpdatedAt': FieldValue.serverTimestamp(),
            'statusUpdatedBy': FirebaseAuth.instance.currentUser?.uid,
          });

      if (!context.mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Appointment cancelled.')));
    } catch (e) {
      debugPrint('Appointment cancellation error: $e');

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to cancel this appointment.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please log in again.')));
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, adminSnapshot) {
        if (adminSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator(color: adminPurple)),
          );
        }

        if (adminSnapshot.hasError ||
            !adminSnapshot.hasData ||
            !adminSnapshot.data!.exists) {
          return const Scaffold(
            body: Center(child: Text('Unable to verify administrator.')),
          );
        }

        final profile = adminSnapshot.data!.data()!;

        if (profile['Role']?.toString() != 'Admin') {
          return const Scaffold(
            body: Center(child: Text('You do not have administrator access.')),
          );
        }

        final adminName = profile['Name']?.toString() ?? 'Administrator';

        return Scaffold(
          backgroundColor: adminBackground,
          appBar: AppBar(
            title: const Text(
              'Admin Dashboard',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            backgroundColor: adminPurple,
            foregroundColor: Colors.white,
            actions: [
              NotificationBell(),
              SizedBox(width: 8),
              IconButton(
                tooltip: 'Logout',
                onPressed: () => _logout(context),
                icon: const Icon(Icons.logout_rounded),
              ),
            ],
          ),
          body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: FirebaseFirestore.instance.collection('Users').snapshots(),
            builder: (context, usersSnapshot) {
              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: FirebaseFirestore.instance
                    .collection('Appointments')
                    .snapshots(),
                builder: (context, appointmentsSnapshot) {
                  if (usersSnapshot.hasError || appointmentsSnapshot.hasError) {
                    return const Center(
                      child: Text('Unable to load dashboard information.'),
                    );
                  }

                  if (!usersSnapshot.hasData || !appointmentsSnapshot.hasData) {
                    return const Center(
                      child: CircularProgressIndicator(color: adminPurple),
                    );
                  }

                  final users = usersSnapshot.data!.docs;
                  final appointments = appointmentsSnapshot.data!.docs;

                  final clients = users
                      .where((doc) => doc.data()['Role'] == 'Client')
                      .length;

                  final counsellors = users
                      .where((doc) => doc.data()['Role'] == 'Counsellor')
                      .length;

                  final pending = users.where((doc) {
                    final data = doc.data();
                    return data['Role'] == 'Counsellor' &&
                        data['ApprovalStatus'] != 'Approved' &&
                        data['ApprovalStatus'] != 'Rejected';
                  }).length;

                  return SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Welcome, $adminName',
                          style: const TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF302B43),
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'Manage users, counsellors and appointments.',
                          style: TextStyle(color: Colors.black54),
                        ),
                        const SizedBox(height: 22),

                        // Dashboard statistics.
                        GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.65,
                          children: [
                            _statCard(
                              'Clients',
                              clients,
                              Icons.people_alt_outlined,
                              Colors.blue,
                            ),
                            _statCard(
                              'Counsellors',
                              counsellors,
                              Icons.support_agent_rounded,
                              Colors.green,
                            ),
                            _statCard(
                              'Appointments',
                              appointments.length,
                              Icons.calendar_month_rounded,
                              Colors.orange,
                            ),
                            _statCard(
                              'Pending approvals',
                              pending,
                              Icons.pending_actions_rounded,
                              Colors.deepPurple,
                            ),
                          ],
                        ),

                        const SizedBox(height: 28),

                        _sectionTitle(
                          'Counsellor approval requests',
                          Icons.verified_user_outlined,
                        ),
                        const SizedBox(height: 12),

                        if (pending == 0)
                          _emptyCard('No pending counsellor requests.')
                        else
                          ...users
                              .where((doc) {
                                final data = doc.data();
                                return data['Role'] == 'Counsellor' &&
                                    data['ApprovalStatus'] != 'Approved' &&
                                    data['ApprovalStatus'] != 'Rejected';
                              })
                              .map((doc) {
                                final data = doc.data();

                                return _counsellorCard(
                                  context,
                                  uid: doc.id,
                                  name:
                                      data['Name']?.toString() ??
                                      'Unnamed counsellor',
                                  email:
                                      data['Email']?.toString() ?? 'No email',
                                  onApprove: () => _updateCounsellorApproval(
                                    context,
                                    doc.id,
                                    'Approved',
                                  ),
                                  onReject: () => _updateCounsellorApproval(
                                    context,
                                    doc.id,
                                    'Rejected',
                                  ),
                                );
                              }),

                        const SizedBox(height: 28),

                        _sectionTitle(
                          'Recent appointments',
                          Icons.event_note_rounded,
                        ),
                        const SizedBox(height: 12),

                        if (appointments.isEmpty)
                          _emptyCard('No appointments have been booked.')
                        else
                          ...appointments.take(10).map((doc) {
                            final data = doc.data();

                            return _appointmentCard(
                              context,
                              appointmentId: doc.id,
                              data: data,
                            );
                          }),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        );
      },
    );
  }

  Widget _statCard(String title, int count, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count.toString(),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: adminPurple),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Color(0xFF302B43),
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(message, style: const TextStyle(color: Colors.black54)),
    );
  }

  Widget _counsellorCard(
    BuildContext context, {
    required String uid,
    required String name,
    required String email,
    required VoidCallback onApprove,
    required VoidCallback onReject,
  }) {
    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              name,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text(email, style: const TextStyle(color: Colors.black54)),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onReject,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                    ),
                    child: const Text('Reject'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: onApprove,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: adminPurple,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Approve'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _appointmentCard(
    BuildContext context, {
    required String appointmentId,
    required Map<String, dynamic> data,
  }) {
    final clientName =
        data['userName']?.toString() ??
        data['clientName']?.toString() ??
        'Unknown client';

    final counsellorName =
        data['Counsellor Name']?.toString() ?? 'Not specified';

    final dateValue = data['Date'];
    String dateText = 'Date unavailable';

    if (dateValue is Timestamp) {
      final date = dateValue.toDate();
      dateText = '${date.day}/${date.month}/${date.year}';
    }

    final time = data['Time']?.toString() ?? 'Not specified';
    final status = data['status']?.toString() ?? 'Pending';

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              clientName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 5),
            Text('Counsellor: $counsellorName'),
            Text('Date: $dateText  |  Time: $time'),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: adminLavender.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: const TextStyle(
                      color: adminPurple,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Spacer(),
                if (status != 'Cancelled' && status != 'Completed')
                  TextButton(
                    onPressed: () => _cancelAppointment(context, appointmentId),
                    child: const Text(
                      'Cancel',
                      style: TextStyle(color: Colors.red),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
