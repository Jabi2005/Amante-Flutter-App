import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../widgets/widgets.dart';
import '../app_theme.dart';

class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});
  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> {
  final _todoService = TodoService();
  String _filter = 'Active';

  void _showTodoDialog([Todo? existingTodo]) {
    final titleCtrl = TextEditingController(text: existingTodo?.title);
    final descCtrl = TextEditingController(text: existingTodo?.description);
    String priority = existingTodo?.priority ?? 'low';
    String category = existingTodo?.category ?? 'personal';
    DateTime? dueDate = existingTodo?.dueDate;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          return Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom, left: 24, right: 24, top: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(existingTodo == null ? 'New Task' : 'Edit Task', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                const SizedBox(height: 16),
                TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Title', border: OutlineInputBorder())),
                const SizedBox(height: 12),
                TextField(controller: descCtrl, decoration: const InputDecoration(labelText: 'Description', border: OutlineInputBorder()), maxLines: 2),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: const InputDecoration(labelText: 'Priority', border: OutlineInputBorder()),
                      items: ['low', 'medium', 'high'].map((e) => DropdownMenuItem(value: e, child: Text(e.toUpperCase()))).toList(),
                      onChanged: (v) => setModalState(() => priority = v!),
                    )),
                    const SizedBox(width: 12),
                    Expanded(child: DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: const InputDecoration(labelText: 'Category', border: OutlineInputBorder()),
                      items: ['personal', 'school', 'work', 'project'].map((e) => DropdownMenuItem(value: e, child: Text(e.toUpperCase()))).toList(),
                      onChanged: (v) => setModalState(() => category = v!),
                    )),
                  ],
                ),
                const SizedBox(height: 12),
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.grey)),
                  title: Text(dueDate == null ? 'Set Due Date' : DateFormat('MMM dd, yyyy').format(dueDate!)),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final d = await showDatePicker(context: ctx, initialDate: dueDate ?? DateTime.now(), firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 1000)));
                    if (d != null) setModalState(() => dueDate = d);
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: AppTheme.accent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
                    onPressed: () {
                      if (titleCtrl.text.isEmpty) return;
                      if (existingTodo == null) {
                        _todoService.addTodo(title: titleCtrl.text, description: descCtrl.text, priority: priority, category: category, dueDate: dueDate);
                      } else {
                        _todoService.updateTodo(existingTodo.id, title: titleCtrl.text, description: descCtrl.text, priority: priority, category: category, dueDate: dueDate);
                      }
                      Navigator.pop(ctx);
                    },
                    child: const Text('Save Task', style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: StreamBuilder<List<Todo>>(
        stream: _todoService.getAllTodos(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator(color: AppTheme.accent));
          final allTodos = snapshot.data ?? [];
          
          final todos = allTodos.where((t) {
            if (_filter == 'Active') return !t.isDone && !t.isDeleted;
            if (_filter == 'Completed') return t.isDone && !t.isDeleted;
            return t.isDeleted;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: Row(
                  children: ['Active', 'Completed', 'Deleted'].map((f) {
                    final isSel = _filter == f;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(f),
                        selected: isSel,
                        onSelected: (v) { if (v) setState(() => _filter = f); },
                        selectedColor: AppTheme.accent.withValues(alpha: 0.2),
                        labelStyle: TextStyle(color: isSel ? AppTheme.accent : Colors.grey, fontWeight: isSel ? FontWeight.bold : FontWeight.normal),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (_filter == 'Deleted' && todos.isNotEmpty)
                TextButton.icon(
                  onPressed: () => _todoService.clearTrash(),
                  icon: const Icon(Icons.delete_sweep, color: Colors.redAccent),
                  label: const Text('Empty Trash', style: TextStyle(color: Colors.redAccent)),
                ),
              Expanded(
                child: todos.isEmpty 
                  ? const Center(child: Text('No tasks found.', style: TextStyle(color: Colors.grey)))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: todos.length,
                      itemBuilder: (ctx, i) {
                        final t = todos[i];
                        return Dismissible(
                          key: Key(t.id),
                          background: Container(
                            alignment: Alignment.centerLeft,
                            padding: const EdgeInsets.only(left: 20),
                            color: _filter == 'Deleted' ? AppTheme.accent : Colors.greenAccent,
                            child: Icon(_filter == 'Deleted' ? Icons.restore : Icons.check, color: Colors.white),
                          ),
                          secondaryBackground: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            color: Colors.redAccent,
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (dir) {
                            if (dir == DismissDirection.endToStart) {
                              _filter == 'Deleted' ? _todoService.permanentDelete(t.id) : _todoService.softDelete(t.id);
                            } else {
                              if (_filter == 'Active') {
                                _todoService.markDone(t.id);
                              } else if (_filter == 'Completed') {
                                _todoService.markUndone(t.id);
                              } else {
                                _todoService.restore(t.id);
                              }
                            }
                          },
                          child: TodoTile(todo: t, onEdit: _filter == 'Deleted' ? null : () => _showTodoDialog(t)),
                        );
                      },
                    ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: _filter == 'Deleted' ? null : FloatingActionButton(
        onPressed: () => _showTodoDialog(),
        backgroundColor: AppTheme.accent,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}
