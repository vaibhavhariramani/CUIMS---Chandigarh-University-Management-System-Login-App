import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import 'attendance.dart';

const portalUrl = 'https://uims.cuchd.in';
const privacyPolicyUrl =
    'https://github.com/vaibhavhariramani/CUIMS---Chandigarh-University-Management-System-Login-App/blob/master/PRIVACY.md';
const days = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];

void main() => runApp(CompanionApp(store: StudentStore()));

class CompanionApp extends StatelessWidget {
  const CompanionApp({super.key, required this.store});

  final StudentStore store;

  ThemeData _theme(Brightness brightness) => ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00796B),
          brightness: brightness,
        ),
      );

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'CUims (Unofficial)',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        home: Shell(store: store),
      );
}

class Shell extends StatefulWidget {
  const Shell({super.key, required this.store});

  final StudentStore store;

  @override
  State<Shell> createState() => _ShellState();
}

class _ShellState extends State<Shell> {
  int _tab = 0;
  StudentData _data = StudentData();

  @override
  void initState() {
    super.initState();
    widget.store.load().then((d) {
      if (mounted) setState(() => _data = d);
    });
  }

  void _change(VoidCallback edit) {
    setState(edit);
    widget.store.save(_data);
  }

  Future<void> _editSubject([int? index]) async {
    final result = await showDialog<Object>(
      context: context,
      builder: (_) =>
          SubjectDialog(subject: index == null ? null : _data.subjects[index]),
    );
    if (result is Subject) {
      _change(() => index == null
          ? _data.subjects.add(result)
          : _data.subjects[index] = result);
    } else if (result == 'delete' && index != null) {
      _change(() => _data.subjects.removeAt(index));
    }
  }

  Future<void> _addLesson() async {
    final lesson = await showDialog<Lesson>(
      context: context,
      builder: (_) =>
          LessonDialog(subjects: [for (final s in _data.subjects) s.name]),
    );
    if (lesson != null) {
      _change(() => _data.lessons
        ..add(lesson)
        ..sort((a, b) => (a.day * 1440 + a.start) - (b.day * 1440 + b.start)));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(const ['Attendance', 'Timetable', 'Portal'][_tab])),
        body: SafeArea(
          child: switch (_tab) {
            0 => AttendanceTab(
                data: _data,
                onPresent: (i) => _change(
                    () => _data.subjects[i] = _data.subjects[i].present()),
                onAbsent: (i) => _change(
                    () => _data.subjects[i] = _data.subjects[i].absent()),
                onEdit: _editSubject,
                onTarget: (t) => _change(() => _data.target = t),
              ),
            1 => TimetableTab(
                lessons: _data.lessons,
                onDelete: (l) => _change(() => _data.lessons.remove(l)),
              ),
            _ => const PortalTab(),
          },
        ),
        floatingActionButton: switch (_tab) {
          0 => FloatingActionButton.extended(
              onPressed: _editSubject,
              icon: const Icon(Icons.add),
              label: const Text('Add subject'),
            ),
          1 => FloatingActionButton.extended(
              onPressed: _addLesson,
              icon: const Icon(Icons.add),
              label: const Text('Add class'),
            ),
          _ => null,
        },
        bottomNavigationBar: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
                icon: Icon(Icons.fact_check_outlined), label: 'Attendance'),
            NavigationDestination(
                icon: Icon(Icons.calendar_view_week_outlined),
                label: 'Timetable'),
            NavigationDestination(
                icon: Icon(Icons.open_in_browser), label: 'Portal'),
          ],
        ),
      );
}

class AttendanceTab extends StatelessWidget {
  const AttendanceTab({
    super.key,
    required this.data,
    required this.onPresent,
    required this.onAbsent,
    required this.onEdit,
    required this.onTarget,
  });

  final StudentData data;
  final ValueChanged<int> onPresent;
  final ValueChanged<int> onAbsent;
  final ValueChanged<int> onEdit;
  final ValueChanged<int> onTarget;

