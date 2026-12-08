import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'tests.dart';

const Color dashboardPurple = Color(0xFF6558A5);
const Color dashboardLavender = Color(0xFF9285C9);

/// Add this widget inside the body of your existing Home dashboard.
/// It does not replace your existing drawer, appointments, or navigation.
class AssessmentDashboardSection extends StatelessWidget {
  const AssessmentDashboardSection({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return const SizedBox.shrink();

    final stream = FirebaseFirestore.instance
        .collection('Users')
        .doc(user.uid)
        .collection('Assessments')
        .orderBy('completedAt', descending: true)
        .limit(3)
        .snapshots();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Your assessments', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            TextButton(
              onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const Tests())),
              child: const Text('Take a test', style: TextStyle(color: dashboardPurple)),
            ),
          ],
        ),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: stream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Text('Assessment history is temporarily unavailable.');
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: dashboardPurple));
            }
            final docs = snapshot.data?.docs ?? [];
            if (docs.isEmpty) {
              return Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: dashboardLavender.withValues(alpha: .2)),
                ),
                child: const Text('You have not completed an assessment yet. Your results will appear here after you save your first one.'),
              );
            }
            return Column(
              children: docs.map((doc) {
                final data = doc.data();
                final title = data['testName']?.toString() ?? 'Assessment';
                final score = data['score']?.toString() ?? '—';
                final max = data['maxScore']?.toString() ?? '—';
                final label = data['resultLabel']?.toString() ?? '';
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                  child: Row(
                    children: [
                      const CircleAvatar(backgroundColor: Color(0xFFEDEAF7),
                        child: Icon(Icons.insights_rounded, color: dashboardPurple)),
                      const SizedBox(width: 12),
                      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                        if (label.isNotEmpty) Text(label, style: const TextStyle(color: Colors.black54, fontSize: 12)),
                      ])),
                      Text('$score/$max', style: const TextStyle(color: dashboardPurple, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }).toList(),
            );
          },
        ),
      ],
    );
  }
}
