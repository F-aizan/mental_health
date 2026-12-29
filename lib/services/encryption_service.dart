import 'dart:convert';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:libsignal/libsignal.dart';
import 'package:material_ui/material_ui.dart';
import 'package:synchronized/synchronized.dart';
import 'signal_store_service.dart';
import 'dart:typed_data';

class EncryptionService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static final Lock _storeLock = Lock();

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage();

  static const String _identityKeyName = 'signal_identity_';
  static const String _registrationKeyName = 'signal_registration_';

  static bool _initialized = false;

  static SignalStoreService? _signalStores;

  /// Establish a Signal session with another MindCare user.
  ///
  /// The recipient bundle must contain their public identity,
  /// signed prekey, Kyber prekey and optional one-time prekey.
  Future<void> establishSession({
    required String recipientUid,
    required PreKeyBundle recipientBundle,
  }) async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      throw Exception('Please sign in first.');
    }

    if (recipientUid.isEmpty || recipientUid == currentUser.uid) {
      throw ArgumentError('Invalid recipient UID.');
    }

    final stores = signalStores;

    // Device ID 1 represents this Android installation in the
    // current single-device-per-account implementation.
    final localAddress = ProtocolAddress(name: currentUser.uid, deviceId: 1);

    final remoteAddress = ProtocolAddress(name: recipientUid, deviceId: 1);

    try {
      await stores.runSerialized(remoteAddress, () async {
        final exists = await stores.containsSession(remoteAddress);

        if (exists) {
          return;
        }

        final builder = SessionBuilder(
          localAddress: localAddress,
          sessionStore: stores,
          identityKeyStore: stores,
        );

        await builder.processPreKeyBundle(remoteAddress, recipientBundle);
      });
    } finally {
      localAddress.dispose();
      remoteAddress.dispose();
    }
  }

  Future<PreKeyBundle> fetchRecipientPreKeyBundle({
    required String recipientUid,
  }) async {
    final currentUser = _auth.currentUser;

    if (currentUser == null) {
      throw Exception('Please sign in first.');
    }

    if (recipientUid.isEmpty || recipientUid == currentUser.uid) {
      throw ArgumentError('Invalid recipient UID.');
    }

    final userRef = _firestore.collection('Users').doc(recipientUid);

    // 1. Fetch recipient's identity information.
    final userSnapshot = await userRef.get();

    if (!userSnapshot.exists) {
      throw Exception('Recipient profile not found.');
    }

    final userData = userSnapshot.data()!;

    // 2. Fetch signed prekey.
    final signedSnapshot = await userRef
        .collection('signalPreKeys')
        .doc('signed')
        .get();

    if (!signedSnapshot.exists) {
      throw Exception('Recipient signed prekey not found.');
    }

    // 3. Fetch Kyber prekey.
    final kyberSnapshot = await userRef
        .collection('signalPreKeys')
        .doc('kyber')
        .get();

    if (!kyberSnapshot.exists) {
      throw Exception('Recipient Kyber prekey not found.');
    }

    final signedData = signedSnapshot.data()!;
    final kyberData = kyberSnapshot.data()!;

    // 4. Validate and decode required public keys.
    Uint8List decodeKey(Map<String, dynamic> data, String field) {
      final value = data[field];

      if (value is! String || value.isEmpty) {
        throw FormatException('Missing public key: $field');
      }

      return base64Decode(value);
    }

    int readId(Map<String, dynamic> data, String field) {
      final value = data[field];

      if (value is! num) {
        throw FormatException('Invalid key ID: $field');
      }

      return value.toInt();
    }

    final identityKey = userData['encryptionIdentityPublicKey'];
    final registrationId = userData['encryptionRegistrationId'];

    if (identityKey is! String ||
        identityKey.isEmpty ||
        registrationId is! num) {
      throw FormatException('Recipient identity information is incomplete.');
    }

    // 5. Claim an available one-time prekey.
    final oneTimeQuery = await userRef
        .collection('signalOneTimePreKeys')
        .orderBy('id')
        .limit(20)
        .get();

    Map<String, dynamic>? claimedPreKey;

    for (final candidate in oneTimeQuery.docs) {
      claimedPreKey = await _firestore.runTransaction((transaction) async {
        final freshSnapshot = await transaction.get(candidate.reference);

        if (!freshSnapshot.exists) {
          return null;
        }

        final keyData = freshSnapshot.data();

        if (keyData == null) {
          return null;
        }

        transaction.delete(candidate.reference);

        return keyData;
      });

      if (claimedPreKey != null) break;
    }

    // 6. Construct the recipient's Signal prekey bundle.
    return PreKeyBundle(
      registrationId: registrationId.toInt(),
      deviceId: 1,
      preKeyId: claimedPreKey == null ? null : readId(claimedPreKey, 'id'),
      preKeyPublic: claimedPreKey == null
          ? null
          : decodeKey(claimedPreKey, 'publicKey'),
      signedPreKeyId: readId(signedData, 'id'),
      signedPreKeyPublic: decodeKey(signedData, 'publicKey'),
      signedPreKeySignature: decodeKey(signedData, 'signature'),
      identityKey: base64Decode(identityKey),
      kyberPreKeyId: readId(kyberData, 'id'),
      kyberPreKeyPublic: decodeKey(kyberData, 'publicKey'),
      kyberPreKeySignature: decodeKey(kyberData, 'signature'),
    );
  }

  Future<void> ensureSessionWithRecipient({
    required String recipientUid,
  }) async {
    // Initialize Signal and open the local stores.
    await initialize();
    await ensureIdentityRegistered();

    // Ensure this device has published its own public prekeys.
    await generateAndPublishPreKeys();

    final stores = signalStores;
    final remoteAddress = ProtocolAddress(name: recipientUid, deviceId: 1);

    try {
      // Reuse an existing session if available.
      final sessionExists = await stores.containsSession(remoteAddress);

      if (sessionExists) return;
    } finally {
      remoteAddress.dispose();
    }

    // Retrieve recipient's public prekey bundle.
    final bundle = await fetchRecipientPreKeyBundle(recipientUid: recipientUid);

    // Establish and persist the Signal session.
    await establishSession(recipientUid: recipientUid, recipientBundle: bundle);
  }

  /// Generates and publishes the first set of public Signal prekeys.
  /// Private records are stored only in the encrypted local database.
  Future<void> generateAndPublishPreKeys() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    final stores = signalStores;
    final uid = user.uid;

    const oneTimePreKeyCount = 20;

    final publishedFlag = 'signal_prekeys_published_v1_$uid';

    final alreadyPublished = await _secureStorage.read(key: publishedFlag);

    // 1. Generate a signed prekey if one does not exist.
    var signedIds = await stores.getAllSignedPreKeyIds();

    if (signedIds.isEmpty) {
      const signedId = 1;

      final privateKey = PrivateKey.generate();
      final publicKey = privateKey.getPublicKey();

      final signature = stores.identityKeyPair.sign(
        message: publicKey.serialize().toList(),
      );

      final signedRecord = SignedPreKeyRecord(
        id: signedId,
        timestamp: BigInt.from(DateTime.now().millisecondsSinceEpoch),
        publicKey: publicKey,
        privateKey: privateKey,
        signature: signature.toList(),
      );

      await stores.storeSignedPreKey(signedId, signedRecord);

      signedRecord.dispose();
      signedIds = await stores.getAllSignedPreKeyIds();
    }

    // 2. Generate a Kyber prekey if one does not exist.
    var kyberIds = await stores.getAllKyberPreKeyIds();

    if (kyberIds.isEmpty) {
      const kyberId = 1;

      final keyPair = KyberKeyPair.generate();

      final signature = stores.identityKeyPair.sign(
        message: keyPair.getPublicKey().serialize().toList(),
      );

      final kyberRecord = KyberPreKeyRecord.create(
        id: kyberId,
        timestamp: BigInt.from(DateTime.now().millisecondsSinceEpoch),
        keyPair: keyPair,
        signature: signature.toList(),
      );

      await stores.storeLastResortKyberPreKey(kyberId, kyberRecord);

      kyberRecord.dispose();
      keyPair.dispose();

      kyberIds = await stores.getAllKyberPreKeyIds();
    }

    if (signedIds.isEmpty || kyberIds.isEmpty) {
      throw StateError('Could not create Signal prekeys.');
    }

    // 3. Load the latest signed and Kyber prekeys.
    signedIds.sort();
    kyberIds.sort();

    final signedId = signedIds.last;
    final kyberId = kyberIds.last;

    final signedRecord = await stores.loadSignedPreKey(signedId);
    final kyberRecord = await stores.loadKyberPreKey(kyberId);

    if (signedRecord == null || kyberRecord == null) {
      throw StateError('Signal prekey records could not be loaded.');
    }

    // 4. Publish only public signed and Kyber key material.
    final userRef = _firestore.collection('Users').doc(uid);

    final batch = _firestore.batch();

    batch.set(userRef.collection('signalPreKeys').doc('signed'), {
      'id': signedId,
      'publicKey': base64Encode(signedRecord.publicKey()),
      'signature': base64Encode(signedRecord.signature()),
      'timestamp': signedRecord.timestamp().toInt(),
      'version': 1,
    });

    batch.set(userRef.collection('signalPreKeys').doc('kyber'), {
      'id': kyberId,
      'publicKey': base64Encode(kyberRecord.getPublicKey().serialize()),
      'signature': base64Encode(kyberRecord.signature()),
      'timestamp': kyberRecord.timestamp().toInt(),
      'version': 1,
    });

    // 5. Publish one-time prekeys only on initial publication.
    // This prevents consumed keys from being republished on login.
    if (alreadyPublished != 'true') {
      var preKeyIds = await stores.getAllPreKeyIds();

      var nextId = preKeyIds.isEmpty
          ? 1
          : (preKeyIds.reduce((a, b) => a > b ? a : b) + 1);

      while (preKeyIds.length < oneTimePreKeyCount) {
        final privateKey = PrivateKey.generate();
        final publicKey = privateKey.getPublicKey();

        final record = PreKeyRecord(
          id: nextId,
          publicKey: publicKey,
          privateKey: privateKey,
        );

        await stores.storePreKey(nextId, record);

        record.dispose();

        nextId++;
        preKeyIds = await stores.getAllPreKeyIds();
      }

      for (final id in preKeyIds) {
        final record = await stores.loadPreKey(id);

        if (record == null) {
          throw StateError('Prekey $id could not be loaded.');
        }

        batch.set(userRef.collection('signalOneTimePreKeys').doc('$id'), {
          'id': id,
          'publicKey': base64Encode(record.publicKey()),
          'version': 1,
        });
      }
    }

    // Commit public key publication before marking it complete.
    await batch.commit();

    if (alreadyPublished != 'true') {
      await _secureStorage.write(key: publishedFlag, value: 'true');
    }

    signedRecord.dispose();
    kyberRecord.dispose();
  }

  SignalStoreService get signalStores {
    final stores = _signalStores;
    if (stores == null) {
      throw StateError(
        'Signal stores are not open. Register the identity first.',
      );
    }
    return stores;
  }

  static Future<void> initialize() async {
    if (_initialized) return;

    await LibSignal.init();
    _initialized = true;
  }

  /// Encrypts a message for a recipient with an established Signal session.
  Future<Map<String, dynamic>> encryptMessage({
    required String recipientUid,
    required String plaintext,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) throw Exception('Please sign in first.');

    final stores = signalStores;

    final localAddress = ProtocolAddress(name: uid, deviceId: 1);

    final remoteAddress = ProtocolAddress(
      name: recipientUid, // senderUid in decryptMessage
      deviceId: 1,
    );

    try {
      return await stores.runSerialized(remoteAddress, () async {
        final cipher = SessionCipher(
          localAddress: localAddress,
          sessionStore: stores,
          identityKeyStore: stores,
          preKeyStore: stores,
          signedPreKeyStore: stores,
          kyberPreKeyStore: stores,
        );

        final encrypted = await cipher.encrypt(
          remoteAddress,
          Uint8List.fromList(utf8.encode(plaintext)),
        );

        return {
          'ciphertext': base64Encode(encrypted.ciphertext),
          'messageType': encrypted.isPreKeyMessage ? 3 : 1,
          'encryptionVersion': 1,
        };
      });
    } finally {
      localAddress.dispose();
      remoteAddress.dispose();
    }
  }

  /// Decrypts a message received from another MindCare user.
  /// Decrypts a message and caches its plaintext locally.
  Future<String> decryptMessage({
    required String senderUid,
    required String ciphertext,
    required int messageType,
    required String messageId,
  }) async {
    final uid = _auth.currentUser?.uid;

    if (uid == null) {
      throw Exception('Please sign in first.');
    }

    if (messageType != 1 && messageType != 3) {
      throw FormatException('Unsupported Signal message type.');
    }

    final stores = signalStores;

    final localAddress = ProtocolAddress(name: uid, deviceId: 1);

    final remoteAddress = ProtocolAddress(name: senderUid, deviceId: 1);

    try {
      return await stores.runSerialized(remoteAddress, () async {
        // First check the persistent local cache.
        final cachedMessage = await stores.getDecryptedMessage(messageId);

        if (cachedMessage != null) {
          debugPrint('Using cached decrypted message: $messageId');
          return cachedMessage;
        }

        // Decrypt only if the message is not cached.
        final cipher = SessionCipher(
          localAddress: localAddress,
          sessionStore: stores,
          identityKeyStore: stores,
          preKeyStore: stores,
          signedPreKeyStore: stores,
          kyberPreKeyStore: stores,
        );

        final encryptedMessage = CiphertextMessage.fromRaw(
          messageType: messageType,
          ciphertext: Uint8List.fromList(base64Decode(ciphertext)),
        );

        final decrypted = await cipher.decrypt(remoteAddress, encryptedMessage);

        final plaintext = utf8.decode(decrypted);

        // Persist plaintext only after successful decryption.
        await stores.saveDecryptedMessage(
          messageId: messageId,
          plaintext: plaintext,
        );

        return plaintext;
      });
    } finally {
      localAddress.dispose();
      remoteAddress.dispose();
    }
  }

  Future<String?> getCachedOutgoingMessage(String messageId) async {
    return signalStores.getOutgoingMessage(messageId);
  }

  /// Loads or creates the user's existing Signal identity.
  /// Private identity material remains on this device.
  Future<void> ensureIdentityRegistered() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('Please sign in first.');
    }

    if (!LibSignal.isInitialized) {
      throw Exception('LibSignal has not been initialized.');
    }

    final uid = user.uid;

    final privateStorageKey = '$_identityKeyName$uid';
    final registrationStorageKey = '$_registrationKeyName$uid';

    final userRef = _firestore.collection('Users').doc(uid);

    final savedIdentity = await _secureStorage.read(key: privateStorageKey);

    final savedRegistrationId = await _secureStorage.read(
      key: registrationStorageKey,
    );

    final userSnapshot = await userRef.get();

    if (!userSnapshot.exists) {
      throw Exception('User profile not found.');
    }

    final firestoreData = userSnapshot.data()!;
    final existingPublicKey = firestoreData['encryptionIdentityPublicKey']
        ?.toString();

    late IdentityKeyPair identity;
    late int registrationId;

    if (savedIdentity != null && savedRegistrationId != null) {
      identity = IdentityKeyPair.deserialize(
        bytes: base64Decode(savedIdentity),
      );

      registrationId = int.parse(savedRegistrationId);
    } else {
      if (existingPublicKey != null) {
        throw Exception(
          'Your encryption identity exists on the server, '
          'but its private key is missing on this device. '
          'Identity recovery is required.',
        );
      }

      identity = IdentityKeyPair.generate();
      registrationId = Random.secure().nextInt(16380) + 1;

      await _secureStorage.write(
        key: privateStorageKey,
        value: base64Encode(identity.serialize()),
      );

      await _secureStorage.write(
        key: registrationStorageKey,
        value: registrationId.toString(),
      );
    }

    try {
      final publicKey = base64Encode(identity.publicKey);

      await _firestore.runTransaction((transaction) async {
        final snapshot = await transaction.get(userRef);

        if (!snapshot.exists) {
          throw Exception('User profile not found.');
        }

        final data = snapshot.data()!;
        final serverKey = data['encryptionIdentityPublicKey']?.toString();

        if (serverKey != null && serverKey != publicKey) {
          throw Exception(
            'Encryption identity mismatch. '
            'Do not replace this identity without verification.',
          );
        }

        transaction.set(userRef, {
          'encryptionIdentityPublicKey': publicKey,
          'encryptionRegistrationId': registrationId,
          'encryptionProtocol': 'libsignal',
          'encryptionVersion': 1,
        }, SetOptions(merge: true));
      });

      // Open the persistent Signal stores using the existing identity.
      // Open the correct persistent Signal stores for this Firebase user.
      await _storeLock.synchronized(() async {
        // Close the previous account's stores if a different
        // Firebase user has logged in.
        if (_signalStores != null && _signalStores!.uid != uid) {
          await _signalStores!.close();
          _signalStores = null;
        }

        // Open stores only when they are not already open.
        if (_signalStores == null) {
          final storeIdentity = IdentityKeyPair.deserialize(
            bytes: identity.serialize(),
          );

          try {
            _signalStores = await SignalStoreService.open(
              uid: uid,
              identityKeyPair: storeIdentity,
              registrationId: registrationId,
            );
          } catch (_) {
            storeIdentity.dispose();
            rethrow;
          }
        }
      });
    } finally {
      identity.dispose();
    }
  }
}
