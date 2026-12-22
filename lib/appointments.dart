import 'package:material_ui/material_ui.dart';
import 'package:mindcare_mentalwellness/screens/chat_screen.dart';
import 'json_parser/firebase_parse.dart';

// Appointments Screen
class Appointments extends StatelessWidget {
  const Appointments({super.key});

  static const Color primary = Color(0xFF6558A5);
  static const Color secondary = Color(0xFF9285C9);
  static const Color background = Color(0xFFF7F6FC);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: primary,
        foregroundColor: Colors.white,
        title: const Text(
          'My Appointments',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
        ),
        centerTitle: true,
      ),

      body: StreamBuilder<List<parse_json>>(
        stream: get_data(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: primary),
            );
          }

          if (snapshot.hasError) {
            return _buildMessage(
              icon: Icons.error_outline_rounded,
              title: 'Unable to load appointments',
              subtitle: 'Please try again later.',
            );
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return _buildMessage(
              icon: Icons.calendar_month_rounded,
              title: 'No appointments yet',
              subtitle:
                  'Your booked counselling appointments will appear here.',
            );
          }

          final appointments = snapshot.data!;

          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              const Text(
                'Your Schedule',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF302B43),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${appointments.length} appointment${appointments.length == 1 ? '' : 's'} found',
                style: const TextStyle(color: Colors.grey, fontSize: 13),
              ),
              const SizedBox(height: 20),

              ...appointments.map((user) => builddata(user, context)),
            ],
          );
        },
      ),
    );
  }

  static Widget _buildMessage({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: const Color(0xFFE9E5F6),
                borderRadius: BorderRadius.circular(25),
              ),
              child: Icon(icon, color: primary, size: 45),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: Color(0xFF302B43),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ],
        ),
      ),
    );
  }
}

// Appointment Card
Widget builddata(parse_json user, BuildContext context) {
  final status = user.status.toString();

  Color statusColor;
  IconData statusIcon;

  switch (status.toLowerCase()) {
    case 'confirmed':
      statusColor = Colors.green;
      statusIcon = Icons.check_circle_rounded;
      break;

    case 'cancelled':
      statusColor = Colors.redAccent;
      statusIcon = Icons.cancel_rounded;
      break;

    case 'completed':
      statusColor = Colors.blue;
      statusIcon = Icons.task_alt_rounded;
      break;

    default:
      statusColor = Colors.orange;
      statusIcon = Icons.hourglass_top_rounded;
  }

  return Container(
    margin: const EdgeInsets.only(bottom: 16),
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      boxShadow: [
        BoxShadow(
          color: const Color(0xFF6558A5).withValues(alpha: 0.08),
          blurRadius: 12,
          offset: const Offset(0, 5),
        ),
      ],
    ),
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Counsellor details and chat button
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE9E5F6),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: const Icon(
                  Icons.person_rounded,
                  color: Color(0xFF6558A5),
                  size: 24,
                ),
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Counsellor',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      user.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF302B43),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 5),

              const Icon(
                Icons.verified_user_outlined,
                color: Color(0xFF9285C9),
                size: 21,
              ),

              if (user.canChat)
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
                            ChatScreen(appointmentId: user.appointmentId),
                      ),
                    );
                  },
                ),
            ],
          ),

          const Padding(
            padding: EdgeInsets.symmetric(vertical: 15),
            child: Divider(color: Color(0xFFEDEAF4)),
          ),

          // Date and time
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _appointmentDetail(
                  icon: Icons.calendar_month_rounded,
                  label: 'Date',
                  value: user.date.toString(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _appointmentDetail(
                  icon: Icons.access_time_rounded,
                  label: 'Time',
                  value: user.time.toString(),
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // Appointment status
          Row(
            children: [
              Icon(statusIcon, color: statusColor, size: 19),
              const SizedBox(width: 7),

              const Expanded(
                child: Text(
                  'Appointment Status',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),

              const SizedBox(width: 6),

              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: statusColor.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(statusIcon, color: statusColor, size: 14),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          status,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: statusColor,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget _appointmentDetail({
  required IconData icon,
  required String label,
  required String value,
}) {
  return Container(
    padding: const EdgeInsets.all(11),
    decoration: BoxDecoration(
      color: const Color(0xFFF7F6FC),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: const Color(0xFFE9E5F6),
            borderRadius: BorderRadius.circular(9),
          ),
          child: Icon(icon, color: const Color(0xFF6558A5), size: 17),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.grey,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Color(0xFF302B43),
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
