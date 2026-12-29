import 'package:cuims_companion/attendance.dart';
import 'package:cuims_companion/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

void main() {
  setUp(() => SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.empty());

  test('advice is exact for every count and target', () {
    for (var target = 50; target <= 95; target += 5) {
      for (var held = 1; held <= 60; held++) {
        for (var attended = 0; attended <= held; attended++) {
          final s = Subject(name: 'x', attended: attended, held: held);
          bool ok(int a, int h) => a * 100 >= target * h;
          final need = s.mustAttend(target);
          expect(ok(attended + need, held + need), isTrue);
          if (need > 0) {
            expect(ok(attended + need - 1, held + need - 1), isFalse);
          } else {
            final miss = s.canMiss(target);
            expect(ok(attended, held + miss), isTrue);
            expect(ok(attended, held + miss + 1), isFalse);
          }
        }
      }
    }
  });

  testWidgets('add a subject, mark it, and it is kept', (tester) async {
    final store = StudentStore();
    await tester.pumpWidget(CompanionApp(store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add subject'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Subject'), 'Maths');
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Classes attended'), '5');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Attended is more than held'), findsWidgets);
    await tester.enterText(
        find.widgetWithText(TextFormField, 'Classes attended'), '0');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Present'));
    await tester.tap(find.text('Absent'));
    await tester.pumpAndSettle();
    expect(find.text('1 of 2 classes'), findsOneWidget);
    final kept = (await store.load()).subjects.single;
    expect((kept.attended, kept.held), (1, 2));
  });

  testWidgets('add a class to the timetable', (tester) async {
    await tester.pumpWidget(CompanionApp(store: StudentStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Timetable'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add class'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Subject'), 'Physics');
    await tester.pump();
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(find.text('Physics'), findsOneWidget);
  });
}
