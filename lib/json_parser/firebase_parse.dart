import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class parse_json {
  final String appointmentId;
  final String name;
  final String date;
  final String time;
  final String status;
  final String sessionMode;
  final String clientUid;
  final String counsellorUid;
  final DateTime? appointmentDate;

  const parse_json({
    required this.appointmentId,
    required this.name,
    required this.date,
    required this.time,
    required this.status,
    required this.sessionMode,
    required this.clientUid,
    required this.counsellorUid,
    this.appointmentDate,
  });

  bool get canChat {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null || status != 'Confirmed' || sessionMode != 'Online') {
      return false;
    }

    if (uid != clientUid && uid != counsellorUid) {
      return false;
    }

    if (appointmentDate == null) return false;

    // startAt and endAt are checked using the
    // appointment document in ChatService.
    return true;
  }

  DateTime? get appointmentStartTime {
    return _getAppointmentTime(isStart: true);
  }

  DateTime? get appointmentEndTime {
    return _getAppointmentTime(isStart: false);
  }

  DateTime? _getAppointmentTime({required bool isStart}) {
    if (appointmentDate == null) return null;

    // Supports: 02:00 PM - 03:00 PM
    final parts = time.split(RegExp(r'\s*[-–—]\s*'));

    if (parts.length != 2) return null;

    final selectedTime = isStart ? parts[0] : parts[1];

    final match = RegExp(
      r'^(\d{1,2}):(\d{2})\s*(AM|PM)$',
      caseSensitive: false,
    ).firstMatch(selectedTime.trim());

    if (match == null) return null;

    int hour = int.parse(match.group(1)!);
    final minute = int.parse(match.group(2)!);
    final period = match.group(3)!.toUpperCase();

    if (hour < 1 || hour > 12 || minute > 59) return null;

    if (period == 'AM') {
      if (hour == 12) hour = 0;
    } else {
      if (hour != 12) hour += 12;
    }

    return DateTime(
      appointmentDate!.year,
      appointmentDate!.month,
      appointmentDate!.day,
      hour,
      minute,
    );
  }

  bool isChatAvailableAt(DateTime now) {
    if (status.toLowerCase() != 'confirmed') return false;

    if (sessionMode.toLowerCase() != 'online') return false;

    if (clientUid.isEmpty || counsellorUid.isEmpty) return false;

    final start = appointmentStartTime;
    final end = appointmentEndTime;

    if (start == null || end == null) return false;

    return !now.isBefore(start) && now.isBefore(end);
  }

  static parse_json fromJson(
    Map<String, dynamic> json, {
    required String appointmentId,
  }) {
    final rawDate = json['Date'];

    DateTime? parsedDate;

    if (rawDate is Timestamp) {
      parsedDate = rawDate.toDate();
    } else if (rawDate is DateTime) {
      parsedDate = rawDate;
    }

    String formattedDate;

    if (parsedDate != null) {
      formattedDate =
          '${parsedDate.day.toString().padLeft(2, '0')}/'
          '${parsedDate.month.toString().padLeft(2, '0')}/'
          '${parsedDate.year}';
    } else {
      formattedDate = rawDate?.toString() ?? 'Date unavailable';
    }

    return parse_json(
      appointmentId: appointmentId,
      name: json['Counsellor Name']?.toString() ?? 'Counsellor unavailable',
      date: formattedDate,
      time: json['Time']?.toString() ?? 'Time unavailable',
      status: json['status']?.toString() ?? 'Pending',
      sessionMode: json['sessionMode']?.toString() ?? '',
      clientUid: json['uid']?.toString() ?? '',
      counsellorUid: json['counsellorUid']?.toString() ?? '',
      appointmentDate: parsedDate,
    );
  }
}

Stream<List<parse_json>> get_data() {
  final user = FirebaseAuth.instance.currentUser;

  if (user == null) {
    return Stream.value([]);
  }

  return FirebaseFirestore.instance
      .collection('Appointments')
      .where('uid', isEqualTo: user.uid)
      .snapshots()
      .map((snapshot) {
        return snapshot.docs.map((doc) {
          return parse_json.fromJson(doc.data(), appointmentId: doc.id);
        }).toList();
      });
}
