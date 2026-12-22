import 'package:mindcare_mentalwellness/notifications.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mindcare_mentalwellness/screens/chat_screen.dart';
import 'package:mindcare_mentalwellness/screens/counsellor_availability.dart';
import 'package:mindcare_mentalwellness/utils/check_chat.dart';
import 'first_screen.dart';

const Color counsellorPurple = Color(0xFF6558A5);
const Color counsellorLavender = Color(0xFF9285C9);
const Color counsellorBackground = Color(0xFFF7F6FC);

class CounsellorDashboard extends StatelessWidget {
  const CounsellorDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(body: Center(child: Text('Please log in again.')));
    }

    return Scaffold(
      backgroundColor: counsellorBackground,
      appBar: AppBar(
        backgroundColor: counsellorPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Counsellor Dashboard',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          NotificationBell(),
          SizedBox(width: 8),
          IconButton(
            tooltip: 'Logout',
            icon: const Icon(Icons.logout_rounded),
            onPressed: () async {
              try {
                await FirebaseAuth.instance.signOut();

                if (!context.mounted) return;

                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const FirstScreen()),
                  (route) => false,
                );
              } catch (e) {
                if (!context.mounted) return;

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Unable to log out. Please try again.'),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('Users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: counsellorPurple),
            );
          }

          if (snapshot.hasError ||
              !snapshot.hasData ||
              !snapshot.data!.exists) {
            return const Center(
              child: Text('Unable to load your counsellor profile.'),
            );
          }

          final profile = snapshot.data!.data()!;
          final role = profile['Role']?.toString() ?? '';
          final approval = profile['ApprovalStatus']?.toString() ?? 'Pending';

          if (role != 'Counsellor') {
            return const Center(
              child: Text('You do not have counsellor access.'),
            );
          }

          if (approval != 'Approved') {
            return _pendingApproval(
              context,
              profile['Name']?.toString() ?? 'Counsellor',
              approval,
            );
          }

          return _approvedDashboard(
            context,
            user.uid,
            profile['Name']?.toString() ?? 'Counsellor',
          );
        },
      ),
    );
  }

  Widget _pendingApproval(BuildContext context, String name, String approval) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(25),
              decoration: BoxDecoration(
                color: const Color(0xFFE9E5F6),
                borderRadius: BorderRadius.circular(25),
              ),
              child: const Icon(
                Icons.hourglass_top_rounded,
                color: counsellorPurple,
                size: 55,
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Welcome to Mental Wellness!',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF302B43),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Hello $name, your counsellor account is awaiting admin approval.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.black54,
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.12),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Text(
                'Status: $approval',
                style: const TextStyle(
                  color: Colors.deepOrange,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 15),
            const Text(
              'You will be able to access counsellor features once your account is approved.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.black45, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Widget _approvedDashboard(BuildContext context, String uid, String name) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('Appointments')
          .where('counsellorUid', isEqualTo: uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('Unable to load appointments.'));
        }

        final appointments = snapshot.data?.docs ?? [];

        final pending = appointments.where((doc) {
          return (doc.data()['status'] ?? 'Pending') == 'Pending';
        }).length;

        final confirmed = appointments.where((doc) {
          return (doc.data()['status'] ?? '') == 'Confirmed';
        }).length;

        return ListView(
          padding: const EdgeInsets.all(18),
          children: [
            // Welcome card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [counsellorPurple, counsellorLavender],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(22),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.psychology_rounded,
                    color: Colors.white,
                    size: 35,
                  ),
                  const SizedBox(height: 15),
                  Text(
                    'Welcome, $name!',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 7),
                  const Text(
                    'Make a difference in someone’s wellness journey.',
                    style: TextStyle(color: Colors.white70, fontSize: 13),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'Overview',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF302B43),
              ),
            ),

            const SizedBox(height: 15),

            _cardAction(
              context,
              'My Availability',
              Icons.calendar_month_rounded,
              () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const CounsellorAvailabilityScreen(),
                  ),
                );
              },
            ),

            Row(
              children: [
                Expanded(
                  child: _statCard(
                    'Total Appointments',
                    appointments.length.toString(),
                    Icons.calendar_month_rounded,
                    counsellorPurple,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _statCard(
                    'Pending',
                    pending.toString(),
                    Icons.pending_actions_rounded,
                    Colors.orange,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            _statCard(
              'Confirmed Appointments',
              confirmed.toString(),
              Icons.event_available_rounded,
              Colors.green,
            ),

            const SizedBox(height: 25),

            const Text(
              'My Appointments',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF302B43),
              ),
            ),

            const SizedBox(height: 14),

            if (snapshot.connectionState == ConnectionState.waiting)
              const Center(
                child: CircularProgressIndicator(color: counsellorPurple),
              )
            else if (appointments.isEmpty)
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  children: [
                    Icon(
                      Icons.event_busy_rounded,
                      size: 42,
                      color: counsellorLavender,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No appointments yet',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    SizedBox(height: 5),
                    Text(
                      'Your assigned appointments will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              )
            else
              ...appointments.map((doc) {
                return _appointmentCard(context, doc.id, doc.data());
              }),
          ],
        );
      },
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: counsellorPurple.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: color.withOpacity(0.12),
            child: Icon(icon, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF302B43),
                  ),
                ),
                Text(
                  title,
                  style: const TextStyle(color: Colors.black54, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _appointmentCard(
    BuildContext context,
    String appointmentId,
    Map<String, dynamic> data,
  ) {
    final rawDate = data['Date'];
    String date = 'Date unavailable';

    if (rawDate is Timestamp) {
      final value = rawDate.toDate();
      date =
          '${value.day.toString().padLeft(2, '0')}/'
          '${value.month.toString().padLeft(2, '0')}/'
          '${value.year}';
    } else if (rawDate != null) {
      date = rawDate.toString();
    }

    final time = data['Time']?.toString() ?? 'Not specified';

    final clientName =
        data['clientName']?.toString() ?? 'Client information unavailable';

    const statuses = <String>['Pending', 'Confirmed', 'Cancelled', 'Completed'];

    final rawStatus = data['status']?.toString() ?? 'Pending';
    final status = statuses.contains(rawStatus) ? rawStatus : 'Pending';

    Color statusColor;
    IconData statusIcon;

    switch (status) {
      case 'Confirmed':
        statusColor = Colors.green;
        statusIcon = Icons.check_circle_rounded;
        break;
      case 'Cancelled':
        statusColor = Colors.redAccent;
        statusIcon = Icons.cancel_rounded;
        break;
      case 'Completed':
        statusColor = Colors.blue;
        statusIcon = Icons.task_alt_rounded;
        break;
      default:
        statusColor = Colors.deepOrange;
        statusIcon = Icons.hourglass_top_rounded;
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 13),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        boxShadow: [
          BoxShadow(
            color: counsellorPurple.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Client information
          Row(
            children: [
              const CircleAvatar(
                radius: 21,
                backgroundColor: Color(0xFFE9E5F6),
                child: Icon(Icons.person_rounded, color: counsellorPurple),
              ),
              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  clientName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),

              if (canShowChat(data))
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                  padding: EdgeInsets.zero,
                  tooltip: 'Open appointment chat',
                  icon: const Icon(
                    Icons.chat,
                    color: Color(0xFF6558A5),
                    size: 21,
                  ),
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) =>
                            ChatScreen(appointmentId: appointmentId),
                      ),
                    );
                  },
                ),
            ],
          ),

          const Divider(height: 25),

          // Appointment date and time
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.calendar_today_rounded,
                size: 17,
                color: counsellorLavender,
              ),
              const SizedBox(width: 6),

              Expanded(
                child: Text(
                  date,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),

              const SizedBox(width: 8),

              const Icon(
                Icons.access_time_rounded,
                size: 17,
                color: counsellorLavender,
              ),
              const SizedBox(width: 6),

              Expanded(
                child: Text(
                  time,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),
          const Divider(height: 1),
          const SizedBox(height: 12),

          // Appointment status
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              const Text(
                'Appointment Status',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey,
                  fontWeight: FontWeight.w500,
                ),
              ),

              Container(
                padding: const EdgeInsets.only(left: 10, right: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.09),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: statusColor.withValues(alpha: 0.25),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(statusIcon, color: statusColor, size: 16),
                    const SizedBox(width: 5),

                    PopupMenuButton<String>(
                      tooltip: 'Change appointment status',
                      onSelected: (newStatus) async {
                        if (newStatus == status) return;

                        try {
                          await FirebaseFirestore.instance
                              .collection('Appointments')
                              .doc(appointmentId)
                              .update({
                                'status': newStatus,
                                'statusUpdatedAt': FieldValue.serverTimestamp(),
                                'statusUpdatedBy':
                                    FirebaseAuth.instance.currentUser?.uid,
                              });

                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Appointment status updated to $newStatus.',
                              ),
                              behavior: SnackBarBehavior.floating,
                            ),
                          );
                        } catch (e) {
                          if (!context.mounted) return;

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Unable to update appointment status.',
                              ),
                              backgroundColor: Colors.redAccent,
                            ),
                          );
                        }
                      },
                      itemBuilder: (context) {
                        return statuses.map((item) {
                          IconData icon;

                          switch (item) {
                            case 'Confirmed':
                              icon = Icons.check_circle;
                              break;
                            case 'Cancelled':
                              icon = Icons.cancel;
                              break;
                            case 'Completed':
                              icon = Icons.task_alt;
                              break;
                            default:
                              icon = Icons.hourglass_top;
                          }

                          return PopupMenuItem<String>(
                            value: item,
                            child: Row(
                              children: [
                                Icon(icon, size: 18),
                                const SizedBox(width: 10),
                                Text(item),
                              ],
                            ),
                          );
                        }).toList();
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 7,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              status,
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 3),
                            Icon(
                              Icons.arrow_drop_down_rounded,
                              color: statusColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Widget _cardAction(
  BuildContext context,
  String title,
  IconData icon,
  VoidCallback onTap,
) {
  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE8E4F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: const Color(0xFFEDE9F8),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, size: 27, color: const Color(0xFF6558A5)),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: Color(0xFF302B43),
            ),
          ),
        ],
      ),
    ),
  );
}
