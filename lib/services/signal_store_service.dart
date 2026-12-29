import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:libsignal/libsignal.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite_sqlcipher/sqflite.dart';
import 'package:synchronized/synchronized.dart';

/// Persistent, encrypted local storage for Signal Protocol.
///
/// Each Firebase account receives its own encrypted database.
class SignalStoreService
    implements
        SessionStore,
        IdentityKeyStore,
        PreKeyStore,
        SignedPreKeyStore,
        KyberPreKeyStore {
  SignalStoreService._({
    required this.uid,
    required this.database,
    required this.identityKeyPair,
    required this.registrationId,
  });

  final String uid;

  final Database database;
  final IdentityKeyPair identityKeyPair;
  final int registrationId;

  static const FlutterSecureStorage _secureStorage = FlutterSecureStorage();

  static const String _databasePasswordPrefix = 'signal_database_password_';

  static final Map<String, Lock> _addressLocks = {};

  static const String _recordsTable = 'signal_records';
  static const String _kyberKindTable = 'signal_kyber_kind';
  static const String _usedKyberTable = 'signal_used_kyber';

  /// Retrieve an already decrypted incoming message.
  Future<String?> getDecryptedMessage(String messageId) async {
    final bytes = await _read('incoming_messages_v1', messageId);

    if (bytes == null) return null;

    return utf8.decode(bytes);
  }

  /// Save a successfully decrypted incoming message.
  Future<void> saveDecryptedMessage({
    required String messageId,
    required String plaintext,
  }) async {
    await _write('incoming_messages_v1', messageId, utf8.encode(plaintext));
  }

  /// Save the sender's original message in the encrypted local database.
  Future<void> saveOutgoingMessage({
    required String messageId,
    required String plaintext,
  }) async {
    await _write('outgoing_messages_v1', messageId, utf8.encode(plaintext));
  }

  /// Retrieve the sender's original message.
  Future<String?> getOutgoingMessage(String messageId) async {
    final bytes = await _read('outgoing_messages_v1', messageId);

    if (bytes == null) return null;

    return utf8.decode(bytes);
  }

  /// Remove a cached message if its Firestore upload fails.
  Future<void> deleteOutgoingMessage(String messageId) async {
    await _delete('outgoing_messages_v1', messageId);
  }

  /// Open or create the encrypted database for the signed-in user.
  static Future<SignalStoreService> open({
    required String uid,
    required IdentityKeyPair identityKeyPair,
    required int registrationId,
  }) async {
    if (uid.isEmpty) {
      throw ArgumentError('User ID cannot be empty.');
    }

    final passwordKey = '$_databasePasswordPrefix$uid';

    var password = await _secureStorage.read(key: passwordKey);

    final dbPath = p.join(await getDatabasesPath(), 'mindcare_signal_$uid.db');

    final exists = await databaseExists(dbPath);

    // Never silently replace a missing database password when
    // an encrypted database already exists.
    if (password == null && exists) {
      throw StateError(
        'The Signal database exists but its password is missing. '
        'Do not create a replacement database automatically.',
      );
    }

    if (password == null) {
      final random = Random.secure();

      final bytes = List<int>.generate(32, (_) => random.nextInt(256));

      password = base64UrlEncode(bytes);

      await _secureStorage.write(key: passwordKey, value: password);
    }

    final db = await openDatabase(
      dbPath,
      password: password,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');

        await db.rawQuery('PRAGMA journal_mode = DELETE');

        await db.execute('PRAGMA synchronous = FULL');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_recordsTable (
            store TEXT NOT NULL,
            record_key TEXT NOT NULL,
            value BLOB NOT NULL,
            PRIMARY KEY (store, record_key)
          )
        ''');

        await db.execute('''
          CREATE TABLE $_kyberKindTable (
            id INTEGER PRIMARY KEY,
            kind TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE $_usedKyberTable (
            agreement_key TEXT PRIMARY KEY,
            kyber_id INTEGER NOT NULL,
            signed_prekey_id INTEGER NOT NULL,
            base_key TEXT NOT NULL
          )
        ''');
      },
    );

    return SignalStoreService._(
      uid: uid,
      database: db,
      identityKeyPair: identityKeyPair,
      registrationId: registrationId,
    );
  }

  // -------------------------------------------------------
  // Database helpers
  // -------------------------------------------------------

  Future<List<int>?> _read(String store, String key) async {
    final rows = await database.query(
      _recordsTable,
      columns: ['value'],
      where: 'store = ? AND record_key = ?',
      whereArgs: [store, key],
      limit: 1,
    );

    if (rows.isEmpty) return null;

    return List<int>.from(rows.first['value'] as List);
  }

  Future<void> _write(String store, String key, List<int> value) async {
    await database.insert(_recordsTable, {
      'store': store,
      'record_key': key,
      'value': Uint8List.fromList(value),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> _delete(String store, String key) async {
    await database.delete(
      _recordsTable,
      where: 'store = ? AND record_key = ?',
      whereArgs: [store, key],
    );
  }

  Future<bool> _contains(String store, String key) async {
    final rows = await database.query(
      _recordsTable,
      columns: ['record_key'],
      where: 'store = ? AND record_key = ?',
      whereArgs: [store, key],
      limit: 1,
    );

    return rows.isNotEmpty;
  }

  Future<List<int>> _allIds(String store) async {
    final rows = await database.query(
      _recordsTable,
      columns: ['record_key'],
      where: 'store = ?',
      whereArgs: [store],
    );

    return rows.map((row) => int.parse(row['record_key'].toString())).toList();
  }

  /// Serialize the complete ratchet operation, not just database writes.
  ///
  /// Use this around SessionBuilder and SessionCipher operations.
  Future<T> runSerialized<T>(
    ProtocolAddress address,
    Future<T> Function() operation,
  ) {
    final key = '${address.name()}:${address.deviceId()}';

    final lock = _addressLocks.putIfAbsent(key, Lock.new);

    return lock.synchronized(operation);
  }

  // -------------------------------------------------------
  // IdentityKeyStore
  // -------------------------------------------------------

  @override
  Future<IdentityKeyPair> getIdentityKeyPair() async {
    return identityKeyPair;
  }

  @override
  Future<int> getLocalRegistrationId() async {
    return registrationId;
  }

  String _identityKey(ProtocolAddress address) {
    return address.name();
  }

  @override
  Future<bool> saveIdentity(
    ProtocolAddress address,
    PublicKey identityKey,
  ) async {
    final key = _identityKey(address);

    final existingBytes = await _read('identities', key);

    if (existingBytes == null) {
      await _write('identities', key, identityKey.serialize());

      return true;
    }

    final existing = PublicKey.deserialize(bytes: existingBytes);

    try {
      if (existing.equals(other: identityKey)) {
        return false;
      }

      // Never silently replace an existing trusted identity.
      // Identity changes require a separate verification process.
      return false;
    } finally {
      existing.dispose();
    }
  }

  @override
  Future<PublicKey?> getIdentity(ProtocolAddress address) async {
    final bytes = await _read('identities', _identityKey(address));

    if (bytes == null) return null;

    return PublicKey.deserialize(bytes: bytes);
  }

  @override
  Future<bool> isTrustedIdentity(
    ProtocolAddress address,
    PublicKey identityKey,
    Direction direction,
  ) async {
    final existing = await getIdentity(address);

    if (existing == null) return true;

    try {
      return existing.equals(other: identityKey);
    } finally {
      existing.dispose();
    }
  }

  // -------------------------------------------------------
  // SessionStore
  // -------------------------------------------------------

  String _sessionKey(ProtocolAddress address) {
    return '${address.name()}:${address.deviceId()}';
  }

  @override
  Future<SessionRecord?> loadSession(ProtocolAddress address) async {
    final bytes = await _read('sessions', _sessionKey(address));

    if (bytes == null) return null;

    return SessionRecord.deserialize(bytes: bytes);
  }

  @override
  Future<void> storeSession(
    ProtocolAddress address,
    SessionRecord record,
  ) async {
    await _write('sessions', _sessionKey(address), record.serialize());
  }

  @override
  Future<bool> containsSession(ProtocolAddress address) async {
    return _contains('sessions', _sessionKey(address));
  }

  @override
  Future<void> deleteSession(ProtocolAddress address) async {
    await _delete('sessions', _sessionKey(address));
  }

  @override
  Future<void> deleteAllSessions(String name) async {
    final prefix = '$name:';

    final rows = await database.query(
      _recordsTable,
      columns: ['record_key'],
      where: 'store = ?',
      whereArgs: ['sessions'],
    );

    for (final row in rows) {
      final key = row['record_key'].toString();

      if (key.startsWith(prefix)) {
        await _delete('sessions', key);
      }
    }
  }

  @override
  Future<List<int>> getSubDeviceSessions(String name) async {
    final prefix = '$name:';

    final rows = await database.query(
      _recordsTable,
      columns: ['record_key'],
      where: 'store = ?',
      whereArgs: ['sessions'],
    );

    return rows
        .map((row) => row['record_key'].toString())
        .where((key) => key.startsWith(prefix))
        .map((key) => int.parse(key.substring(prefix.length)))
        .toList();
  }

  // -------------------------------------------------------
  // PreKeyStore
  // -------------------------------------------------------

  @override
  Future<PreKeyRecord?> loadPreKey(int preKeyId) async {
    final bytes = await _read('prekeys', preKeyId.toString());

    if (bytes == null) return null;

    return PreKeyRecord.deserialize(bytes: bytes);
  }

  @override
  Future<void> storePreKey(int preKeyId, PreKeyRecord record) async {
    await _write('prekeys', preKeyId.toString(), record.serialize());
  }

  @override
  Future<bool> containsPreKey(int preKeyId) {
    return _contains('prekeys', preKeyId.toString());
  }

  @override
  Future<void> removePreKey(int preKeyId) async {
    await _delete('prekeys', preKeyId.toString());
  }

  @override
  Future<List<int>> getAllPreKeyIds() {
    return _allIds('prekeys');
  }

  // -------------------------------------------------------
  // SignedPreKeyStore
  // -------------------------------------------------------

  @override
  Future<SignedPreKeyRecord?> loadSignedPreKey(int signedPreKeyId) async {
    final bytes = await _read('signed_prekeys', signedPreKeyId.toString());

    if (bytes == null) return null;

    return SignedPreKeyRecord.deserialize(bytes: bytes);
  }

  @override
  Future<void> storeSignedPreKey(
    int signedPreKeyId,
    SignedPreKeyRecord record,
  ) async {
    await _write(
      'signed_prekeys',
      signedPreKeyId.toString(),
      record.serialize(),
    );
  }

  @override
  Future<bool> containsSignedPreKey(int signedPreKeyId) {
    return _contains('signed_prekeys', signedPreKeyId.toString());
  }

  @override
  Future<void> removeSignedPreKey(int signedPreKeyId) async {
    await _delete('signed_prekeys', signedPreKeyId.toString());
  }

  @override
  Future<List<int>> getAllSignedPreKeyIds() {
    return _allIds('signed_prekeys');
  }

  // -------------------------------------------------------
  // KyberPreKeyStore
  // -------------------------------------------------------

  @override
  Future<KyberPreKeyRecord?> loadKyberPreKey(int kyberPreKeyId) async {
    final bytes = await _read('kyber_prekeys', kyberPreKeyId.toString());

    if (bytes == null) return null;

    return KyberPreKeyRecord.deserialize(bytes: bytes);
  }

  /// Store a one-time Kyber pre-key.
  @override
  Future<void> storeKyberPreKey(
    int kyberPreKeyId,
    KyberPreKeyRecord record,
  ) async {
    await database.transaction((txn) async {
      await txn.insert(_recordsTable, {
        'store': 'kyber_prekeys',
        'record_key': kyberPreKeyId.toString(),
        'value': record.serialize(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.insert(_kyberKindTable, {
        'id': kyberPreKeyId,
        'kind': 'one_time',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  /// Store a reusable last-resort Kyber pre-key.
  Future<void> storeLastResortKyberPreKey(
    int kyberPreKeyId,
    KyberPreKeyRecord record,
  ) async {
    await database.transaction((txn) async {
      await txn.insert(_recordsTable, {
        'store': 'kyber_prekeys',
        'record_key': kyberPreKeyId.toString(),
        'value': record.serialize(),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await txn.insert(_kyberKindTable, {
        'id': kyberPreKeyId,
        'kind': 'last_resort',
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    });
  }

  @override
  Future<bool> containsKyberPreKey(int kyberPreKeyId) {
    return _contains('kyber_prekeys', kyberPreKeyId.toString());
  }

  @override
  Future<bool> markKyberPreKeyUsed(
    int kyberPreKeyId,
    int signedPreKeyId,
    PublicKey baseKey,
  ) async {
    final baseKeyString = base64Encode(baseKey.serialize());

    final agreementKey = '$kyberPreKeyId/$signedPreKeyId/$baseKeyString';

    return database.transaction((txn) async {
      final existing = await txn.query(
        _usedKyberTable,
        columns: ['agreement_key'],
        where: 'agreement_key = ?',
        whereArgs: [agreementKey],
        limit: 1,
      );

      if (existing.isNotEmpty) {
        return false;
      }

      await txn.insert(_usedKyberTable, {
        'agreement_key': agreementKey,
        'kyber_id': kyberPreKeyId,
        'signed_prekey_id': signedPreKeyId,
        'base_key': baseKeyString,
      });

      final kindRows = await txn.query(
        _kyberKindTable,
        columns: ['kind'],
        where: 'id = ?',
        whereArgs: [kyberPreKeyId],
        limit: 1,
      );

      final kind = kindRows.isEmpty
          ? 'one_time'
          : kindRows.first['kind'].toString();

      // One-time keys must no longer be served after use.
      // Last-resort keys remain available, protected by the
      // recorded agreement triples.
      if (kind == 'one_time') {
        await txn.delete(
          _recordsTable,
          where: 'store = ? AND record_key = ?',
          whereArgs: ['kyber_prekeys', kyberPreKeyId.toString()],
        );

        await txn.delete(
          _kyberKindTable,
          where: 'id = ?',
          whereArgs: [kyberPreKeyId],
        );
      }

      return true;
    });
  }

  @override
  Future<void> removeKyberPreKey(int kyberPreKeyId) async {
    await database.transaction((txn) async {
      await txn.delete(
        _recordsTable,
        where: 'store = ? AND record_key = ?',
        whereArgs: ['kyber_prekeys', kyberPreKeyId.toString()],
      );

      await txn.delete(
        _kyberKindTable,
        where: 'id = ?',
        whereArgs: [kyberPreKeyId],
      );
    });
  }

  @override
  Future<List<int>> getAllKyberPreKeyIds() {
    return _allIds('kyber_prekeys');
  }

  // -------------------------------------------------------
  // Close
  // -------------------------------------------------------

  Future<void> close() async {
    await database.close();
    identityKeyPair.dispose();
  }
}
