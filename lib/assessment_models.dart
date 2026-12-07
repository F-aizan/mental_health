import 'package:flutter/material.dart';

enum AssessmentType { phq9, gad7, ptsdCheckIn, moodCheckIn }

class AssessmentQuestion {
  final String text;
  final List<String> options;
  const AssessmentQuestion(this.text, this.options);
}

class AssessmentDefinition {
  final AssessmentType type;
  final String id;
  final String title;
  final String subtitle;
  final String note;
  final int maxPerQuestion;
  final List<AssessmentQuestion> questions;

  const AssessmentDefinition({
    required this.type,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.note,
    required this.maxPerQuestion,
    required this.questions,
  });

  int get maxScore => questions.length * maxPerQuestion;

  static const frequency = [
    'Not at all',
    'Several days',
    'More than half the days',
    'Nearly every day',
  ];

  static const impact = [
    'Not at all',
    'A little',
    'Moderately',
    'Quite a bit',
    'Extremely',
  ];

  static const phq9 = AssessmentDefinition(
    type: AssessmentType.phq9,
    id: 'phq9',
    title: 'Depression Screening (PHQ-9)',
    subtitle: '9 questions · About 3 minutes',
    note: 'Think about the last 2 weeks. This is a screening tool, not a diagnosis.',
    maxPerQuestion: 3,
    questions: [
      AssessmentQuestion('Little interest or pleasure in doing things?', frequency),
      AssessmentQuestion('Feeling down, depressed, or hopeless?', frequency),
      AssessmentQuestion('Trouble falling or staying asleep, or sleeping too much?', frequency),
      AssessmentQuestion('Feeling tired or having little energy?', frequency),
      AssessmentQuestion('Poor appetite or overeating?', frequency),
      AssessmentQuestion('Feeling bad about yourself, or that you are a failure or have let yourself or your family down?', frequency),
      AssessmentQuestion('Trouble concentrating on things, such as reading or watching television?', frequency),
      AssessmentQuestion('Moving or speaking so slowly that other people could have noticed, or the opposite—being unusually fidgety or restless?', frequency),
      AssessmentQuestion('Thoughts that you would be better off dead or of hurting yourself in some way?', frequency),
    ],
  );

  static const gad7 = AssessmentDefinition(
    type: AssessmentType.gad7,
    id: 'gad7',
    title: 'Anxiety Screening (GAD-7)',
    subtitle: '7 questions · About 2 minutes',
    note: 'Think about the last 2 weeks. This is a screening tool, not a diagnosis.',
    maxPerQuestion: 3,
    questions: [
      AssessmentQuestion('Feeling nervous, anxious, or on edge?', frequency),
      AssessmentQuestion('Not being able to stop or control worrying?', frequency),
      AssessmentQuestion('Worrying too much about different things?', frequency),
      AssessmentQuestion('Trouble relaxing?', frequency),
      AssessmentQuestion('Being so restless that it is hard to sit still?', frequency),
      AssessmentQuestion('Becoming easily annoyed or irritable?', frequency),
      AssessmentQuestion('Feeling afraid, as if something awful might happen?', frequency),
    ],
  );

  // This is an original, non-validated check-in. It is NOT the PCL-5 or CPSS-5.
  static const ptsd = AssessmentDefinition(
    type: AssessmentType.ptsdCheckIn,
    id: 'ptsd_symptom_checkin',
    title: 'Trauma-related Stress Check-in',
    subtitle: '10 questions · About 4 minutes',
    note: 'Think about the past month and an upsetting or frightening experience. This is an informal check-in, not a validated PTSD test or diagnosis.',
    maxPerQuestion: 4,
    questions: [
      AssessmentQuestion('Unwanted memories of the upsetting experience came into your mind.', impact),
      AssessmentQuestion('You had upsetting dreams related to the experience.', impact),
      AssessmentQuestion('You felt as if the experience was happening again.', impact),
      AssessmentQuestion('You felt very upset when reminded of the experience.', impact),
      AssessmentQuestion('You avoided thoughts or feelings connected with the experience.', impact),
      AssessmentQuestion('You avoided people, places, activities, or situations that reminded you of it.', impact),
      AssessmentQuestion('You felt distant or cut off from other people.', impact),
      AssessmentQuestion('You had difficulty feeling positive emotions.', impact),
      AssessmentQuestion('You were unusually watchful, alert, or easily startled.', impact),
      AssessmentQuestion('The experience or its reminders interfered with daily life, school, work, or relationships.', impact),
    ],
  );

