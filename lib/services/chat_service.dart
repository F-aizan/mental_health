import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _firestore.collection('Appointments');

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection('Chats');

  String? get currentUid => _auth.currentUser?.uid;

  bool canAccessChat(Map<String, dynamic> appointment) {
    final uid = currentUid;

    if (uid == null) return false;

    final status = appointment['status']?.toString().toLowerCase();

    final mode = appointment['sessionMode']?.toString().toLowerCase();

    final clientUid = appointment['uid']?.toString();
    final counsellorUid = appointment['counsellorUid']?.toString();

    if (status != 'confirmed' || mode != 'online') {
      return false;
    }

    if (uid != clientUid && uid != counsellorUid) {
      return false;
    }

    final startAt = appointment['startAt'];
    final endAt = appointment['endAt'];

    if (startAt is! Timestamp || endAt is! Timestamp) {
      return false;
    }

    final now = DateTime.now();
    final start = startAt.toDate();
    final end = endAt.toDate();

    return !now.isBefore(start) && now.isBefore(end);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> getMessages(
    String appointmentId,
  ) {
    return _chats
        .doc(appointmentId)
        .collection('Messages')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> sendMessage({
    required String appointmentId,
    required String message,
  }) async {
    final uid = currentUid;

    if (uid == null) {
      throw Exception('Please sign in to send messages.');
    }

    final trimmedMessage = message.trim();

    if (trimmedMessage.isEmpty) return;

    final appointmentRef = _appointments.doc(appointmentId);
    final appointmentSnapshot = await appointmentRef.get();

    if (!appointmentSnapshot.exists) {
      throw Exception('Appointment not found.');
    }

    final appointment = appointmentSnapshot.data()!;

    if (!canAccessChat(appointment)) {
      throw Exception('Chat is not available for this appointment.');
    }

    final clientUid = appointment['uid'].toString();
    final counsellorUid = appointment['counsellorUid'].toString();

    final userSnapshot = await _firestore.collection('Users').doc(uid).get();

    final senderName = userSnapshot.data()?['Name']?.toString() ?? 'User';

    final chatRef = _chats.doc(appointmentId);

    await chatRef.set({
      'appointmentId': appointmentId,
      'clientUid': clientUid,
      'counsellorUid': counsellorUid,
      'lastMessage': trimmedMessage,
      'lastMessageAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await chatRef.collection('Messages').add({
      'senderId': uid,
      'senderName': senderName,
      'message': trimmedMessage,
      'createdAt': FieldValue.serverTimestamp(),
      'isRead': false,
    });
  }
}
