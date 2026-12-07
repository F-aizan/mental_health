import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:fproject/Bookings.dart';
import 'package:fproject/first_screen.dart';
import 'package:fproject/login.dart';
import 'assessment_dashboard_section.dart';
import 'problems.dart';
import 'appointments.dart';
import 'json_parser/get_user.dart';

class Home extends StatelessWidget {
  const Home({super.key});

  Future<void> signOut(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Logged out successfully"),
        ),
      );

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const FirstScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Problem logging out"),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F6FA),
      appBar: AppBar(
        title: const Text(
          "Mental Wellness",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF6558A5),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (context) => const Appointments(),
                ),
              );
            },
            icon: const Icon(Icons.calendar_month),
            tooltip: "Appointments",
          ),
        ],
      ),
      drawer: Drawer(
        width: 290,
        backgroundColor: const Color(0xFFF7F6FC),
        child: Column(
          children: [
            // Header
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(22, 55, 22, 24),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF6558A5),
                    Color(0xFF9285C9),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.only(
                  bottomRight: Radius.circular(28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 29,
                    backgroundColor: Colors.white24,
                    child: Icon(
                      Icons.psychology_alt_rounded,
                      color: Colors.white,
                      size: 34,
                    ),
                  ),
                  SizedBox(height: 14),
                  Text(
                    'Mental Wellness',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Your journey to a healthier mind',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            // User profile
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
              child: StreamBuilder<List<get_name>>(
                stream: fetch_name(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(12),
                        child: CircularProgressIndicator(
                          color: Color(0xFF6558A5),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const ListTile(
                      leading: CircleAvatar(
                        child: Icon(Icons.person_outline),
                      ),
                      title: Text('Profile unavailable'),
                    );
                  }

                  if (snapshot.hasData && snapshot.data!.isNotEmpty) {
                    return Column(
                      children: snapshot.data!.map(userTile).toList(),
                    );
                  }

                  return const ListTile(
                    leading: CircleAvatar(
                      backgroundColor: Color(0xFFE9E5F6),
                      child: Icon(
                        Icons.person_outline,
                        color: Color(0xFF6558A5),
                      ),
                    ),
                    title: Text(
                      'Welcome',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text('Sign in to access your profile'),
                  );
                },
              ),
            ),

            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18),
              child: Divider(color: Color(0xFFE5E1F0)),
            ),

            // Navigation and authentication

            Expanded(
              child: StreamBuilder<User?>(
                stream: FirebaseAuth.instance.authStateChanges(),
                builder: (context, snapshot) {
                  // Use the stream user, falling back to the current Firebase user.
                  final user =
                      snapshot.data ?? FirebaseAuth.instance.currentUser;
                  final isLoggedIn = user != null;
                  final isLoading =
                      snapshot.connectionState == ConnectionState.waiting &&
                          FirebaseAuth.instance.currentUser == null;

                  return ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    children: [
                      _drawerItem(
                        context,
                        icon: Icons.home_rounded,
                        title: 'Home',
                        onTap: () => Navigator.pop(context),
                      ),
                      _drawerItem(
                        context,
                        icon: Icons.assignment_rounded,
                        title: 'Mental Health Tests',
                        onTap: () {
                          Navigator.pop(context);

                          if (!isLoggedIn) {
                            _showLoginMessage(context);
                            return;
                          }

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const Tests(),
                            ),
                          );
                        },
                      ),
                      _drawerItem(
                        context,
                        icon: Icons.event_available_rounded,
                        title: 'Appointments',
                        onTap: () {
                          Navigator.pop(context);

                          if (!isLoggedIn) {
                            _showLoginMessage(context);
                            return;
                          }

                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const Bookings(),
                            ),
                          );
                        },
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 10),
                        child: Divider(color: Color(0xFFE5E1F0)),
                      ),
                      if (isLoading)
                        const ListTile(
                          leading: SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF6558A5),
                            ),
                          ),
                          title: Text('Checking account...'),
                        )
                      else if (isLoggedIn)
                        _drawerItem(
                          context,
                          icon: Icons.logout_rounded,
                          title: 'Logout',
                          iconColor: Colors.redAccent,
                          onTap: () async {
                            Navigator.pop(context);
                            await signOut(context);
                          },
                        )
                      else
                        _drawerItem(
                          context,
                          icon: Icons.login_rounded,
                          title: 'Login',
                          onTap: () {
                            Navigator.pop(context);

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const Login(),
                              ),
                            );
                          },
                        ),
                    ],
                  );
                },
              ),
            ),

            // Footer
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Take care of your mind 💜',
                style: TextStyle(
                  color: Color(0xFF9285C9),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
      body: const MentalHealthDashboard(),
    );
  }
}

Widget _drawerItem(
  BuildContext context, {
  required IconData icon,
  required String title,
  required VoidCallback onTap,
  Color iconColor = const Color(0xFF6558A5),
}) {
  return Padding(
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: ListTile(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
      ),
      tileColor: Colors.white,
      leading: Icon(
        icon,
        color: iconColor,
        size: 23,
      ),
      title: Text(
        title,
        style: const TextStyle(
          color: Color(0xFF302B43),
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: Color(0xFF9285C9),
      ),
      onTap: onTap,
    ),
  );
}