  String _advice(Subject s) {
    if (s.held == 0) return 'No classes marked yet';
    final need = s.mustAttend(data.target);
    if (need > 0) {
      return 'Attend the next $need ${need == 1 ? 'class' : 'classes'} to reach ${data.target}%';
    }
    final miss = s.canMiss(data.target);
    return miss == 0
        ? 'On target. Do not miss the next class'
        : 'You can miss $miss ${miss == 1 ? 'class' : 'classes'}';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
      children: [
        Card(
          elevation: 0,
          color: theme.colorScheme.primaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    data.subjects.any((s) => s.held > 0)
                        ? '${data.overall.toStringAsFixed(1)}%'
                        : 'No classes yet',
                    style: theme.textTheme.displaySmall),
                const Text('Overall attendance'),
                const SizedBox(height: 12),
                Text('Target: ${data.target}%'),
                Slider(
                  value: data.target.toDouble(),
                  min: 50,
                  max: 95,
                  divisions: 9,
                  label: '${data.target}%',
                  onChanged: (v) => onTarget(v.round()),
                ),
              ],
            ),
          ),
        ),
        if (data.subjects.isEmpty)
          const Padding(
            padding: EdgeInsets.all(40),
            child: Text('Add your subjects to track attendance.',
                textAlign: TextAlign.center),
          ),
        for (final (i, s) in data.subjects.indexed)
          Card(
            margin: const EdgeInsets.only(top: 12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onEdit(i),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Expanded(
                          child: Text(s.name,
                              style: theme.textTheme.titleMedium)),
                      Text('${s.percent.toStringAsFixed(0)}%',
                          style: theme.textTheme.titleLarge?.copyWith(
                              color: s.held > 0 && s.percent < data.target
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.primary)),
                    ]),
                    Text('${s.attended} of ${s.held} classes'),
                    const SizedBox(height: 4),
                    Text(_advice(s), style: theme.textTheme.bodySmall),
                    const SizedBox(height: 8),
                    Row(children: [
                      Expanded(
                        child: FilledButton.tonal(
                            onPressed: () => onPresent(i),
                            child: const Text('Present')),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton(
                            onPressed: () => onAbsent(i),
                            child: const Text('Absent')),
                      ),
                    ]),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class SubjectDialog extends StatefulWidget {
  const SubjectDialog({super.key, this.subject});

  final Subject? subject;

  @override
  State<SubjectDialog> createState() => _SubjectDialogState();
}

class _SubjectDialogState extends State<SubjectDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.subject?.name);
  late final _attended =
      TextEditingController(text: '${widget.subject?.attended ?? 0}');
  late final _held = TextEditingController(text: '${widget.subject?.held ?? 0}');

  @override
  void dispose() {
    _name.dispose();
    _attended.dispose();
    _held.dispose();
    super.dispose();
  }

  void _save() {
    if (!_form.currentState!.validate()) return;
    Navigator.pop(
      context,
      Subject(
        name: _name.text.trim(),
        attended: int.parse(_attended.text),
        held: int.parse(_held.text),
      ),
    );
  }

  Widget _number(TextEditingController c, String label) => TextFormField(
        controller: c,
        keyboardType: TextInputType.number,
        inputFormatters: [
          FilteringTextInputFormatter.digitsOnly,
          LengthLimitingTextInputFormatter(4),
        ],
        decoration: InputDecoration(labelText: label),
        validator: (v) {
          if (v == null || v.isEmpty) return 'Enter a number';
          final attended = int.tryParse(_attended.text) ?? 0;
          final held = int.tryParse(_held.text) ?? 0;
          return attended > held ? 'Attended is more than held' : null;
        },
      );

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: Text(widget.subject == null ? 'Add subject' : 'Edit subject'),
        content: Form(
          key: _form,
          child: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Subject'),
                validator: (v) =>
                    v == null || v.trim().isEmpty ? 'Enter a name' : null,
              ),
              _number(_attended, 'Classes attended'),
              _number(_held, 'Classes held'),
            ]),
          ),
        ),
        actions: [
          if (widget.subject != null)
            TextButton(
                onPressed: () => Navigator.pop(context, 'delete'),
                child: const Text('Delete')),
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(onPressed: _save, child: const Text('Save')),
        ],
      );
}

