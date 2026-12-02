import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:task_assignment/screens/notification_inbox_screen.dart';
import 'package:task_assignment/services/notification_service.dart';

void main() {
  setUpAll(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  setUp(() async {
    final preferences = SharedPreferencesAsync();
    await preferences.clear();
    await preferences.setStringList('notificationInbox', [
      jsonEncode({
        'id': 'test-1',
        'title': 'ការជូនដំណឹងសាកល្បង',
        'body': 'ព័ត៌មានសាកល្បង',
        'receivedAt': DateTime.now().toIso8601String(),
        'isRead': false,
      }),
    ]);
  });

  testWidgets('marks all inbox notifications as read from the app bar',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: NotificationInboxScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('សម្គាល់ Notification ទាំងអស់ថាបានអាន'));
    await tester.pumpAndSettle();

    expect(
      (await NotificationService.instance.loadInbox()).single['isRead'],
      isTrue,
    );
    expect(
        find.byTooltip('សម្គាល់ Notification ទាំងអស់ថាបានអាន'), findsNothing);
  });

  testWidgets('asks before clearing notifications', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: NotificationInboxScreen()),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('លុប Notification ទាំងអស់'));
    await tester.pumpAndSettle();
    expect(find.text('លុប Notification ទាំងអស់?'), findsOneWidget);

    await tester.tap(find.text('បោះបង់'));
    await tester.pumpAndSettle();
    expect(find.text('ការជូនដំណឹងសាកល្បង'), findsOneWidget);

    await tester.tap(find.byTooltip('លុប Notification ទាំងអស់'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'លុប'));
    await tester.pumpAndSettle();

    expect(find.text('មិនទាន់មាន Notification ទេ'), findsOneWidget);
  });

  testWidgets('long press selects a notification for individual deletion',
      (tester) async {
    final preferences = SharedPreferencesAsync();
    await preferences.setStringList('notificationInbox', [
      for (final (id, title) in [
        ('test-1', 'Notification មួយ'),
        ('test-2', 'Notification ពីរ'),
      ])
        jsonEncode({
          'id': id,
          'title': title,
          'body': '',
          'receivedAt': DateTime.now().toIso8601String(),
          'isRead': false,
        }),
    ]);

    await tester.pumpWidget(
      const MaterialApp(home: NotificationInboxScreen()),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Notification មួយ'));
    await tester.pumpAndSettle();
    expect(find.byTooltip('លុប Notification ដែលបានជ្រើសរើស'), findsOneWidget);

    await tester.tap(find.byTooltip('លុប Notification ដែលបានជ្រើសរើស'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'លុប'));
    await tester.pumpAndSettle();

    expect(find.text('Notification មួយ'), findsNothing);
    expect(find.text('Notification ពីរ'), findsOneWidget);
  });

  testWidgets('select all and deselect all update selected notifications',
      (tester) async {
    final preferences = SharedPreferencesAsync();
    await preferences.setStringList('notificationInbox', [
      for (final (id, title) in [
        ('test-1', 'Notification មួយ'),
        ('test-2', 'Notification ពីរ'),
      ])
        jsonEncode({
          'id': id,
          'title': title,
          'body': '',
          'receivedAt': DateTime.now().toIso8601String(),
          'isRead': false,
        }),
    ]);

    await tester.pumpWidget(
      const MaterialApp(home: NotificationInboxScreen()),
    );
    await tester.pumpAndSettle();

    await tester.longPress(find.text('Notification មួយ'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('ជ្រើសរើសទាំងអស់'));
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<Checkbox>(find.byType(Checkbox)).where(
            (checkbox) => checkbox.value == true,
          ),
      hasLength(2),
    );

    await tester.tap(find.byTooltip('ដកជម្រើសទាំងអស់'));
    await tester.pumpAndSettle();
    expect(
      tester.widgetList<Checkbox>(find.byType(Checkbox)).where(
            (checkbox) => checkbox.value == true,
          ),
      isEmpty,
    );
    expect(find.byTooltip('លុប Notification ដែលបានជ្រើសរើស'), findsNothing);
  });
}