  // This is an original, non-validated mood-pattern check-in, not the MDQ/MDQ-A.
  static const mood = AssessmentDefinition(
    type: AssessmentType.moodCheckIn,
    id: 'mood_pattern_checkin',
    title: 'Mood Pattern Check-in',
    subtitle: '8 questions · About 3 minutes',
    note: 'Think about times when your mood or energy felt unusually different from your usual self. This is not the MDQ/MDQ-A and cannot diagnose bipolar disorder.',
    maxPerQuestion: 1,
    questions: [
      AssessmentQuestion('Have there been periods when you felt unusually energetic or active?', ['No', 'Yes']),
      AssessmentQuestion('Have there been periods when you needed much less sleep than usual and still felt energetic?', ['No', 'Yes']),
      AssessmentQuestion('Have there been periods when your thoughts seemed much faster than usual?', ['No', 'Yes']),
      AssessmentQuestion('Have there been periods when you talked much more or faster than usual?', ['No', 'Yes']),
      AssessmentQuestion('Have there been periods when you felt unusually confident or powerful?', ['No', 'Yes']),
      AssessmentQuestion('Have there been periods when you were more impulsive or took unusual risks?', ['No', 'Yes']),
      AssessmentQuestion('Have these changes happened during the same period of time?', ['No', 'Yes']),
      AssessmentQuestion('Have these changes caused problems at home, school, work, financially, or in relationships?', ['No', 'Yes']),
    ],
  );

  static List<AssessmentDefinition> forAge(int age) {
    // GAD-7 has adolescent validation; the depression questions are suitable
    // for an age-aware PHQ-style screen. PTSD and mood check-ins remain informal.
    if (age < 18) return [phq9, gad7, ptsd, mood];
    return [phq9, gad7, ptsd, mood];
  }

  String scoreLabel(int score) {
    if (type == AssessmentType.phq9) {
      if (score <= 4) return 'Minimal symptoms';
      if (score <= 9) return 'Mild symptoms';
      if (score <= 14) return 'Moderate symptoms';
      if (score <= 19) return 'Moderately severe symptoms';
      return 'Severe symptoms';
    }
    if (type == AssessmentType.gad7) {
      if (score <= 4) return 'Minimal symptoms';
      if (score <= 9) return 'Mild symptoms';
      if (score <= 14) return 'Moderate symptoms';
      return 'Severe symptoms';
    }
    return 'Check-in score: $score of $maxScore';
  }

  String resultGuidance(int score) {
    if (type == AssessmentType.phq9) {
      if (score < 5) return 'Your responses indicate few depressive symptoms in this screening. If you are still concerned, consider speaking with a qualified professional.';
      if (score < 10) return 'Your responses indicate mild depressive symptoms. Consider discussing how you have been feeling with someone you trust or a qualified professional.';
      return 'Your responses indicate symptoms worth discussing with a qualified mental-health professional. This score does not establish a diagnosis.';
    }
    if (type == AssessmentType.gad7) {
      if (score < 5) return 'Your responses indicate few anxiety symptoms in this screening. If you are still concerned, consider speaking with a qualified professional.';
      if (score < 10) return 'Your responses indicate mild anxiety symptoms. Consider using supportive coping strategies and discussing persistent concerns with a professional.';
      return 'Your responses indicate anxiety symptoms worth discussing with a qualified mental-health professional. This score does not establish a diagnosis.';
    }
    if (type == AssessmentType.ptsdCheckIn) {
      return 'This informal check-in has no validated clinical cutoff. If these experiences are distressing or affecting daily life, consider speaking with a trauma-informed mental-health professional.';
    }
    return 'This informal check-in does not diagnose bipolar disorder. If you notice recurring changes in sleep, energy, mood, or impulsivity, discuss them with a qualified mental-health professional.';
  }
}
