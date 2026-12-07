import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'assessment_models.dart';

const Color appPurple = Color(0xFF6558A5);
const Color appLavender = Color(0xFF9285C9);
const Color appBackground = Color(0xFFF7F6FC);

class AssessmentScreen extends StatefulWidget {
  final AssessmentDefinition assessment;
  const AssessmentScreen({super.key, required this.assessment});

  @override
  State<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends State<AssessmentScreen> {
  late final List<int?> answers;
  int current = 0;

  @override
  void initState() {
    super.initState();
    answers = List<int?>.filled(widget.assessment.questions.length, null);
  }

  Future<void> _finish() async {
    final a = widget.assessment;
    final score = answers.fold<int>(0, (sum, value) => sum + (value ?? 0));
    final q9Flag = a.type == AssessmentType.phq9 && (answers.length > 8) && (answers[8] ?? 0) > 0;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssessmentResultScreen(
          assessment: a,
          score: score,
          responses: answers.map((e) => e ?? 0).toList(),
          safetyFlag: q9Flag,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.assessment;
    final question = a.questions[current];
    final selected = answers[current];
    final progress = (current + 1) / a.questions.length;

    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appPurple,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(a.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600)),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Question ${current + 1} of ${a.questions.length}',
                          style: const TextStyle(color: appPurple, fontWeight: FontWeight.w600)),
                      Text('${(progress * 100).round()}%',
                          style: const TextStyle(color: Colors.black54)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      backgroundColor: appLavender.withValues(alpha: .2),
                      valueColor: const AlwaysStoppedAnimation(appPurple),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (current == 0)
                      Container(
                        padding: const EdgeInsets.all(14),
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: appLavender.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Text(a.note, style: const TextStyle(color: appPurple, height: 1.4)),
                      ),
                    Container(
                      padding: const EdgeInsets.all(22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(22),
                        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .05), blurRadius: 16, offset: const Offset(0, 6))],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.psychology_alt_rounded, color: appPurple, size: 30),
                          const SizedBox(height: 18),
                          Text(question.text,
                              style: const TextStyle(fontSize: 19, height: 1.4, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 18),
                          ...List.generate(question.options.length, (index) {
                            final isSelected = selected == index;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 9),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(13),
                                onTap: () => setState(() => answers[current] = index),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                                  decoration: BoxDecoration(
                                    color: isSelected ? appPurple.withValues(alpha: .1) : Colors.white,
                                    borderRadius: BorderRadius.circular(13),
                                    border: Border.all(color: isSelected ? appPurple : Colors.black12, width: isSelected ? 1.6 : 1),
                                  ),
                                  child: Row(
                                    children: [
                                      Icon(isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                                          color: isSelected ? appPurple : Colors.black38),
                                      const SizedBox(width: 12),
                                      Expanded(child: Text(question.options[index],
                                          style: TextStyle(fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal))),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: Row(
                children: [
                  if (current > 0)
                    Expanded(
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(foregroundColor: appPurple, padding: const EdgeInsets.symmetric(vertical: 15)),
                        onPressed: () => setState(() => current--),
                        child: const Text('Previous'),
                      ),
                    ),
                  if (current > 0) const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: appPurple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                      ),
                      onPressed: selected == null
                          ? null
                          : () {
                              if (current < a.questions.length - 1) {
                                setState(() => current++);
                              } else {
                                _finish();
                              }
                            },
                      child: Text(current == a.questions.length - 1 ? 'View results' : 'Continue'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class AssessmentResultScreen extends StatefulWidget {
  final AssessmentDefinition assessment;
  final int score;
  final List<int> responses;
  final bool safetyFlag;

  const AssessmentResultScreen({
    super.key,
    required this.assessment,
    required this.score,
    required this.responses,
    required this.safetyFlag,
  });

  @override
  State<AssessmentResultScreen> createState() => _AssessmentResultScreenState();
}

class _AssessmentResultScreenState extends State<AssessmentResultScreen> {
  bool saving = false;
  bool saved = false;
  String? saveError;

  Future<void> _save() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() => saveError = 'Please sign in again to save your result.');
      return;
    }
    setState(() { saving = true; saveError = null; });
    try {
      await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .collection('Assessments')
          .add({
        'testId': widget.assessment.id,
        'testName': widget.assessment.title,
        'score': widget.score,
        'maxScore': widget.assessment.maxScore,
        'resultLabel': widget.assessment.scoreLabel(widget.score),
        'completedAt': FieldValue.serverTimestamp(),
        'safetyFlag': widget.safetyFlag,
        'instrumentType': (widget.assessment.type == AssessmentType.ptsdCheckIn ||
                widget.assessment.type == AssessmentType.moodCheckIn)
            ? 'informal_checkin'
            : 'screening',
      });
      if (mounted) setState(() { saved = true; saving = false; });
    } catch (e) {
      if (mounted) setState(() { saveError = 'Could not save your result. Please check your connection and try again.'; saving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = widget.assessment;
    return Scaffold(
      backgroundColor: appBackground,
      appBar: AppBar(
        backgroundColor: appPurple,
        foregroundColor: Colors.white,
        title: const Text('Your results'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(22)),
              child: Column(
                children: [
                  const Icon(Icons.insights_rounded, color: appPurple, size: 42),
                  const SizedBox(height: 12),
                  Text(a.title, textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 18),
                  Text('${widget.score} / ${a.maxScore}',
                      style: const TextStyle(fontSize: 38, fontWeight: FontWeight.bold, color: appPurple)),
                  const SizedBox(height: 8),
                  Text(a.scoreLabel(widget.score),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 16),
                  Text(a.resultGuidance(widget.score),
                      textAlign: TextAlign.center, style: const TextStyle(height: 1.5, color: Colors.black87)),
                ],
              ),
            ),
            if (widget.safetyFlag) ...[
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF1F0),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Please take this response seriously',
                        style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
                    SizedBox(height: 8),
                    Text('You indicated thoughts of self-harm or that you might be better off dead. This questionnaire is not a suicide-risk assessment. Please tell a trusted person now and contact a qualified mental-health professional. If you may act on these thoughts or are in immediate danger, seek emergency help now. Do not stay alone.'),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            const Text('Important: Screening results are not a diagnosis and should not replace an assessment by a qualified professional.',
                style: TextStyle(color: Colors.black54, height: 1.4)),
            const SizedBox(height: 20),
            if (saved)
              Row(children: [Icon(Icons.check_circle, color: Colors.green), SizedBox(width: 8), Text('Result saved privately to your account.')])
            else
              ElevatedButton(
                onPressed: saving ? null : _save,
                style: ElevatedButton.styleFrom(backgroundColor: appPurple, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 15)),
                child: saving ? const CircularProgressIndicator(color: Colors.white) : const Text('Save result'),
              ),
            if (saveError != null) Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(saveError!, style: const TextStyle(color: Colors.red)),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () => Navigator.of(context).popUntil((route) => route.isFirst),
              child: const Text('Return to dashboard'),
            ),
          ],
        ),
      ),
    );
  }
}
