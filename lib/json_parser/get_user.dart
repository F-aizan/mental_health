import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';


//Parsing Json for nam
class get_name{
  final String name;
  
  const get_name({
    required this.name
  });

  static get_name fromJson(Map<String,dynamic> json) => get_name(
    name: json["Name"],

  );
}

//fetching name
Stream<List<get_name>> fetch_name() =>
  FirebaseFirestore.instance.collection('Users')
  .where("Email",isEqualTo: FirebaseAuth.instance.currentUser!.email)
  .snapshots()
  .map((snapshots) => 
  snapshots.docs.map((doc) => get_name.fromJson(doc.data())).toList());