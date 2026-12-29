import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mindcare_mentalwellness/services/encryption_service.dart';

import '../services/chat_service.dart';

class ChatScreen extends StatefulWidget {
  final String appointmentId;

  const ChatScreen({super.key, required this.appointmentId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _messageController = TextEditingController();

  // Keep each decryption operation so rebuilds don't decrypt
  // the same Signal message more than once.
  final Map<String, Future<String>> _decryptionFutures = {};
  final Map<String, Future<String?>> _outgoingMessageFutures = {};

  bool _sending = false;
  Timer? _accessTimer;

  @override
  void initState() {
    super.initState();

    _accessTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _accessTimer?.cancel();
    _messageController.dispose();
    super.dispose();
  }

  Future<String?> _getOutgoingMessageFuture(String messageId) {
    return _outgoingMessageFutures.putIfAbsent(
      messageId,
      () => _chatService.getCachedOutgoingMessage(messageId),
    );
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();

    if (message.isEmpty || _sending) return;

    setState(() => _sending = true);

    try {
      await _chatService.sendMessage(
        appointmentId: widget.appointmentId,
        message: message,
      );

      _messageController.clear();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceFirst('Exception: ', ''))),
      );
    } finally {
      if (mounted) {
        setState(() => _sending = false);
      }
    }
  }

  Future<String> _getDecryptionFuture(
    String messageId,
    Map<String, dynamic> data,
  ) {
    return _decryptionFutures.putIfAbsent(
      messageId,
      () => _chatService.decryptMessageData(data, messageId),
    );
  }

  Widget _buildMessageContent({
    required String messageId,
    required Map<String, dynamic> data,
    required bool isMine,
  }) {
    final textColor = isMine ? Colors.white : Colors.black87;

    // Never display old plaintext Firestore messages as if
    // they were end-to-end encrypted.
    if (data['ciphertext'] == null) {
      return Text(
        'This is a legacy message and cannot be displayed securely.',
        style: TextStyle(color: textColor),
      );
    }

    // A sender cannot normally decrypt their own outgoing
    // Signal ciphertext using the same sending session.
    // We therefore show a delivery placeholder here.
    if (isMine) {
      return FutureBuilder<String?>(
        future: _getOutgoingMessageFuture(messageId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Text(
              'Loading message...',
              style: TextStyle(color: textColor),
            );
          }

          if (snapshot.hasError || snapshot.data == null) {
            return Text(
              'Message unavailable on this device.',
              style: TextStyle(color: textColor),
            );
          }

          return Text(snapshot.data!, style: TextStyle(color: textColor));
        },
      );
    }

    return FutureBuilder<String>(
      future: _getDecryptionFuture(messageId, data),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Text(
            'Decrypting message...',
            style: TextStyle(color: textColor, fontStyle: FontStyle.italic),
          );
        }

        if (snapshot.hasError) {
          return Text(
            'Unable to decrypt this message.',
            style: TextStyle(color: textColor),
          );
        }

        return Text(snapshot.data ?? '', style: TextStyle(color: textColor));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Appointment Chat'),
        backgroundColor: const Color(0xFF6558A5),
        foregroundColor: Colors.white,
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('Appointments')
            .doc(widget.appointmentId)
            .snapshots(),
        builder: (context, appointmentSnapshot) {
          if (appointmentSnapshot.hasError) {
            return const Center(child: Text('Unable to load appointment.'));
          }

          if (!appointmentSnapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final appointmentDoc = appointmentSnapshot.data!;

          if (!appointmentDoc.exists || appointmentDoc.data() == null) {
            return const Center(child: Text('Appointment not found.'));
          }

          final appointment = appointmentDoc.data()!;

          if (!_chatService.canAccessChat(appointment)) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Chat is currently unavailable. '
                  'It can only be used during a confirmed '
                  'online appointment.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          return Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                  stream: _chatService.getMessages(widget.appointmentId),
                  builder: (context, messageSnapshot) {
                    if (messageSnapshot.hasError) {
                      return const Center(
                        child: Text('Unable to load messages.'),
                      );
                    }

                    if (!messageSnapshot.hasData) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    final messages = messageSnapshot.data!.docs;

                    if (messages.isEmpty) {
                      return const Center(
                        child: Text('No messages yet. Start the conversation.'),
                      );
                    }

                    return ListView.builder(
                      reverse: true,
                      padding: const EdgeInsets.all(12),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final messageDoc = messages[index];
                        final data = messageDoc.data();

                        final isMine = data['senderId'] == uid;

                        return Align(
                          alignment: isMine
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.75,
                            ),
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: isMine
                                  ? const Color(0xFF6558A5)
                                  : Colors.grey.shade200,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (!isMine)
                                  Text(
                                    data['senderName']?.toString() ?? 'User',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                      color: Colors.black87,
                                    ),
                                  ),
                                _buildMessageContent(
                                  messageId: messageDoc.id,
                                  data: data,
                                  isMine: isMine,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),

              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _messageController,
                          minLines: 1,
                          maxLines: 4,
                          textCapitalization: TextCapitalization.sentences,
                          decoration: InputDecoration(
                            hintText: 'Type a message...',
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                          ),
                          onSubmitted: (_) => _sendMessage(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        onPressed: _sending ? null : _sendMessage,
                        icon: _sending
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.send),
                        color: const Color(0xFF6558A5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