void _showLoginMessage(BuildContext context) {
  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Please log in to access this feature.'),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

// --------------------------------------------------
// MENTAL HEALTH DASHBOARD
// --------------------------------------------------

class MentalHealthDashboard extends StatefulWidget {
  const MentalHealthDashboard({super.key});

  @override
  State<MentalHealthDashboard> createState() => _MentalHealthDashboardState();
}

class _MentalHealthDashboardState extends State<MentalHealthDashboard> {
  String selectedMood = "";

  final Color purple = const Color(0xFF6558A5);

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Welcome section
          const Text(
            "Hello, Welcome Back!",
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF292640),
            ),
          ),

          const SizedBox(height: 6),

          const Text(
            "Take a moment for yourself today.",
            style: TextStyle(
              fontSize: 15,
              color: Colors.black54,
            ),
          ),

          const SizedBox(height: 22),

          // Main wellness card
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
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.spa,
                  size: 38,
                  color: Colors.white,
                ),
                SizedBox(height: 15),
                Text(
                  "Your Mental Wellness Matters",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  "Small steps every day can make a "
                  "meaningful difference. Take time to "
                  "relax, reflect and care for yourself.",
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

          //Assessment Dashboard
          const AssessmentDashboardSection(),

          // Mood check-in
          const Text(
            "How are you feeling today?",
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF292640),
            ),
          ),

          const SizedBox(height: 14),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              moodButton("Happy", "😊"),
              moodButton("Calm", "😌"),
              moodButton("Okay", "🙂"),
              moodButton("Sad", "😔"),
              moodButton("Stressed", "😣"),
            ],
          ),

          if (selectedMood.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              "You selected: $selectedMood. Thank you for checking in!",
              style: TextStyle(
                color: purple,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],

          const SizedBox(height: 28),

          // Quick access
          const Text(
            "Your Wellness Activities",
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF292640),
            ),
          ),

          const SizedBox(height: 15),

          Row(
            children: [
              Expanded(
                child: activityCard(
                  icon: Icons.psychology,
                  title: "Mental Health Tests",
                  subtitle: "Understand yourself",
                  color: const Color(0xFFEAE5FA),
                  iconColor: const Color(0xFF6558A5),
                  onTap: () {
                    if (FirebaseAuth.instance.currentUser != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const Tests(),
                        ),
                      );
                    } else {
                      showLoginMessage();
                    }
                  },
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: activityCard(
                  icon: Icons.calendar_month,
                  title: "Appointments",
                  subtitle: "Talk to a professional",
                  color: const Color(0xFFE0F1F0),
                  iconColor: const Color(0xFF388E83),
                  onTap: () {
                    if (FirebaseAuth.instance.currentUser != null) {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const Bookings(),
                        ),
                      );
                    } else {
                      showLoginMessage();
                    }
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 26),

          // Daily wellness tip
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.lightbulb_outline,
                      color: Color(0xFFE5A43B),
                      size: 27,
                    ),
                    SizedBox(width: 10),
                    Text(
                      "Daily Wellness Tip",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF292640),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 13),
                Text(
                  "Take a short break from your screen. "
                  "Try a few minutes of slow breathing "
                  "and give your mind some time to relax.",
                  style: TextStyle(
                    color: Colors.black54,
                    fontSize: 14,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Reminder
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFFFFF3E2),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.favorite,
                  color: Color(0xFFE59A4A),
                  size: 30,
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Text(
                    "Remember: You don't have to be productive "
                    "every moment. Rest is important too.",
                    style: TextStyle(
                      color: Color(0xFF765B3B),
                      fontSize: 14,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),
        ],
      ),
    );
  }

  Widget moodButton(String mood, String emoji) {
    final bool isSelected = selectedMood == mood;

    return GestureDetector(
      onTap: () {
        setState(() {
          selectedMood = mood;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 11,
          horizontal: 9,
        ),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEAE5FA) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? purple : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: Column(
          children: [
            Text(
              emoji,
              style: const TextStyle(fontSize: 25),
            ),
            const SizedBox(height: 5),
            Text(
              mood,
              style: TextStyle(
                fontSize: 11,
                color: isSelected ? purple : Colors.black54,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget activityCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        constraints: const BoxConstraints(minHeight: 155),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 23,
              backgroundColor: color,
              child: Icon(
                icon,
                color: iconColor,
                size: 25,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Color(0xFF292640),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black54,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void showLoginMessage() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text("Please login to continue"),
      ),
    );
  }
}

// User profile tile
Widget userTile(get_name user) {
  return ListTile(
    leading: const CircleAvatar(
      child: Icon(Icons.person),
    ),
    title: const Text("Welcome"),
    subtitle: Text(user.name),
  );
}
