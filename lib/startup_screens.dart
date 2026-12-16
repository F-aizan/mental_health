import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'first_screen.dart';
import 'home.dart';

const Color appPurple = Color(0xFF6558A5);
const Color appLavender = Color(0xFF9285C9);
const Color appBackground = Color(0xFFF7F6FC);

class StartupGate extends StatefulWidget {
  const StartupGate({super.key});

  @override
  State<StartupGate> createState() => _StartupGateState();
}

class _StartupGateState extends State<StartupGate> {
  bool isLoading = true;
  bool showOnboarding = false;

  @override
  void initState() {
    super.initState();
    checkFirstLaunch();
  }

  Future<void> checkFirstLaunch() async {
    final preferences = await SharedPreferences.getInstance();

    // Keep the splash screen visible briefly.
    await Future.delayed(const Duration(seconds: 2));

    final hasSeenOnboarding = preferences.getBool('hasSeenOnboarding') ?? false;

    if (!mounted) return;

    setState(() {
      isLoading = false;
      showOnboarding = !hasSeenOnboarding;
    });
  }

  Future<void> finishOnboarding() async {
    final preferences = await SharedPreferences.getInstance();
    await preferences.setBool('hasSeenOnboarding', true);

    if (!mounted) return;

    setState(() {
      showOnboarding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const SplashScreen();
    }

    if (showOnboarding) {
      return OnboardingScreen(onFinish: finishOnboarding);
    }

    return const AuthGate();
  }
}

// SPLASH SCREEN
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF211B3C),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              height: 115,
              width: 115,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(32),
              ),
              child: const Icon(
                Icons.psychology_alt_rounded,
                size: 75,
                color: appPurple,
              ),
            ),
            const SizedBox(height: 25),
            const Text(
              'MindCare',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Mental Wellness',
              style: TextStyle(fontSize: 15, color: Color(0xFFD8D0F5)),
            ),
            const SizedBox(height: 10),
            const Text(
              'Your journey to a healthier mind',
              style: TextStyle(fontSize: 14, color: Color(0xFFD8D0F5)),
            ),
            const SizedBox(height: 45),
            const SizedBox(
              height: 28,
              width: 28,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ONBOARDING SCREEN
class OnboardingScreen extends StatefulWidget {
  final Future<void> Function() onFinish;

  const OnboardingScreen({super.key, required this.onFinish});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController pageController = PageController();
  int currentPage = 0;

  final List<Map<String, dynamic>> pages = [
    {
      'icon': Icons.psychology_alt_rounded,
      'title': 'Understand Your Mind',
      'description':
          'Explore your mental wellness through simple assessments and learn more about your emotional well-being.',
    },
    {
      'icon': Icons.volunteer_activism_rounded,
      'title': 'Connect With Counsellors',
      'description':
          'Find professional support and connect with counsellors who can guide you through your journey.',
    },
    {
      'icon': Icons.calendar_month_rounded,
      'title': 'Take The First Step',
      'description':
          'Book counselling appointments, manage your sessions and make your mental wellness a priority.',
    },
  ];

  @override
  void dispose() {
    pageController.dispose();
    super.dispose();
  }

  void nextPage() {
    if (currentPage < pages.length - 1) {
      pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOut,
      );
    } else {
      widget.onFinish();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: appBackground,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: widget.onFinish,
                child: const Text(
                  'Skip',
                  style: TextStyle(
                    color: appPurple,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            // Onboarding pages
            Expanded(
              child: PageView.builder(
                controller: pageController,
                itemCount: pages.length,
                onPageChanged: (index) {
                  setState(() {
                    currentPage = index;
                  });
                },
                itemBuilder: (context, index) {
                  final page = pages[index];

                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final illustrationSize = constraints.maxHeight < 400
                          ? 140.0
                          : 210.0;

                      final verticalSpacing = constraints.maxHeight < 400
                          ? 18.0
                          : 30.0;

                      return SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            minHeight: constraints.maxHeight,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 30,
                              vertical: 15,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  height: illustrationSize,
                                  width: illustrationSize,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFE9E3F7),
                                    borderRadius: BorderRadius.circular(
                                      illustrationSize / 2,
                                    ),
                                  ),
                                  child: Icon(
                                    page['icon'] as IconData,
                                    size: illustrationSize * 0.5,
                                    color: appPurple,
                                  ),
                                ),

                                SizedBox(height: verticalSpacing),

                                Text(
                                  page['title'] as String,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 23,
                                    fontWeight: FontWeight.bold,
                                    color: appPurple,
                                  ),
                                ),

                                const SizedBox(height: 15),

                                Text(
                                  page['description'] as String,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    height: 1.6,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            // Page indicators
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                pages.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  height: 8,
                  width: currentPage == index ? 25 : 8,
                  decoration: BoxDecoration(
                    color: currentPage == index
                        ? appPurple
                        : appLavender.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 15),

            // Next / Get Started button
            Padding(
              padding: const EdgeInsets.fromLTRB(25, 0, 25, 30),
              child: SizedBox(
                width: double.infinity,
                height: 55,
                child: ElevatedButton(
                  onPressed: nextPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: appPurple,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: Text(
                    currentPage == pages.length - 1 ? 'Get Started' : 'Next',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// AUTHENTICATION GATE
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            backgroundColor: appBackground,
            body: Center(child: CircularProgressIndicator(color: appPurple)),
          );
        }

        if (snapshot.hasData) {
          return Home();
        }

        return FirstScreen();
      },
    );
  }
}
