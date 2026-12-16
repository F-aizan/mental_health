import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const Color notificationPurple = Color(0xFF6558A5);
const Color notificationLightPurple = Color(0xFF9285C9);
const Color notificationBackground = Color(0xFFF7F6FC);

class Notifications extends StatefulWidget {
  const Notifications({super.key});

  @override
  State<Notifications> createState() => _NotificationsState();
}

class _NotificationsState extends State<Notifications> {
  bool showUnreadOnly = false;
  bool isMarkingAll = false;

  final String? userId = FirebaseAuth.instance.currentUser?.uid;

  CollectionReference<Map<String, dynamic>> get notificationsRef =>
      FirebaseFirestore.instance.collection('Notifications');

  Future<void> markAsRead(String notificationId) async {
    try {
      await notificationsRef.doc(notificationId).update({
        'isRead': true,
        'readAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Mark notification as read error: $e');
    }
  }

  Future<void> markAllAsRead(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> documents,
  ) async {
    if (isMarkingAll) return;

    setState(() => isMarkingAll = true);

    try {
      final unreadDocuments = documents.where(
        (doc) => doc.data()['isRead'] != true,
      );

      final batch = FirebaseFirestore.instance.batch();

      for (final doc in unreadDocuments) {
        batch.update(doc.reference, {
          'isRead': true,
          'readAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    } catch (e) {
      debugPrint('Mark all as read error: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Unable to update notifications.')),
        );
      }
    } finally {
      if (mounted) {
        setState(() => isMarkingAll = false);
      }
    }
  }

  String formatTime(dynamic value) {
    if (value is! Timestamp) return 'Just now';

    final date = value.toDate();
    final now = DateTime.now();

    final difference = now.difference(date);

    if (difference.inMinutes < 1) return 'Just now';
    if (difference.inMinutes < 60) {
      return '${difference.inMinutes} minutes ago';
    }
    if (difference.inHours < 24) {
      return '${difference.inHours} hours ago';
    }
    if (difference.inDays == 1) return 'Yesterday';

    return '${date.day}/${date.month}/${date.year}';
  }

  IconData getNotificationIcon(String type) {
    switch (type.toLowerCase()) {
      case 'booking_submitted':
        return Icons.check_circle_outline_rounded;

      case 'appointment_confirmed':
        return Icons.calendar_month_rounded;
      case 'appointment_cancelled':
        return Icons.event_busy_rounded;
      case 'appointment_reminder':
        return Icons.alarm_rounded;
      case 'new_appointment':
        return Icons.calendar_today_rounded;
      case 'counsellor_approved':
        return Icons.verified_user_rounded;
      case 'counsellor_rejected':
        return Icons.person_off_rounded;
      case 'new_message':
        return Icons.message_rounded;
      default:
        return Icons.notifications_active_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (userId == null) {
      return const Scaffold(
        body: Center(child: Text('Please log in to view notifications.')),
      );
    }

    return Scaffold(
      backgroundColor: notificationBackground,
      appBar: AppBar(
        backgroundColor: notificationPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: const Text(
          'Notifications',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: notificationsRef.where('userId', isEqualTo: userId).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load notifications.'));
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: notificationPurple),
            );
          }

          final documents = snapshot.data?.docs.toList() ?? [];

          documents.sort((a, b) {
            final aDate = a.data()['createdAt'];
            final bDate = b.data()['createdAt'];

            final aTime = aDate is Timestamp ? aDate.millisecondsSinceEpoch : 0;
            final bTime = bDate is Timestamp ? bDate.millisecondsSinceEpoch : 0;

            return bTime.compareTo(aTime);
          });

          final unreadCount = documents
              .where((doc) => doc.data()['isRead'] != true)
              .length;

          final filteredDocuments = showUnreadOnly
              ? documents.where((doc) => doc.data()['isRead'] != true).toList()
              : documents;

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: const BoxDecoration(
                  color: notificationPurple,
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(24),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Stay updated',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 5),
                    const Text(
                      'Important updates about your wellness journey.',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        _filterButton(
                          'All',
                          !showUnreadOnly,
                          () => setState(() => showUnreadOnly = false),
                        ),
                        const SizedBox(width: 10),
                        _filterButton(
                          'Unread ($unreadCount)',
                          showUnreadOnly,
                          () => setState(() => showUnreadOnly = true),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent notifications',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: notificationPurple,
                      ),
                    ),
                    TextButton(
                      onPressed: unreadCount == 0 || isMarkingAll
                          ? null
                          : () => markAllAsRead(documents),
                      child: isMarkingAll
                          ? const SizedBox(
                              height: 16,
                              width: 16,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: notificationPurple,
                              ),
                            )
                          : const Text(
                              'Mark all as read',
                              style: TextStyle(
                                color: notificationPurple,
                                fontSize: 12,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: filteredDocuments.isEmpty
                    ? _emptyState()
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                        itemCount: filteredDocuments.length,
                        itemBuilder: (context, index) {
                          final doc = filteredDocuments[index];
                          final data = doc.data();

                          final title =
                              data['title']?.toString() ?? 'Notification';
                          final message = data['message']?.toString() ?? '';
                          final type = data['type']?.toString() ?? '';
                          final isRead = data['isRead'] == true;

                          return _notificationCard(
                            id: doc.id,
                            title: title,
                            message: message,
                            time: formatTime(data['createdAt']),
                            icon: getNotificationIcon(type),
                            isRead: isRead,
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filterButton(String label, bool selected, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(30),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? Colors.white : notificationLightPurple,
          borderRadius: BorderRadius.circular(30),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? notificationPurple : Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
        ),
      ),
    );
  }

  Widget _notificationCard({
    required String id,
    required String title,
    required String message,
    required String time,
    required IconData icon,
    required bool isRead,
  }) {
    return Card(
      elevation: 0,
      color: Colors.white,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: isRead ? null : () => markAsRead(id),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAE6F7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: notificationPurple),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: isRead ? FontWeight.w500 : FontWeight.bold,
                        color: const Color(0xFF302B3D),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      message,
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      time,
                      style: const TextStyle(
                        color: Colors.black45,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              if (!isRead)
                Container(
                  height: 9,
                  width: 9,
                  margin: const EdgeInsets.only(top: 5, left: 8),
                  decoration: const BoxDecoration(
                    color: notificationPurple,
                    shape: BoxShape.circle,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.notifications_none_rounded,
            size: 65,
            color: notificationLightPurple,
          ),
          const SizedBox(height: 12),
          const Text(
            'No notifications yet',
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: notificationPurple,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            showUnreadOnly
                ? 'You are all caught up!'
                : 'Your updates will appear here.',
            style: const TextStyle(color: Colors.black54, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

// Reusable notification bell for dashboard AppBars.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return const SizedBox.shrink();

    final stream = FirebaseFirestore.instance
        .collection('Notifications')
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
      builder: (context, snapshot) {
        final unreadCount =
            snapshot.data?.docs
                .where((doc) => doc.data()['isRead'] != true)
                .length ??
            0;

        return IconButton(
          tooltip: 'Notifications',
          onPressed: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const Notifications()),
            );
          },
          icon: Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_none_rounded, size: 27),
              if (unreadCount > 0)
                Positioned(
                  right: -5,
                  top: -5,
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    constraints: const BoxConstraints(
                      minWidth: 17,
                      minHeight: 17,
                    ),
                    decoration: const BoxDecoration(
                      color: Colors.red,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
