import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

bool canShowChat(Map<String, dynamic> appointment) {
  final uid = FirebaseAuth.instance.currentUser?.uid;

  if (uid == null) return false;

  if (appointment['status'] != 'Confirmed') return false;
  if (appointment['sessionMode'] != 'Online') return false;

  if (uid != appointment['uid'] &&
      uid != appointment['counsellorUid']) {
    return false;
  }

  final startAt = appointment['startAt'];
  final endAt = appointment['endAt'];

  if (startAt is! Timestamp || endAt is! Timestamp) {
    return false;
  }

  final now = DateTime.now();

  return !now.isBefore(startAt.toDate()) &&
      now.isBefore(endAt.toDate());
}