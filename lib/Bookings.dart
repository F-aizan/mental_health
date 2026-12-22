import 'package:material_ui/material_ui.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:mindcare_mentalwellness/services/availability_service.dart';

class Bookings extends StatefulWidget {
  const Bookings({super.key});

  @override
  State<Bookings> createState() => BookingState();
}

class BookingState extends State<Bookings> {
  final formKey = GlobalKey<FormState>();

  final dateController = TextEditingController();
  final clientNameController = TextEditingController();
  final notesController = TextEditingController();

  bool isLoading = false;
  bool isLoadingProfile = true;

  DateTime? selectedDate;
  String? selectedTime;
  String? selectedCounsellorUid;
  String? selectedCounsellorName;
  String? selectedAppointmentType;
  String? selectedReason;
  String? selectedSessionMode;

  final Color purple = const Color(0xFF6558A5);

  final List<String> appointmentTypes = [
    'Initial Consultation',
    'Follow-up Session',
    'Individual Counselling',
    'Stress Management',
    'Relationship Counselling',
    'General Mental Wellness',
  ];

  final List<String> consultationReasons = [
    'Anxiety and stress',
    'Depression and low mood',
    'Relationship difficulties',
    'Academic or work pressure',
    'Sleep difficulties',
    'Personal development',
    'Other',
  ];

  final List<String> sessionModes = ['Online', 'In-person'];

  final AvailabilityService availabilityService = AvailabilityService();

  Future<List<String>>? availableSlotsFuture;

  @override
  void initState() {
    super.initState();
    loadClientProfile();
  }

  @override
  void dispose() {
    dateController.dispose();
    clientNameController.dispose();
    notesController.dispose();
    super.dispose();
  }

