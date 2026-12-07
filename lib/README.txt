MENTAL WELLNESS APP - FILE INSTALLATION

Files:
- signup.dart
- assessment_models.dart
- assessment_screen.dart
- tests.dart
- assessment_dashboard_section.dart

1. Copy the Dart files into your lib folder. If your imports are organised into subfolders,
   adjust the relative imports accordingly.
2. Replace your signup.dart with this Signup widget. It writes DOB as a Firestore Timestamp
   into Users/{uid}, while preserving uid, Name, Email, Role and CreatedAt.
3. Add this import to your existing home.dart:
      import 'assessment_dashboard_section.dart';
4. Add this widget inside your existing Home dashboard body where you want the assessment
   history to appear:
      const AssessmentDashboardSection(),
   This is deliberately a section rather than a full home.dart replacement, so your existing
   drawer, appointments, bookings and other dashboard functionality are not removed.
5. Open the tests page using:
      Navigator.push(context, MaterialPageRoute(builder: (_) => const Tests()));
6. Ensure firebase_core, firebase_auth, cloud_firestore are already in pubspec.yaml and
   Firebase.initializeApp() is called before runApp().

FIRESTORE STRUCTURE
Users/{uid}
  uid, Name, Email, Role, DOB (Timestamp), CreatedAt
Users/{uid}/Assessments/{assessmentId}
  testId, testName, score, maxScore, resultLabel, completedAt, safetyFlag, instrumentType

IMPORTANT CLINICAL NOTES
- PHQ-9 and GAD-7 use their established 0-3 scoring bands.
- The trauma and mood pages are clearly labelled informal, original check-ins. They are NOT
  the PCL-5/CPSS-5 or MDQ/MDQ-A and have no validated clinical cutoff.
- A PHQ-9 response to item 9 triggers an additional safety message, but this is not a
  suicide-risk assessment.
- Do not use this app as a diagnostic or emergency-care replacement.
- Under-18 users may require parent/guardian consent and an age-appropriate safeguarding
  process. The 13+ gate in this example is a technical gate, not legal compliance.

SECURITY
These screens save results under the signed-in user's own Users/{uid}/Assessments path.
You MUST configure Firestore Security Rules so users can read/write only their own profile
and assessment records. Do not rely on client-side code for privacy enforcement.
The signup example only allows Client role; do not let users self-assign counsellor/admin
roles from the app. Assign privileged roles through a trusted admin/backend process.

POTENTIAL EXISTING-PROJECT ADJUSTMENTS
- If your home class is not named Home, change the import and constructor in signup.dart.
- If your project uses capitalised file names, use consistent exact casing.
- If your Flutter SDK does not support Color.withValues(alpha:), replace it with
  withOpacity(value), e.g. color.withOpacity(0.15).
