import 'package:fproject/Bookings.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class Bookings extends StatefulWidget {
  const Bookings({super.key});

  @override
  State<Bookings> createState() => BookingState();
}

class BookingState extends State<Bookings> {
  final formKey = GlobalKey<FormState>();
  final dateController = TextEditingController();

  bool isLoading = false;

  DateTime? selectedDate;
  String? selectedTime;
  String? selectedCounsellorUid;
  String? selectedCounsellorName;

  final Color purple = const Color(0xFF6558A5);

  final List<String> timeSlots = [
    "10:00 AM - 11:00 AM",
    "11:00 AM - 12:00 PM",
    "02:00 PM - 03:00 PM",
    "03:00 PM - 04:00 PM",
  ];

  @override
  void dispose() {
    dateController.dispose();
    super.dispose();
  }

  Future<void> selectDate() async {
    final today = DateUtils.dateOnly(DateTime.now());

    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate ?? today,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(
              primary: purple,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: const Color(0xFF292640),
            ),
          ),
          child: child!,
        );
      },
    );

    if (date == null) return;

    setState(() {
      selectedDate = date;
      dateController.text = "${date.day.toString().padLeft(2, '0')}/"
          "${date.month.toString().padLeft(2, '0')}/"
          "${date.year}";
    });
  }

  Future<void> bookAppointment() async {
    if (!formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please login before booking an appointment."),
        ),
      );
      return;
    }

    setState(() {
      isLoading = true;
    });

    try {
      final user = FirebaseAuth.instance.currentUser;

      final userDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user!.uid)
          .get();
      final clientName = userDoc.data()?['Name'] ?? 'Unknown Client';
      if (selectedCounsellorUid == null || selectedCounsellorName == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select a counsellor.'),
          ),
        );
        return;
      }
      await FirebaseFirestore.instance.collection("Appointments").add({
        "Counsellor Name": selectedCounsellorName,
        'counsellorUid': selectedCounsellorUid,
        "Date": Timestamp.fromDate(selectedDate!),
        "Time": selectedTime,
        'uid': FirebaseAuth.instance.currentUser!.uid,
        'clientName': clientName,
        "status": "Pending",
        "bookedAt": FieldValue.serverTimestamp(),
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text("Appointment booked successfully!"),
          backgroundColor: purple,
          action: SnackBarAction(
            label: "View",
            textColor: Colors.white,
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const Appointments(),
                ),
              );
            },
          ),
        ),
      );

      setState(() {
        selectedTime = null;
        selectedDate = null;
        dateController.clear();
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Unable to book appointment: $e"),
          backgroundColor: Colors.redAccent,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FC),
      appBar: AppBar(
        title: const Text(
          "Book Appointment",
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: purple,
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(23),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF6558A5),
                        Color(0xFF9285C9),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_rounded,
                        color: Colors.white,
                        size: 42,
                      ),
                      SizedBox(height: 15),
                      Text(
                        "Your wellbeing comes first",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        "Take the next step towards better "
                        "mental wellness. Schedule a session "
                        "with a counsellor.",
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  "Appointment Details",
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF292640),
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  "Please provide the details for your session.",
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.black54,
                  ),
                ),

                const SizedBox(height: 23),

                // Counsellor selection
                const Text(
                  "Choose Counsellor",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 9),

                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('Users')
                      .where('Role', isEqualTo: 'Counsellor')
                      .where('ApprovalStatus', isEqualTo: 'Approved')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Colors.purple,
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return const Text(
                        'Unable to load counsellors. Please try again.',
                        style: TextStyle(color: Colors.red),
                      );
                    }

                    final counsellors = snapshot.data?.docs ?? [];

                    if (counsellors.isEmpty) {
                      return const Text(
                        'No approved counsellors are currently available.',
                        style: TextStyle(color: Colors.black54),
                      );
                    }

                    // Sort counsellors alphabetically by name.
                    counsellors.sort((a, b) {
                      final nameA = a.data()['Name']?.toString() ?? '';
                      final nameB = b.data()['Name']?.toString() ?? '';
                      return nameA.toLowerCase().compareTo(nameB.toLowerCase());
                    });

                    // Ensure the selected counsellor still exists.
                    final validSelection = counsellors.any(
                      (doc) => doc.id == selectedCounsellorUid,
                    );

                    return DropdownButtonFormField<String>(
                      initialValue:
                          validSelection ? selectedCounsellorUid : null,
                      isExpanded: true,
                      decoration: inputDecoration(
                        'Select a counsellor',
                        Icons.person_outline,
                      ),
                      hint: const Text('Choose a counsellor'),
                      items: counsellors.map((doc) {
                        final data = doc.data();
                        final name = data['Name']?.toString() ?? 'Counsellor';

                        return DropdownMenuItem<String>(
                          value: doc.id,
                          child: Text(name),
                        );
                      }).toList(),
                      validator: (value) {
                        if (value == null) {
                          return 'Please select a counsellor';
                        }
                        return null;
                      },
                      onChanged: (value) {
                        if (value == null) return;

                        final selectedDoc = counsellors.firstWhere(
                          (doc) => doc.id == value,
                        );

                        setState(() {
                          selectedCounsellorUid = selectedDoc.id;
                          selectedCounsellorName =
                              selectedDoc.data()['Name']?.toString() ??
                                  'Counsellor';
                        });
                      },
                    );
                  },
                ),

                const SizedBox(height: 22),

                // Date selection
                const Text(
                  "Select Appointment Date",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 9),

                TextFormField(
                  controller: dateController,
                  readOnly: true,
                  onTap: selectDate,
                  validator: (value) {
                    if (selectedDate == null) {
                      return "Please select an appointment date";
                    }
                    return null;
                  },
                  decoration: inputDecoration(
                    "Choose a date",
                    Icons.calendar_month_rounded,
                  ).copyWith(
                    suffixIcon: IconButton(
                      onPressed: selectDate,
                      icon: Icon(
                        Icons.calendar_today_rounded,
                        color: purple,
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                // Time selection
                const Text(
                  "Choose Time Slot",
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),

                const SizedBox(height: 9),

                DropdownButtonFormField<String>(
                  initialValue: selectedTime,
                  isExpanded: true,
                  decoration: inputDecoration(
                    "Select a time slot",
                    Icons.access_time_rounded,
                  ),
                  items: timeSlots.map((time) {
                    return DropdownMenuItem(
                      value: time,
                      child: Text(time),
                    );
                  }).toList(),
                  validator: (value) {
                    if (value == null) {
                      return "Please select a time slot";
                    }
                    return null;
                  },
                  onChanged: (value) {
                    setState(() {
                      selectedTime = value;
                    });
                  },
                ),

                const SizedBox(height: 30),

                // Submit button
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: isLoading ? null : bookAppointment,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purple,
                      foregroundColor: Colors.white,
                      elevation: 3,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(15),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 23,
                            width: 23,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2.5,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline),
                              SizedBox(width: 10),
                              Text(
                                "Confirm Appointment",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                  ),
                ),

                const SizedBox(height: 20),

                // Information
                Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECE9F7),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: Color(0xFF6558A5),
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Your appointment request will be saved "
                          "with a Pending status. Please wait for "
                          "confirmation from the counsellor.",
                          style: TextStyle(
                            fontSize: 12,
                            color: Color(0xFF514879),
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
      ),
    );
  }

  InputDecoration inputDecoration(String hint, IconData icon) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: purple),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 15,
        vertical: 17,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFFE8E5F0),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(
          color: purple,
          width: 1.5,
        ),
      ),
    );
  }
}
