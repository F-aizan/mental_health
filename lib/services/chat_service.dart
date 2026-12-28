import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindcare_mentalwellness/services/encryption_service.dart';

class ChatService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final EncryptionService _encryption = EncryptionService();

  CollectionReference<Map<String, dynamic>> get _appointments =>
      _firestore.collection('Appointments');

  CollectionReference<Map<String, dynamic>> get _chats =>
      _firestore.collection('Chats');

  String? get currentUid => _auth.currentUser?.uid;

  Future<void> _ensureEncryptionReady() async {
    await EncryptionService.initialize();
    await _encryption.ensureIdentityRegistered();
  }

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

    return !now.isBefore(startAt.toDate()) && now.isBefore(endAt.toDate());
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

    // Verify appointment access.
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

    final recipientUid = uid == clientUid ? counsellorUid : clientUid;

    // Load sender display name.
    final userSnapshot = await _firestore.collection('Users').doc(uid).get();

    final senderName = userSnapshot.data()?['Name']?.toString() ?? 'User';

    await _ensureEncryptionReady();

    await _encryption.ensureSessionWithRecipient(recipientUid: recipientUid);

    // Encrypt BEFORE writing anything to Firestore.
    // A Signal session must already exist.
    final encrypted = await _encryption.encryptMessage(
      recipientUid: recipientUid,
      plaintext: trimmedMessage,
    );

    final chatRef = _chats.doc(appointmentId);

    final batch = _firestore.batch();

    // No plaintext lastMessage preview.
    batch.set(chatRef, {
      'appointmentId': appointmentId,
      'clientUid': clientUid,
      'counsellorUid': counsellorUid,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'encryptionVersion': 1,
    }, SetOptions(merge: true));

    final messageRef = chatRef.collection('Messages').doc();

    batch.set(messageRef, {
      'senderId': uid,
      'senderName': senderName,
      'ciphertext': encrypted['ciphertext'],
      'messageType': encrypted['messageType'],
      'encryptionVersion': encrypted['encryptionVersion'],
      'createdAt': FieldValue.serverTimestamp(),
      'isRead': false,
    });

    await batch.commit();
  }

  /// Decrypts an individual Firestore message for display.
  Future<String> decryptMessageData(Map<String, dynamic> data) async {
    final senderUid = data['senderId']?.toString();
    final ciphertext = data['ciphertext']?.toString();
    final messageType = data['messageType'];

    if (senderUid == null || ciphertext == null || messageType is! int) {
      throw FormatException('Encrypted message data is incomplete.');
    }

    if (data['encryptionVersion'] != 1) {
      throw FormatException('Unsupported encryption version.');
    }

    try {
      await _ensureEncryptionReady();

      return await _encryption.decryptMessage(
        senderUid: senderUid,
        ciphertext: ciphertext,
        messageType: messageType,
      );
    } catch (e, stackTrace) {
      debugPrint('MESSAGE DECRYPTION ERROR: $e');
      debugPrint('DECRYPTION STACK TRACE: $stackTrace');
      rethrow;
    }
  }
}
