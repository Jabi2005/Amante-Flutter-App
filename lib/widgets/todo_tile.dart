import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/models.dart';
import '../app_theme.dart';

class TodoTile extends StatelessWidget {
  const TodoTile({super.key, required this.todo, this.onEdit});
  final Todo todo;
  final VoidCallback? onEdit;

  Color get _priorityColor {
    switch (todo.priority) {
      case 'high': return Colors.redAccent;
      case 'medium': return Colors.orangeAccent;
      case 'low': default: return Colors.greenAccent;
    }
  }

  bool get _isOverdue {
    if (todo.dueDate == null || todo.isDone) return false;
    final now = DateTime.now();
    return todo.dueDate!.isBefore(DateTime(now.year, now.month, now.day));
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: todo.isDone ? Theme.of(context).cardColor.withValues(alpha: 0.5) : Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: todo.isDone ? [] : [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 8, offset: const Offset(0, 4))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onEdit,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: todo.isDone ? Colors.grey : _priorityColor,
                    borderRadius: const BorderRadius.only(topLeft: Radius.circular(16), bottomLeft: Radius.circular(16)),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          todo.title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: todo.isDone ? Colors.grey : Theme.of(context).textTheme.bodyLarge?.color,
                            decoration: todo.isDone ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        if (todo.description.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(todo.description, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                        ],
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(color: AppTheme.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(20)),
                              child: Text(todo.category.toUpperCase(), style: const TextStyle(color: AppTheme.accent, fontSize: 10, fontWeight: FontWeight.bold)),
                            ),
                            const Spacer(),
                            if (todo.dueDate != null)
                              Row(
                                children: [
                                  Icon(Icons.calendar_today, size: 14, color: _isOverdue ? Colors.redAccent : Colors.grey),
                                  const SizedBox(width: 4),
                                  Text(DateFormat('MMM dd').format(todo.dueDate!), style: TextStyle(color: _isOverdue ? Colors.redAccent : Colors.grey, fontSize: 12, fontWeight: _isOverdue ? FontWeight.bold : FontWeight.normal)),
                                ],
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
