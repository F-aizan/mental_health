import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'assessment_models.dart';
import 'assessment_screen.dart';

class Tests extends StatelessWidget {
  const Tests({super.key});

  Future<int?> _getAge() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return null;
    final doc = await FirebaseFirestore.instance.collection('Users').doc(user.uid).get();
    final dob = doc.data()?['DOB'];
    if (dob is! Timestamp) return null;
    final date = dob.toDate();
    final today = DateTime.now();
    var age = today.year - date.year;
    if (today.month < date.month || (today.month == date.month && today.day < date.day)) age--;
    return age;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(backgroundColor: appPurple, foregroundColor: Colors.white, title: const Text('Assessments')),
      body: FutureBuilder<int?>(
        future: _getAge(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: appPurple));
          }
          if (snapshot.hasError || snapshot.data == null) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('We could not load your date of birth. Please sign out and sign in again, or contact support.'),
              ),
            );
          }
          final age = snapshot.data!;
          if (age < 13) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text('These assessments are currently available for users aged 13 and above. Please speak with a parent/guardian and qualified healthcare professional for an age-appropriate assessment.'),
              ),
            );
          }
          final assessments = AssessmentDefinition.forAge(age);
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: appLavender.withValues(alpha: .13), borderRadius: BorderRadius.circular(16)),
                child: Text(age < 18
                    ? 'Teen profile · $age years old\nChoose a check-in below. Results are private to your account.'
                    : 'Adult profile · $age years old\nChoose an assessment below. Results are private to your account.',
                    style: const TextStyle(color: appPurple, height: 1.4, fontWeight: FontWeight.w600)),
              ),
              const SizedBox(height: 16),
              ...assessments.map((assessment) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Card(
                  color: Colors.white,
                  elevation: 1,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  child: ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    leading: CircleAvatar(
                      backgroundColor: appLavender.withValues(alpha: .17),
                      child: Icon(_iconFor(assessment.type), color: appPurple),
                    ),
                    title: Text(assessment.title, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('${assessment.subtitle}\n${assessment.note}',
                          maxLines: 3, overflow: TextOverflow.ellipsis),
                    ),
                    isThreeLine: true,
                    trailing: const Icon(Icons.chevron_right, color: appPurple),
                    onTap: () => Navigator.push(context, MaterialPageRoute(
                      builder: (_) => AssessmentScreen(assessment: assessment),
                    )),
                  ),
                ),
              )),
            ],
          );
        },
      ),
    );
  }

  IconData _iconFor(AssessmentType type) {
    switch (type) {
      case AssessmentType.phq9: return Icons.sentiment_dissatisfied_rounded;
      case AssessmentType.gad7: return Icons.air_rounded;
      case AssessmentType.ptsdCheckIn: return Icons.health_and_safety_rounded;
      case AssessmentType.moodCheckIn: return Icons.mood_rounded;
    }
  }
}