  // Fetch the logged-in client's name from Firestore.
  Future<void> loadClientProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() => isLoadingProfile = false);
      }
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(user.uid)
          .get();

      final name = doc.data()?['Name']?.toString() ?? '';

      if (!mounted) return;

      setState(() {
        clientNameController.text = name;
        isLoadingProfile = false;
      });
    } catch (e) {
      debugPrint('Profile loading error: $e');

      if (!mounted) return;

      setState(() => isLoadingProfile = false);

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Unable to load your profile. Please try again.'),
        ),
      );
    }
  }

  //Fetch available time slots for counsellor
  void loadAvailableSlots() {
    setState(() {
      selectedTime = null;

      if (selectedCounsellorUid == null || selectedDate == null) {
        availableSlotsFuture = null;
        return;
      }

      availableSlotsFuture = availabilityService.getAvailableSlots(
        counsellorUid: selectedCounsellorUid!,
        selectedDate: selectedDate!,
      );
    });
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

    if (date == null || !mounted) return;

    setState(() {
      selectedDate = DateUtils.dateOnly(date);
      dateController.text =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';

      // Reset the time when the date changes.
      selectedTime = null;
    });
  }

  void showMessage(String message, {bool error = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: error ? Colors.redAccent : purple,
      ),
    );
  }

  // Check whether the counsellor already has an active booking
  // for the selected date and time.
  Future<bool> isSlotAvailable() async {
    final date = selectedDate;
    final counsellorUid = selectedCounsellorUid;
    final time = selectedTime;

    if (date == null || counsellorUid == null || time == null) {
      return false;
    }

    final dateOnly = DateUtils.dateOnly(date);

    final snapshot = await FirebaseFirestore.instance
        .collection('Appointments')
        .where('counsellorUid', isEqualTo: counsellorUid)
        .where('Date', isEqualTo: Timestamp.fromDate(dateOnly))
        .get();

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final existingTime = data['Time']?.toString();
      final status = data['status']?.toString() ?? 'Pending';

      // Cancelled appointments no longer occupy a slot.
      if (existingTime == time &&
          status != 'Cancelled' &&
          status != 'Completed') {
        return false;
      }
    }

    return true;
  }

  Future<void> bookAppointment() async {
    if (isLoading) return;

    if (!formKey.currentState!.validate()) return;

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      showMessage('Please log in before booking an appointment.', error: true);
      return;
    }

    if (clientNameController.text.trim().isEmpty) {
      showMessage('Your profile name could not be loaded.', error: true);
      return;
    }

    if (selectedCounsellorUid == null ||
        selectedCounsellorName == null ||
        selectedDate == null ||
        selectedTime == null) {
      showMessage('Please complete all required fields.', error: true);
      return;
    }

    setState(() => isLoading = true);

    try {
      // Recheck that the selected counsellor is still approved.
      final counsellorDoc = await FirebaseFirestore.instance
          .collection('Users')
          .doc(selectedCounsellorUid)
          .get();

      if (!counsellorDoc.exists ||
          counsellorDoc.data()?['Role'] != 'Counsellor' ||
          counsellorDoc.data()?['ApprovalStatus'] != 'Approved') {
        throw Exception(
          'This counsellor is no longer available. Please select another.',
        );
      }

      // Check for an existing appointment.
      final available = await isSlotAvailable();

      if (!available) {
        if (!mounted) return;

        showMessage(
          'This time slot is already booked. Please choose another time.',
          error: true,
        );
        return;
      }

      final dateOnly = DateUtils.dateOnly(selectedDate!);

      final schedule = parseAppointmentTime(selectedDate!, selectedTime!);

      if (schedule == null) {
        throw Exception('Invalid appointment time format.');
      }

      // Prepare Firestore references.
      final firestore = FirebaseFirestore.instance;

      final appointmentRef = firestore.collection('Appointments').doc();

      final clientNotificationRef = firestore.collection('Notifications').doc();

      final counsellorNotificationRef = firestore
          .collection('Notifications')
          .doc();

      final clientName = clientNameController.text.trim();

      // Save appointment and notifications together.
      final batch = firestore.batch();

      // 1. Create appointment.
      batch.set(appointmentRef, {
        'uid': user.uid,
        'clientName': clientName,

        'counsellorUid': selectedCounsellorUid,
        'Counsellor Name': selectedCounsellorName,

        'appointmentType': selectedAppointmentType,
        'consultationReason': selectedReason,
        'sessionMode': selectedSessionMode,

        'Date': Timestamp.fromDate(dateOnly),
        'Time': selectedTime,

        'additionalNotes': notesController.text.trim(),

        'status': 'Pending',
        'bookedAt': FieldValue.serverTimestamp(),
        'startAt': Timestamp.fromDate(schedule.start),
        'endAt': Timestamp.fromDate(schedule.end),
      });

      if (!mounted) return;
      showMessage('Appointment request submitted successfully!');

      // 2. Notify the client.
      batch.set(clientNotificationRef, {
        'userId': user.uid,
        'receiverRole': 'Client',
        'title': 'Booking submitted',
        'message':
            'Your appointment request with $selectedCounsellorName '
            'has been submitted successfully.',
        'type': 'booking_submitted',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'appointmentId': appointmentRef.id,
      });

      // 3. Notify the counsellor.
      batch.set(counsellorNotificationRef, {
        'userId': selectedCounsellorUid,
        'receiverRole': 'Counsellor',
        'title': 'New appointment request',
        'message': '$clientName has requested an appointment with you.',
        'type': 'new_appointment',
        'isRead': false,
        'createdAt': FieldValue.serverTimestamp(),
        'appointmentId': appointmentRef.id,
      });

      await batch.commit();

      setState(() {
        selectedDate = null;
        selectedTime = null;
        selectedAppointmentType = null;
        selectedReason = null;
        selectedSessionMode = null;

        dateController.clear();
        notesController.clear();
      });
    } catch (e) {
      if (!mounted) return;

      debugPrint('Booking error: $e');

      showMessage(e.toString().replaceFirst('Exception: ', ''), error: true);
    } finally {
      if (mounted) {
        setState(() => isLoading = false);
      }
    }
  }

  Widget sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 14,
          color: Color(0xFF292640),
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
      contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 17),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFE8E5F0)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: purple, width: 1.5),
      ),
    );
  }

  Widget dropdownField({
    required String title,
    required String hint,
    required IconData icon,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle(title),
        DropdownButtonFormField<String>(
          initialValue: value,
          isExpanded: true,
          decoration: inputDecoration(hint, icon),
          items: items.map((item) {
            return DropdownMenuItem<String>(value: item, child: Text(item));
          }).toList(),
          validator: (value) {
            if (value == null || value.isEmpty) {
              return 'Please select $title';
            }
            return null;
          },
          onChanged: onChanged,
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F6FC),
      appBar: AppBar(
        title: const Text(
          'Book Appointment',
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
                      colors: [Color(0xFF6558A5), Color(0xFF9285C9)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(23),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.health_and_safety_rounded,
                        color: Colors.white,
                        size: 42,
                      ),
                      SizedBox(height: 15),
                      Text(
                        'Your wellbeing comes first',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Take the next step towards better mental '
                        'wellness. Schedule a session with a counsellor.',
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
                  'Appointment Details',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF292640),
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Please provide the details for your session.',
                  style: TextStyle(fontSize: 13, color: Colors.black54),
                ),

                const SizedBox(height: 23),

                // Client name
                sectionTitle('Your Name'),

                TextFormField(
                  controller: clientNameController,
                  readOnly: true,
                  decoration: inputDecoration(
                    isLoadingProfile ? 'Loading your profile...' : 'Your name',
                    Icons.person_outline,
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Unable to load your name';
                    }
                    return null;
                  },
                ),

                const SizedBox(height: 22),

                // Counsellor selection
                sectionTitle('Choose Counsellor'),

                StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: FirebaseFirestore.instance
                      .collection('Users')
                      .where('Role', isEqualTo: 'Counsellor')
                      .where('ApprovalStatus', isEqualTo: 'Approved')
                      .snapshots(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return Center(
                        child: CircularProgressIndicator(color: purple),
                      );
                    }

                    if (snapshot.hasError) {
                      return const Text(
                        'Unable to load counsellors. Please try again.',
                        style: TextStyle(color: Colors.red),
                      );
                    }

                    final counsellors = snapshot.data?.docs.toList() ?? [];

                    counsellors.sort((a, b) {
                      final nameA = a.data()['Name']?.toString() ?? '';
                      final nameB = b.data()['Name']?.toString() ?? '';
                      return nameA.toLowerCase().compareTo(nameB.toLowerCase());
                    });

                    if (counsellors.isEmpty) {
                      return const Text(
                        'No approved counsellors are currently available.',
                        style: TextStyle(color: Colors.black54),
                      );
                    }

                    final validSelection = counsellors.any(
                      (doc) => doc.id == selectedCounsellorUid,
                    );

                    return DropdownButtonFormField<String>(
                      initialValue: validSelection
                          ? selectedCounsellorUid
                          : null,
                      isExpanded: true,
                      decoration: inputDecoration(
                        'Select a counsellor',
                        Icons.person_outline,
                      ),
                      hint: const Text('Choose a counsellor'),
                      items: counsellors.map((doc) {
                        final name =
                            doc.data()['Name']?.toString() ?? 'Counsellor';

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

                        loadAvailableSlots();
                      },
                    );
                  },
                ),

                const SizedBox(height: 22),

                // Appointment type
                dropdownField(
                  title: 'Appointment Type',
                  hint: 'Select appointment type',
                  icon: Icons.medical_services_outlined,
                  value: selectedAppointmentType,
                  items: appointmentTypes,
                  onChanged: (value) {
                    setState(() => selectedAppointmentType = value);
                  },
                ),

                const SizedBox(height: 22),

                // Consultation reason
                dropdownField(
                  title: 'Reason for Consultation',
                  hint: 'Select a reason',
                  icon: Icons.chat_bubble_outline,
                  value: selectedReason,
                  items: consultationReasons,
                  onChanged: (value) {
                    setState(() => selectedReason = value);
                  },
                ),

                const SizedBox(height: 22),

                // Session mode
                dropdownField(
                  title: 'Session Mode',
                  hint: 'Choose online or in-person',
                  icon: Icons.video_call_outlined,
                  value: selectedSessionMode,
                  items: sessionModes,
                  onChanged: (value) {
                    setState(() => selectedSessionMode = value);
                  },
                ),

                const SizedBox(height: 22),

                // Date
                sectionTitle('Select Appointment Date'),

                TextFormField(
                  controller: dateController,
                  readOnly: true,
                  onTap: selectDate,
                  validator: (value) {
                    if (selectedDate == null) {
                      return 'Please select an appointment date';
                    }
                    return null;
                  },
                  onChanged: (value) {
                    setState(() {
                      selectedDate = value as DateTime;
                    });

                    loadAvailableSlots();
                  },
                  decoration:
                      inputDecoration(
                        'Choose a date',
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

                // Time
                FutureBuilder<List<String>>(
                  future: availableSlotsFuture,
                  builder: (context, snapshot) {
                    if (selectedCounsellorUid == null || selectedDate == null) {
                      return const Text(
                        'Select a counsellor and appointment date first.',
                        style: TextStyle(color: Colors.grey),
                      );
                    }

                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Color(0xFF6558A5),
                        ),
                      );
                    }

                    if (snapshot.hasError) {
                      return const Text(
                        'Unable to load available time slots.',
                        style: TextStyle(color: Colors.red),
                      );
                    }

                    final slots = snapshot.data ?? [];

                    if (slots.isEmpty) {
                      return const Text(
                        'No available slots for this date. '
                        'Please select another date.',
                        style: TextStyle(color: Colors.orange),
                      );
                    }

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Choose Appointment Time',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 12),

                        Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          children: slots.map((slot) {
                            final isSelected = selectedTime == slot;

                            return ChoiceChip(
                              label: Text(slot),
                              selected: isSelected,
                              selectedColor: const Color(0xFF6558A5),
                              backgroundColor: const Color(0xFFF7F6FC),
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFF302B43),
                                fontWeight: FontWeight.w600,
                              ),
                              onSelected: (selected) {
                                setState(() {
                                  selectedTime = selected ? slot : null;
                                });
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    );
                  },
                ),

                const SizedBox(height: 22),

                // Additional notes
                sectionTitle('Additional Information (Optional)'),

                TextFormField(
                  controller: notesController,
                  maxLines: 4,
                  maxLength: 500,
                  decoration: inputDecoration(
                    'Share anything you would like the counsellor to know.',
                    Icons.edit_note_rounded,
                  ).copyWith(alignLabelWithHint: true),
                ),

                const SizedBox(height: 28),

                // Submit
                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: ElevatedButton(
                    onPressed: isLoading || isLoadingProfile
                        ? null
                        : bookAppointment,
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
                        : const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline),
                              SizedBox(width: 10),
                              Text(
                                'Confirm Appointment',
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
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline, color: Color(0xFF6558A5)),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Your appointment request will be saved with '
                          'Pending status. Please wait for confirmation '
                          'from the counsellor.',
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
}

