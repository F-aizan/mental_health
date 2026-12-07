
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class parse_json {
  final String name;
  final String date;
  final String time;
  final String status;

  const parse_json({
    required this.name,
    required this.date,
    required this.time,
    this.status = 'Pending',
  });

  static parse_json fromJson(Map<String, dynamic> json) {
    // Convert Firestore Timestamp into a readable date.
    final rawDate = json['Date'];

    String formattedDate;

    if (rawDate is Timestamp) {
      final date = rawDate.toDate();

      formattedDate =
          '${date.day.toString().padLeft(2, '0')}/'
          '${date.month.toString().padLeft(2, '0')}/'
          '${date.year}';
    } else {
      formattedDate = rawDate?.toString() ?? 'Date unavailable';
    }

    return parse_json(
      name: json['Counsellor Name']?.toString() ??
          'Counsellor unavailable',
      date: formattedDate,
      time: json['Time']?.toString() ?? 'Time unavailable',
      status: json['status']?.toString() ?? 'Pending',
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
      return parse_json.fromJson(doc.data());
    }).toList();
  });
}
