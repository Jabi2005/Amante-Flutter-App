import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:uuid/uuid.dart';
import '../models/models.dart';
import 'todo_local_db.dart';
import 'auth_service.dart';

/// CRUD for TODO items with an Offline-First SQLite + Firebase Sync architecture.
class TodoService {
  static final TodoService _instance = TodoService._internal();
  factory TodoService() => _instance;
  TodoService._internal();

  FirebaseFirestore get _db => FirebaseFirestore.instanceFor(app: Firebase.app());
  String? get _userId => AuthService().currentUserId;
  CollectionReference<Map<String, dynamic>> get _collection => _db.collection('todos');

  final _uuid = const Uuid();
  final _localDb = TodoLocalDb.instance;
  
  // Broadcast stream so multiple listeners (or hot reloads) don't crash
  final _controller = StreamController<List<Todo>>.broadcast();

  // ── Read & Sync ────────────────────────────────────────────────────────────

  /// Returns a stream of local SQLite tasks. Instantly fires local data,
  /// then fetches updates from Firebase in the background and refreshes.
  Stream<List<Todo>> getAllTodos() {
    _syncAndEmit();
    return _controller.stream;
  }

  Future<void> _syncAndEmit() async {
    if (_userId == null) return;
    
    if (kIsWeb) {
      // ON WEB: Fetch directly from Firebase and bypass SQLite
      try {
        final snap = await _collection.where('user_id', isEqualTo: _userId).orderBy('created_at', descending: true).get();
        final remoteTodos = snap.docs.map(Todo.fromDoc).toList();
        _controller.add(remoteTodos);
      } catch (e) {
        // ignore: empty_catches
      }
      return;
    }

    // 1. Emit local SQLite data immediately for instant offline UI
    final localTodos = await _localDb.getAllTodos(_userId!);
    _controller.add(localTodos);

    // 2. Fetch from Firebase in background to sync (only if online)
    try {
      final snap = await _collection.where('user_id', isEqualTo: _userId).get();
      final remoteTodos = snap.docs.map(Todo.fromDoc).toList();
      
      if (remoteTodos.isNotEmpty) {
        // Upsert into local SQLite
        await _localDb.upsertAll(remoteTodos);
        // Emit the refreshed, synced list
        final mergedTodos = await _localDb.getAllTodos(_userId!);
        _controller.add(mergedTodos);
      }
    } catch (e) {
      // Ignored: User is offline, or missing index. 
    }
  }

  // ── Mutations ──────────────────────────────────────────────────────────────

  Future<void> addTodo({
    required String title,
    String description = '',
    String priority = 'low',
    DateTime? dueDate,
    String category = 'personal',
  }) async {
    if (_userId == null) return;
    
    final todo = Todo(
      id: _uuid.v4(),
      userId: _userId!,
      title: title.trim(),
      description: description.trim(),
      isDone: false,
      createdAt: DateTime.now(),
      priority: priority,
      dueDate: dueDate,
      category: category,
      isDeleted: false,
    );

    // Save locally and emit immediately (Skip on Web)
    if (!kIsWeb) {
      await _localDb.upsertTodo(todo);
    }
    _syncAndEmit();

    // Push to cloud
    try {
      await _collection.doc(todo.id).set(todo.toMap());
    } catch (_) {}
  }

  Future<void> _updateTodoField(String todoId, Todo Function(Todo) updateFn) async {
    if (_userId == null) return;
    
    Todo? existing;
    if (kIsWeb) {
      // ON WEB: Try to fetch from Firebase instead of local DB
      try {
        final doc = await _collection.doc(todoId).get();
        if (doc.exists) existing = Todo.fromDoc(doc);
      } catch (_) {}
    } else {
      // Get existing from local DB
      final todos = await _localDb.getAllTodos(_userId!);
      existing = todos.where((t) => t.id == todoId).firstOrNull;
    }
    
    if (existing == null) return;

    final updated = updateFn(existing);
    
    // Save locally and emit immediately (Skip on Web)
    if (!kIsWeb) {
      await _localDb.upsertTodo(updated);
    }
    _syncAndEmit();

    // Push to cloud
    try {
      await _collection.doc(updated.id).set(updated.toMap());
    } catch (_) {}
  }

  Future<void> markDone(String todoId) => _updateTodoField(todoId, (t) => t.copyWith(isDone: true, isDeleted: false));
  Future<void> markUndone(String todoId) => _updateTodoField(todoId, (t) => t.copyWith(isDone: false, isDeleted: false));
  Future<void> softDelete(String todoId) => _updateTodoField(todoId, (t) => t.copyWith(isDeleted: true));
  Future<void> restore(String todoId) => _updateTodoField(todoId, (t) => t.copyWith(isDeleted: false, isDone: false));

  Future<void> updateTodo(
    String todoId, {
    required String title,
    required String description,
    required String priority,
    DateTime? dueDate,
    required String category,
  }) {
    return _updateTodoField(todoId, (t) => t.copyWith(
      title: title.trim(),
      description: description.trim(),
      priority: priority,
      dueDate: dueDate,
      category: category,
    ));
  }

  Future<void> permanentDelete(String todoId) async {
    if (_userId == null) return;
    
    // Delete locally and emit
    if (!kIsWeb) {
      await _localDb.deleteTodo(todoId);
    }
    _syncAndEmit();

    // Delete in cloud
    try {
      await _collection.doc(todoId).delete();
    } catch (_) {}
  }

  Future<void> clearTrash() async {
    if (_userId == null) return;
    
    Iterable<Todo> trashed;
    
    if (kIsWeb) {
      try {
        final snap = await _collection.where('user_id', isEqualTo: _userId).where('is_deleted', isEqualTo: true).get();
        trashed = snap.docs.map(Todo.fromDoc);
      } catch (_) {
        trashed = [];
      }
    } else {
      final todos = await _localDb.getAllTodos(_userId!);
      trashed = todos.where((t) => t.isDeleted);
      
      // Delete locally and emit
      await _localDb.clearTrash(_userId!);
    }
    
    _syncAndEmit();

    // Delete in cloud
    for (var t in trashed) {
      try {
        await _collection.doc(t.id).delete();
      } catch (_) {}
    }
  }
}
