import 'package:flutter/material.dart';
import '../models/models.dart';
import '../services/services.dart';
import '../widgets/widgets.dart';
import '../app_theme.dart';

class GradesScreen extends StatefulWidget {
  const GradesScreen({super.key});
  @override
  State<GradesScreen> createState() => _GradesScreenState();
}

class _GradesScreenState extends State<GradesScreen> {
  final _firestoreService = FirestoreService();
  Student? _student;
  List<Attendance> _attendance = [];
  List<Quiz> _quizzes = [];
  List<Exam> _exams = [];
  bool _isLoading = true;
  String? _error;

  double get _computedPrelim {
    final prelimExams = _exams.where((e) => e.type == 'prelim');
    if (prelimExams.isEmpty) return 0;
    return prelimExams.first.percentage;
  }

  double get _computedMidterm {
    final midtermExams = _exams.where((e) => e.type == 'midterm');
    if (midtermExams.isEmpty) return 0;
    return midtermExams.first.percentage;
  }

  double get _computedFinal {
    final finalsExams = _exams.where((e) => e.type == 'finals');
    if (finalsExams.isEmpty) return 0;
    return finalsExams.first.percentage;
  }

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final email = AuthService().currentUserEmail;
    if (email == null) {
      setState(() { _error = 'Not logged in'; _isLoading = false; });
      return;
    }
    try {
      final student = await _firestoreService.getStudentByEmail(email);
      if (student != null) {
        // Fetch streams once for simplicity in this view
        final attendance = await _firestoreService.getAttendance(student.id).first;
        final quizzes = await _firestoreService.getQuizzes(student.id).first;
        final exams = await _firestoreService.getExams(student.id).first;
        
        setState(() {
          _student = student;
          _attendance = attendance;
          _quizzes = quizzes;
          _exams = exams;
          _isLoading = false;
        });
      } else {
        setState(() {
          _error = 'No student record found for $email.';
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() { _error = 'Failed to load: $e'; _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator(color: AppTheme.accent));
    if (_error != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(_error!, style: const TextStyle(fontSize: 16)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () { setState(() { _isLoading = true; _error = null; }); _loadData(); },
              child: const Text('Retry'),
            )
          ],
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academics Overview', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _buildHeaderCard(),
          const SizedBox(height: 24),
          _buildSection('Attendance', Icons.check_circle_outline, _attendance, (r) {
            return GradeCard(
              title: r.status.toUpperCase(),
              subtitle: 'Attendance',
              date: r.date,
              statusText: r.status.toUpperCase(),
              statusColor: r.status.toLowerCase() == 'present' ? Colors.greenAccent : Colors.redAccent,
            );
          }),
          _buildSection('Quizzes', Icons.quiz_outlined, _quizzes, (r) {
            return GradeCard(title: r.type.toUpperCase(), subtitle: 'Quiz', date: r.date, score: r.score, total: r.totalItems);
          }),
          _buildSection('Exams', Icons.assignment_outlined, _exams, (r) {
            return GradeCard(
              title: r.type.toUpperCase(),
              subtitle: 'Exam',
              date: r.date,
              score: r.score,
              total: r.totalItems,
              badgeText: r.type,
              badgeColor: AppTheme.accentDark,
            );
          }),
        ],
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [AppTheme.accentDark, AppTheme.accent]),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const CircleAvatar(backgroundColor: Colors.white24, radius: 28, child: Icon(Icons.school, color: Colors.white, size: 30)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(_student!.name, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text('Section ${_student!.section}', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                  ],
                ),
              )
            ],
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildStat('Prelim', _computedPrelim),
              _buildStat('Midterm', _computedMidterm),
              _buildStat('Final', _computedFinal),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildStat(String label, double val) {
    return Column(
      children: [
        Text(val.toStringAsFixed(1), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  Widget _buildSection<T>(String title, IconData icon, List<T> items, Widget Function(T) builder) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 12, left: 8),
          child: Row(
            children: [
              Icon(icon, color: AppTheme.accent),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        ...items.map(builder),
        const SizedBox(height: 16),
      ],
    );
  }
}
