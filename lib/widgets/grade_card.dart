import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_theme.dart';

class GradeCard extends StatelessWidget {
  const GradeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.date,
    this.score,
    this.total,
    this.points,
    this.badgeText,
    this.badgeColor,
    this.statusText,
    this.statusColor,
  });

  final String title;
  final String subtitle;
  final DateTime date;
  final int? score;
  final int? total;
  final int? points;
  final String? badgeText;
  final Color? badgeColor;
  final String? statusText;
  final Color? statusColor;

  double? get _percentage => (score != null && total != null && total! > 0) ? score! / total! : null;

  Color get _scoreColor {
    if (_percentage == null) return AppTheme.accent;
    if (_percentage! >= 0.75) return Colors.greenAccent;
    if (_percentage! >= 0.50) return Colors.orangeAccent;
    return Colors.redAccent;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 4))
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(DateFormat('MMM').format(date).toUpperCase(), style: const TextStyle(color: AppTheme.accent, fontSize: 11, fontWeight: FontWeight.bold)),
                  Text(DateFormat('dd').format(date), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16), overflow: TextOverflow.ellipsis)),
                      if (badgeText != null) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: (badgeColor ?? AppTheme.accent).withValues(alpha: 0.2), borderRadius: BorderRadius.circular(6)),
                          child: Text(badgeText!.toUpperCase(), style: TextStyle(color: badgeColor ?? AppTheme.accent, fontSize: 10, fontWeight: FontWeight.bold)),
                        )
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 13)),
                ],
              ),
            ),
            if (statusText != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(color: (statusColor ?? AppTheme.accent).withValues(alpha: 0.15), borderRadius: BorderRadius.circular(20)),
                child: Text(statusText!, style: TextStyle(color: statusColor ?? AppTheme.accent, fontSize: 12, fontWeight: FontWeight.bold)),
              )
            else if (_percentage != null)
              SizedBox(
                width: 50,
                height: 50,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(value: _percentage, backgroundColor: _scoreColor.withValues(alpha: 0.2), color: _scoreColor, strokeWidth: 4, strokeCap: StrokeCap.round),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('$score', style: TextStyle(color: _scoreColor, fontWeight: FontWeight.bold, fontSize: 13, height: 1.0)),
                          Text('/$total', style: TextStyle(color: Colors.grey, fontSize: 10, height: 1.0)),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else if (points != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(color: AppTheme.accent.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(12)),
                child: Text('+$points', style: const TextStyle(color: AppTheme.accent, fontWeight: FontWeight.bold, fontSize: 16)),
              ),
          ],
        ),
      ),
    );
  }
}
