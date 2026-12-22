
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

class AvailabilityService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  static const int slotDurationMinutes = 30;

  static const List<String> weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  String formatTime(TimeOfDay time) {
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }

  TimeOfDay parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(
      hour: int.parse(parts[0]),
      minute: int.parse(parts[1]),
    );
  }

  String formatSlot(DateTime start, DateTime end) {
    String format(DateTime time) {
      final hour = time.hour % 12 == 0 ? 12 : time.hour % 12;
      final minute = time.minute.toString().padLeft(2, '0');
      final period = time.hour >= 12 ? 'PM' : 'AM';

      return '${hour.toString().padLeft(2, '0')}:$minute $period';
    }

    return '${format(start)} - ${format(end)}';
  }

  // Default schedule for a counsellor who has not configured availability.
  Map<String, dynamic> defaultAvailability() {
    return {
      for (final day in weekdays)
        day: {
          'enabled': false,
          'startTime': '09:00',
          'endTime': '17:00',
        }
    };
  }

  Future<Map<String, dynamic>> getAvailability(
    String counsellorUid,
  ) async {
    final doc = await _firestore
        .collection('Users')
        .doc(counsellorUid)
        .get();

    final data = doc.data();
    final saved = data?['Availability'];

    final result = defaultAvailability();

    if (saved is Map) {
      for (final day in weekdays) {
        final dayData = saved[day];

        if (dayData is Map) {
          result[day] = {
            'enabled': dayData['enabled'] == true,
            'startTime':
                dayData['startTime']?.toString() ?? '09:00',
            'endTime':
                dayData['endTime']?.toString() ?? '17:00',
          };
        }
      }
    }

    return result;
  }

  Future<void> saveAvailability(
    Map<String, dynamic> availability,
  ) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      throw Exception('Please log in first.');
    }

    for (final day in weekdays) {
      final value = availability[day];

      if (value is! Map || value['enabled'] != true) {
        continue;
      }

      final start = parseTime(value['startTime']);
      final end = parseTime(value['endTime']);

      final startMinutes = start.hour * 60 + start.minute;
      final endMinutes = end.hour * 60 + end.minute;

      if (endMinutes <= startMinutes) {
        throw Exception(
          'End time must be later than start time on $day.',
        );
      }
    }

    await _firestore.collection('Users').doc(uid).set({
      'Availability': availability,
      'slotDurationMinutes': slotDurationMinutes,
    }, SetOptions(merge: true));
  }

  Future<List<String>> getAvailableSlots({
    required String counsellorUid,
    required DateTime selectedDate,
  }) async {
    final date = DateUtils.dateOnly(selectedDate);

    final dayName = weekdays[date.weekday - 1];

    // 1. Get counsellor's weekly availability.
    final availability = await getAvailability(counsellorUid);

    final dayData = availability[dayName];

    if (dayData == null || dayData['enabled'] != true) {
      return [];
    }

    final startTime = parseTime(dayData['startTime']);
    final endTime = parseTime(dayData['endTime']);

    final startMinutes =
        startTime.hour * 60 + startTime.minute;

    final endMinutes =
        endTime.hour * 60 + endTime.minute;

    // 2. Get existing appointments for this counsellor and date.
    final appointmentSnapshot = await _firestore
        .collection('Appointments')
        .where('counsellorUid', isEqualTo: counsellorUid)
        .where('Date', isEqualTo: Timestamp.fromDate(date))
        .get();

    final bookedSlots = <String>{};

    for (final doc in appointmentSnapshot.docs) {
      final data = doc.data();

      final status = data['status']?.toString().toLowerCase();

      if (status == 'pending' || status == 'confirmed') {
        final bookedTime = data['Time']?.toString();

        if (bookedTime != null) {
          bookedSlots.add(bookedTime);
        }
      }
    }

    // 3. Generate consecutive 30-minute slots.
    final availableSlots = <String>[];

    for (
      int minutes = startMinutes;
      minutes + slotDurationMinutes <= endMinutes;
      minutes += slotDurationMinutes
    ) {
      final slotStart = DateTime(
        date.year,
        date.month,
        date.day,
        minutes ~/ 60,
        minutes % 60,
      );

      final slotEnd = slotStart.add(
        const Duration(minutes: slotDurationMinutes),
      );

      // Do not offer slots that have already started.
      if (!slotStart.isAfter(DateTime.now())) {
        continue;
      }

      final slot = formatSlot(slotStart, slotEnd);

      if (!bookedSlots.contains(slot)) {
        availableSlots.add(slot);
      }
    }

    return availableSlots;
  }
}
