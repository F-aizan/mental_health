import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


class parse_json{
  final String name;
  final String date;
  final String time;
  
  const parse_json({
    required this.name,
    required this.date,
    required this.time,
  });
  
  static parse_json fromJson(Map<String,dynamic> json) => parse_json(
    name: json["Counsellor Name"], 
    date: json["Date"], 
    time: json["Time"],
    );
}

Stream<List<parse_json>> get_data() => 
  FirebaseFirestore.instance.collection('Appointments')
  .where("uid",isEqualTo: FirebaseAuth.instance.currentUser?.email)
  .snapshots()
  .map((snapshots) =>
  snapshots.docs.map((doc) => parse_json.fromJson(doc.data())).toList()
  );