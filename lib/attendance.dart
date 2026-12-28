import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Attendance for one subject.
class Subject {
  const Subject({required this.name, this.attended = 0, this.held = 0});

  final String name;
  final int attended;
  final int held;

  double get percent => held == 0 ? 0 : attended * 100 / held;

  Subject copyWith({String? name, int? attended, int? held}) => Subject(
        name: name ?? this.name,
        attended: attended ?? this.attended,
        held: held ?? this.held,
      );

  Subject present() => copyWith(attended: attended + 1, held: held + 1);
  Subject absent() => copyWith(held: held + 1);

  /// Classes that can be missed in a row while staying at [target] percent.
  int canMiss(int target) =>
      held == 0 ? 0 : ((attended * 100 / target).floor() - held).clamp(0, 9999);

  /// Classes to attend in a row to reach [target] percent (below 100).
  int mustAttend(int target) {
    final gap = target * held - 100 * attended;
    return gap <= 0 ? 0 : (gap / (100 - target)).ceil();
  }

  Map<String, dynamic> toJson() =>
      {'name': name, 'attended': attended, 'held': held};

  factory Subject.fromJson(Map<String, dynamic> json) => Subject(
        name: json['name'] as String,
        attended: json['attended'] as int,
        held: json['held'] as int,
      );
}

/// One weekly class. [day] is 1 for Monday to 6 for Saturday.
class Lesson {
  const Lesson({
    required this.day,
    required this.start,
    required this.subject,
    this.room = '',
  });

  final int day;

  /// Minutes after midnight.
  final int start;
  final String subject;
  final String room;

  Map<String, dynamic> toJson() =>
      {'day': day, 'start': start, 'subject': subject, 'room': room};

  factory Lesson.fromJson(Map<String, dynamic> json) => Lesson(
        day: json['day'] as int,
        start: json['start'] as int,
        subject: json['subject'] as String,
        room: json['room'] as String,
      );
}

class StudentData {
  StudentData({List<Subject>? subjects, List<Lesson>? lessons, this.target = 75})
      : subjects = subjects ?? [],
        lessons = lessons ?? [];

  final List<Subject> subjects;
  final List<Lesson> lessons;
  int target;

  double get overall {
    final held = subjects.fold(0, (sum, s) => sum + s.held);
    final attended = subjects.fold(0, (sum, s) => sum + s.attended);
    return held == 0 ? 0 : attended * 100 / held;
  }
}

/// Keeps everything on this device.
class StudentStore {
  static const _key = 'student';
  final _prefs = SharedPreferencesAsync();

  Future<StudentData> load() async {
    final raw = await _prefs.getString(_key);
    if (raw == null) return StudentData();
    final json = jsonDecode(raw) as Map<String, dynamic>;
    return StudentData(
      subjects: [
        for (final s in json['subjects'] as List)
          Subject.fromJson(s as Map<String, dynamic>),
      ],
      lessons: [
        for (final l in json['lessons'] as List)
          Lesson.fromJson(l as Map<String, dynamic>),
      ],
      target: json['target'] as int,
    );
  }

  Future<void> save(StudentData data) => _prefs.setString(
      _key,
      jsonEncode({
        'subjects': data.subjects,
        'lessons': data.lessons,
        'target': data.target,
      }));
}
