
import 'package:material_ui/material_ui.dart';
import 'assessment_models.dart';
import 'assessment_screen.dart';
import 'PSTD.dart';
import 'bipolar.dart';
import 'depression.dart';

class Tests extends StatelessWidget {
  const Tests({super.key});

  final List<Map<String, dynamic>> tests = const [
    {
      "title": "Depression Screening",
      "subtitle": "PHQ-9",
      "description": "Understand symptoms related to low mood and depression.",
      "duration": "5 minutes",
      "icon": Icons.mood_bad_rounded,
      "color": Color(0xFFE9E2FF),
      "iconColor": Color(0xFF7657C8),
      "tag": "Mood",
      "page": "depression",
    },
    {
      "title": "Anxiety Screening",
      "subtitle": "GAD-7",
      "description": "Explore symptoms of anxiety, worry and nervousness.",
      "duration": "5 minutes",
      "icon": Icons.psychology_alt_rounded,
      "color": Color(0xFFDDF3F0),
      "iconColor": Color(0xFF319889),
      "tag": "Anxiety",
      "page": "anxiety",
    },
    {
      "title": "PTSD Screening",
      "subtitle": "PCL-5",
      "description": "Reflect on symptoms that may follow a traumatic experience.",
      "duration": "10 minutes",
      "icon": Icons.health_and_safety_rounded,
      "color": Color(0xFFFFE9D9),
      "iconColor": Color(0xFFE28B4C),
      "tag": "Wellbeing",
      "page": "ptsd",
    },
    {
      "title": "Bipolar Screening",
      "subtitle": "MDQ",
      "description": "Explore patterns of mood changes and elevated energy.",
      "duration": "5–10 minutes",
      "icon": Icons.bolt_rounded,
      "color": Color(0xFFFFE5ED),
      "iconColor": Color(0xFFD85D83),
      "tag": "Mood",
      "page": "bipolar",
    },
  ];

void openTest(BuildContext context, String page) {
  final assessments = {
    'depression': AssessmentDefinition.phq9,
    'anxiety': AssessmentDefinition.gad7,
    'ptsd': AssessmentDefinition.ptsd,
    'bipolar': AssessmentDefinition.mood,
  };

  final assessment = assessments[page.toLowerCase()];

  if (assessment == null) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Assessment not found.'),
      ),
    );
    return;
  }

  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => AssessmentScreen(
        assessment: assessment,
      ),
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FC),

      appBar: AppBar(
        title: const Text(
          "Mental Health Tests",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF6558A5),
        foregroundColor: Colors.white,
        elevation: 0,
      ),

      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 20, 18, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF6558A5),
                      Color(0xFF9285C9),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.psychology_alt_rounded,
                      size: 42,
                      color: Colors.white,
                    ),
                    SizedBox(height: 15),
                    Text(
                      "Take a moment for yourself",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      "Explore mental wellness assessments "
                      "and learn more about your emotional wellbeing.",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              const Text(
                "Available Assessments",
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF292640),
                ),
              ),

              const SizedBox(height: 7),

              const Text(
                "Choose an assessment to get started.",
                style: TextStyle(
                  color: Colors.black54,
                  fontSize: 14,
                ),
              ),

              const SizedBox(height: 18),

              // Assessment cards
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: tests.length,
                gridDelegate:
                    const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 13,
                  mainAxisSpacing: 13,
                  mainAxisExtent: 245,
                ),
                itemBuilder: (context, index) {
                  final test = tests[index];

                  return InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () => openTest(context, test["page"]),
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.045),
                            blurRadius: 12,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [

                          // Icon
                          Container(
                            height: 48,
                            width: 48,
                            decoration: BoxDecoration(
                              color: test["color"],
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              test["icon"],
                              color: test["iconColor"],
                              size: 27,
                            ),
                          ),

                          const SizedBox(height: 13),

                          Text(
                            test["subtitle"],
                            style: TextStyle(
                              color: test["iconColor"],
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 5),

                          Text(
                            test["title"],
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF292640),
                            ),
                          ),

                          const SizedBox(height: 7),

                          Expanded(
                            child: Text(
                              test["description"],
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11,
                                height: 1.4,
                                color: Colors.black54,
                              ),
                            ),
                          ),

                          Row(
                            children: [
                              const Icon(
                                Icons.access_time_rounded,
                                size: 13,
                                color: Colors.black45,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  test["duration"],
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.black54,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.arrow_forward_rounded,
                                color: test["iconColor"],
                                size: 19,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),

              const SizedBox(height: 25),

              // Disclaimer
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFECE9F7),
                  borderRadius: BorderRadius.circular(17),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      color: Color(0xFF6558A5),
                    ),
                    SizedBox(width: 11),
                    Expanded(
                      child: Text(
                        "These assessments are screening tools, "
                        "not medical diagnoses. Please consult a "
                        "qualified mental health professional for "
                        "evaluation and guidance.",
                        style: TextStyle(
                          color: Color(0xFF514879),
                          fontSize: 12,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
