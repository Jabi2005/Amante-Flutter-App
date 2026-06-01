import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class AuthLocalDb {
  static final AuthLocalDb instance = AuthLocalDb._init();
  static Database? _database;

  AuthLocalDb._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('auth.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 1,
      onCreate: _createDB,
    );
  }

  Future _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users (
        id TEXT PRIMARY KEY,
        email TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        sync_status INTEGER NOT NULL
      )
    ''');
  }

  String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  Future<void> saveUserLocally(String id, String email, String password, int syncStatus) async {
    final db = await instance.database;
    await db.insert(
      'users',
      {
        'id': id,
        'email': email.trim().toLowerCase(),
        'password_hash': _hashPassword(password),
        'sync_status': syncStatus,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<Map<String, dynamic>?> authenticateOffline(String email, String password) async {
    final db = await instance.database;
    final hashed = _hashPassword(password);
    
    final result = await db.query(
      'users',
      where: 'email = ? AND password_hash = ?',
      whereArgs: [email.trim().toLowerCase(), hashed],
    );
    
    if (result.isNotEmpty) {
      return result.first;
    }
    return null;
  }

  Future<List<Map<String, dynamic>>> getPendingUsers() async {
    final db = await instance.database;
    return await db.query(
      'users',
      where: 'sync_status = ?',
      whereArgs: [0],
    );
  }

  Future<void> markUserSynced(String id) async {
    final db = await instance.database;
    await db.update(
      'users',
      {'sync_status': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }
}
