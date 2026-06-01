import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/models.dart';

class TodoLocalDb {
  static final TodoLocalDb instance = TodoLocalDb._init();
  static Database? _database;

  TodoLocalDb._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('todos.db');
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
      CREATE TABLE todos (
        id TEXT PRIMARY KEY,
        user_id TEXT NOT NULL,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        is_done INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        priority TEXT NOT NULL,
        due_date INTEGER,
        category TEXT NOT NULL,
        is_deleted INTEGER NOT NULL
      )
    ''');
  }

  Future<void> upsertTodo(Todo todo) async {
    final db = await instance.database;
    await db.insert(
      'todos',
      todo.toSqlMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertAll(List<Todo> todos) async {
    final db = await instance.database;
    Batch batch = db.batch();
    for (var todo in todos) {
      batch.insert(
        'todos',
        todo.toSqlMap(),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Future<List<Todo>> getAllTodos(String userId) async {
    final db = await instance.database;
    final result = await db.query(
      'todos',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'created_at DESC',
    );
    return result.map((json) => Todo.fromSqlMap(json)).toList();
  }

  Future<void> deleteTodo(String id) async {
    final db = await instance.database;
    await db.delete(
      'todos',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> clearTrash(String userId) async {
    final db = await instance.database;
    await db.delete(
      'todos',
      where: 'user_id = ? AND is_deleted = 1',
      whereArgs: [userId],
    );
  }
}