class TimetableTab extends StatelessWidget {
  const TimetableTab({super.key, required this.lessons, required this.onDelete});

  final List<Lesson> lessons;
  final ValueChanged<Lesson> onDelete;

  @override
  Widget build(BuildContext context) {
    if (lessons.isEmpty) {
      return const Center(child: Text('Add your classes to see your week.'));
    }
    return ListView(
      padding: const EdgeInsets.only(bottom: 96),
      children: [
        for (final (i, day) in days.indexed)
          if (lessons.any((l) => l.day == i + 1)) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
              child: Text(day, style: Theme.of(context).textTheme.titleMedium),
            ),
            for (final l in lessons.where((l) => l.day == i + 1))
              ListTile(
                leading: Text(
                  TimeOfDay(hour: l.start ~/ 60, minute: l.start % 60)
                      .format(context),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                title: Text(l.subject),
                subtitle: l.room.isEmpty ? null : Text(l.room),
                trailing: IconButton(
                  tooltip: 'Delete class',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => onDelete(l),
                ),
              ),
          ],
      ],
    );
  }
}

class LessonDialog extends StatefulWidget {
  const LessonDialog({super.key, required this.subjects});

  final List<String> subjects;

  @override
  State<LessonDialog> createState() => _LessonDialogState();
}

class _LessonDialogState extends State<LessonDialog> {
  late final _subject =
      TextEditingController(text: widget.subjects.firstOrNull);
  final _room = TextEditingController();
  int _day = DateTime.now().weekday.clamp(1, 6);
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);

  @override
  void dispose() {
    _subject.dispose();
    _room.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Add class'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                controller: _subject,
                onChanged: (_) => setState(() {}),
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Subject'),
              ),
              TextField(
                controller: _room,
                decoration:
                    const InputDecoration(labelText: 'Room (optional)'),
              ),
              const SizedBox(height: 12),
              DropdownMenu<int>(
                initialSelection: _day,
                label: const Text('Day'),
                expandedInsets: EdgeInsets.zero,
                requestFocusOnTap: false,
                onSelected: (d) => _day = d ?? _day,
                dropdownMenuEntries: [
                  for (final (i, d) in days.indexed)
                    DropdownMenuEntry(value: i + 1, label: d),
                ],
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.schedule),
                label: Text(_time.format(context)),
                onPressed: () async {
                  final t = await showTimePicker(
                      context: context, initialTime: _time);
                  if (t != null) setState(() => _time = t);
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
          FilledButton(
            onPressed: _subject.text.trim().isEmpty
                ? null
                : () => Navigator.pop(
                    context,
                    Lesson(
                      day: _day,
                      start: _time.hour * 60 + _time.minute,
                      subject: _subject.text.trim(),
                      room: _room.text.trim(),
                    )),
            child: const Text('Save'),
          ),
        ],
      );
}

class PortalTab extends StatelessWidget {
  const PortalTab({super.key});

  Future<void> _open(BuildContext context, String url) async {
    final messenger = ScaffoldMessenger.of(context);
    var opened = false;
    try {
      opened = await launchUrl(Uri.parse(url),
          mode: LaunchMode.externalApplication);
    } on PlatformException {
      opened = false;
    }
    if (!opened) {
      messenger.showSnackBar(
          const SnackBar(content: Text('No browser found on this phone.')));
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('CUIMS student portal',
              style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          const Text(
              'The official university website opens in your browser. '
              'This app never sees your user ID or password.'),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () => _open(context, portalUrl),
            icon: const Icon(Icons.open_in_browser),
            label: const Text('Open uims.cuchd.in'),
          ),
          const SizedBox(height: 32),
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Unofficial app. Made by a former student, and not affiliated '
                'with, endorsed by or run by Chandigarh University. The numbers '
                'here are the ones you enter. Check your official attendance on '
                'the portal.',
              ),
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Privacy policy'),
            subtitle: const Text('Everything you enter stays on this phone.'),
            onTap: () => _open(context, privacyPolicyUrl),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Open source licences'),
            onTap: () => showLicensePage(
                context: context, applicationName: 'CUims (Unofficial)'),
          ),
        ],
      );
}
