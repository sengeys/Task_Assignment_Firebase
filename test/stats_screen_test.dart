import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:task_assignment/screens/stats_screen.dart';
import 'package:task_assignment/state/app_state.dart';

void main() {
  setUp(() {
    SharedPreferencesAsyncPlatform.instance =
        InMemorySharedPreferencesAsync.empty();
  });

  testWidgets('filters non-direct attendance as indirect', (tester) async {
    final state = AppState()
      ..staff = [
        {
          'id': 1,
          'name': 'សង្ឃមិនផ្ទាល់',
          'role': 'ភិក្ខុ',
          'status': 'នៅវត្ត',
        },
      ]
      ..history = [
        {
          'id': 1,
          'title': 'បុណ្យសាកល្បង',
          'task_date': DateTime.now().toIso8601String().substring(0, 10),
        },
      ]
      ..taskStaff = [
        {
          'history_id': 1,
          'staff_id': 1,
          'staff_name': 'សង្ឃមិនផ្ទាល់',
          'direct': 0,
        },
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: StatsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'ផ្ទាល់'));
    await tester.pumpAndSettle();
    expect(find.text('ភិ. សង្ឃមិនផ្ទាល់'), findsNothing);

    await tester.tap(find.widgetWithText(ChoiceChip, 'មិនផ្ទាល់'));
    await tester.pumpAndSettle();
    expect(find.text('ភិ. សង្ឃមិនផ្ទាល់'), findsOneWidget);
  });

  testWidgets('role filter divider is inset to align with menu icons',
      (tester) async {
    final state = AppState()
      ..staff = [
        {
          'id': 1,
          'name': 'សង្ឃសាកល្បង',
          'role': 'ភិក្ខុ',
          'status': 'នៅវត្ត',
        },
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: StatsScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('ត្រងតាមតួនាទី'));
    await tester.pumpAndSettle();

    final divider = tester.widget<PopupMenuDivider>(
      find.byType(PopupMenuDivider),
    );
    expect(divider.height, 8);
    expect(divider.indent, 12);
    expect(divider.endIndent, 12);
  });

  testWidgets('festival filter menu uses a smaller checkmark icon',
      (tester) async {
    final state = AppState()
      ..history = [
        {
          'id': 1,
          'title': 'បុណ្យសាកល្បង',
          'task_date': DateTime.now().toIso8601String().substring(0, 10),
        },
      ];

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: StatsScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('បង្ហាញ/លាក់តាមឈ្មោះបុណ្យ'));
    await tester.pumpAndSettle();

    final checkmark =
        tester.widget<Icon>(find.byIcon(Icons.check_circle_outline));
    final moreButton = tester.element(find.byIcon(Icons.more_vert));
    expect(checkmark.size, 20);
    expect(IconTheme.of(moreButton).size, 24);
    final festivalMenu = tester
        .widgetList<PopupMenuButton<String>>(
          find.byType(PopupMenuButton<String>),
        )
        .singleWhere(
          (menu) => menu.tooltip == 'បង្ហាញ/លាក់តាមឈ្មោះបុណ្យ',
        );
    expect(
      festivalMenu.menuPadding,
      const EdgeInsets.symmetric(vertical: 2),
    );

    final menuItems = tester
        .widgetList<PopupMenuItem<String>>(find.byType(PopupMenuItem<String>))
        .toList();
    final titleItem = menuItems.firstWhere((item) => item.value == null);
    final festivalItem =
        menuItems.singleWhere((item) => item.value == 'បុណ្យសាកល្បង');
    const headerPadding = EdgeInsets.only(left: 12);
    const itemPadding = EdgeInsets.symmetric(horizontal: 12, vertical: 4);
    expect(titleItem.padding, headerPadding);
    expect(titleItem.height, 40);
    expect(
      tester.getSize(find.byWidget(festivalItem)).height,
      44,
    );
    expect(festivalItem.padding, itemPadding);
    expect(festivalItem.height, 44);
    expect(
      tester.widget<PopupMenuDivider>(find.byType(PopupMenuDivider)).height,
      12,
    );
  });
}