class AppointmentSchedule {
  final DateTime start;
  final DateTime end;

  const AppointmentSchedule({required this.start, required this.end});
}

AppointmentSchedule? parseAppointmentTime(DateTime date, String timeRange) {
  final pattern = RegExp(
    r'(\d{1,2}):(\d{2})\s*(AM|PM)\s*-\s*'
    r'(\d{1,2}):(\d{2})\s*(AM|PM)',
    caseSensitive: false,
  );

  final match = pattern.firstMatch(timeRange.trim());

  if (match == null) return null;

  DateTime buildTime(String hourText, String minuteText, String period) {
    int hour = int.parse(hourText);
    final minute = int.parse(minuteText);

    if (hour < 1 || hour > 12 || minute < 0 || minute > 59) {
      throw FormatException('Invalid appointment time.');
    }

    if (period.toUpperCase() == 'PM' && hour != 12) {
      hour += 12;
    } else if (period.toUpperCase() == 'AM' && hour == 12) {
      hour = 0;
    }

    return DateTime(date.year, date.month, date.day, hour, minute);
  }

  try {
    final start = buildTime(match.group(1)!, match.group(2)!, match.group(3)!);

    final end = buildTime(match.group(4)!, match.group(5)!, match.group(6)!);

    if (!end.isAfter(start)) return null;

    return AppointmentSchedule(start: start, end: end);
  } catch (_) {
    return null;
  }
}
