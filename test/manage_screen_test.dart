import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:task_assignment/screens/manage_screen.dart';
import 'package:task_assignment/state/app_state.dart';

void main() {
  Future<void> pumpManageScreen(WidgetTester tester, AppState state,
      {ManageCategory category = ManageCategory.monks}) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: MaterialApp(
          home: ManageScreen(category: category),
        ),
      ),
    );
  }

  AppState stateWithOneMonk() => AppState()
    ..staff = [
      {
        'id': 1,
        'name': 'Test Monk',
        'role': 'ភិក្ខុ',
        'age': 1,
        'phone': '',
        'status': 'នៅវត្ត',
      },
    ];

  testWidgets('shows progress while the category data is loading',
      (tester) async {
    await pumpManageScreen(tester, AppState());

    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.text('មិនទាន់មានទិន្នន័យព្រះសង្ឃ'), findsNothing);
  });

  testWidgets('loads category rows 20 at a time when scrolled to the bottom',
      (tester) async {
    final state = AppState()
      ..staff = [
        for (var index = 1; index <= 25; index++)
          {
            'id': index,
            'name': 'Monk $index',
            'role': 'ភិក្ខុ',
            'age': 1,
            'phone': '',
            'status': 'នៅវត្ត',
          },
      ];

    await pumpManageScreen(tester, state);

    ListView listView() => tester.widget<ListView>(find.byType(ListView));
    expect(listView().childrenDelegate.estimatedChildCount, 20);

    await tester.drag(find.byType(ListView), const Offset(0, -5000));
    await tester.pump();
    expect(find.byType(LinearProgressIndicator), findsOneWidget);

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    expect(listView().childrenDelegate.estimatedChildCount, 25);
  });

  testWidgets('monk statuses use distinct semantic colors', (tester) async {
    final statuses = ['នៅវត្ត', 'មិននៅវត្ត', 'លាចាកសិក្ខាបទ'];
    final state = AppState()
      ..staff = [
        for (var index = 0; index < statuses.length; index++)
          {
            'id': index + 1,
            'name': 'Monk ${index + 1}',
            'role': 'ភិក្ខុ',
            'age': 1,
            'phone': '',
            'status': statuses[index],
          },
      ];

    await pumpManageScreen(tester, state);

    final expectedColors = [
      Colors.green.shade700,
      Colors.orange.shade800,
      Theme.of(tester.element(find.byType(ListTile).first)).colorScheme.error,
    ];
    for (var index = 0; index < statuses.length; index++) {
      final tile = tester.widget<ListTile>(find.byType(ListTile).at(index));
      final title = tile.title as Row;
      final name = (title.children.first as Expanded).child as Text;
      final statusLabel = (title.children.last as ConstrainedBox).child as Text;
      expect(title.crossAxisAlignment, CrossAxisAlignment.start);
      expect(name.data, 'Monk ${index + 1}');
      expect(statusLabel.data, statuses[index]);
      expect(statusLabel.style!.color, expectedColors[index]);
    }
  });

  testWidgets('status filter supports multiple statuses for monks and leaders',
      (tester) async {
    Finder statusOption(String status) =>
        find.byKey(ValueKey('status-filter-__status__:$status'));

    final monkState = AppState()
      ..staff = [
        {
          'id': 1,
          'name': 'Monk 1',
          'role': 'ភិក្ខុ',
          'age': 1,
          'phone': '',
          'status': 'នៅវត្ត',
        },
        {
          'id': 2,
          'name': 'Monk 2',
          'role': 'ភិក្ខុ',
          'age': 1,
          'phone': '',
          'status': 'មិននៅវត្ត',
        },
        {
          'id': 3,
          'name': 'Monk 3',
          'role': 'ភិក្ខុ',
          'age': 1,
          'phone': '',
          'status': 'លាចាកសិក្ខាបទ',
        },
      ];

    await pumpManageScreen(tester, monkState);
    expect(find.byIcon(Icons.more_vert), findsOneWidget);
    final statusFilterMenu = tester.widget<MenuAnchor>(find.byType(MenuAnchor));
    expect(statusFilterMenu.style?.alignment, AlignmentDirectional.bottomEnd);
    expect(statusFilterMenu.alignmentOffset, const Offset(-252, 0));
    await tester.tap(find.byTooltip('ត្រងតាមស្ថានភាព'));
    await tester.pumpAndSettle();
    final statusIconRect = tester.getRect(find.byIcon(Icons.more_vert));
    final statusItemRect = tester.getRect(statusOption('នៅវត្ត'));
    expect(statusItemRect.top, greaterThan(statusIconRect.bottom));
    expect(statusItemRect.right, lessThanOrEqualTo(statusIconRect.right + 1));
    expect(
      find.descendant(
        of: statusOption('នៅវត្ត'),
        matching: find.byIcon(Icons.circle_outlined),
      ),
      findsOneWidget,
    );
    await tester.tap(statusOption('នៅវត្ត'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(
      find.descendant(
        of: statusOption('នៅវត្ត'),
        matching: find.byIcon(Icons.check_circle),
      ),
      findsOneWidget,
    );
    expect(statusOption('មិននៅវត្ត'), findsOneWidget);

    await tester.tap(statusOption('មិននៅវត្ត'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));

    await tester.tap(find.text('Monk 1'));
    await tester.pumpAndSettle();
    expect(statusOption('មិននៅវត្ត'), findsNothing);
    expect(find.text('កែប្រែព្រះសង្ឃ'), findsNothing);

    final leaderState = AppState()
      ..leaders = [
        {'id': 1, 'name': 'Leader 1', 'status': 'អាចធ្វើបាន'},
        {'id': 2, 'name': 'Leader 2', 'status': 'មិនអាចធ្វើបាន'},
      ];
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await pumpManageScreen(
      tester,
      leaderState,
      category: ManageCategory.leaders,
    );
    await tester.tap(find.byTooltip('ត្រងតាមស្ថានភាព'));
    await tester.pumpAndSettle();
    await tester.tap(statusOption('មិនអាចធ្វើបាន'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);
    expect(find.text('Leader 2'), findsOneWidget);
  });

  testWidgets('role filter aligns labels and hides unselected check icons',
      (tester) async {
    final state = stateWithOneMonk();

    await pumpManageScreen(tester, state);
    final roleFilterButtonFinder = find.byWidgetPredicate(
      (widget) =>
          widget is PopupMenuButton<String> &&
          widget.tooltip == 'ត្រងតាមគណៈសង្ឃ តួនាទី ឬវស្សា',
    );
    final roleFilterButton = tester.widget<PopupMenuButton<String>>(
      roleFilterButtonFinder,
    );
    expect(roleFilterButton.position, PopupMenuPosition.under);
    expect(roleFilterButton.offset, const Offset(-12, 0));
    await tester.tap(find.byTooltip('ត្រងតាមគណៈសង្ឃ តួនាទី ឬវស្សា'));
    await tester.pumpAndSettle();

    Finder roleOption(String value) => find.byWidgetPredicate(
          (widget) => widget is PopupMenuItem<String> && widget.value == value,
        );
    expect(
      find.descendant(
        of: roleOption(''),
        matching: find.byIcon(Icons.check_circle_outline),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: roleOption('ភិក្ខុ'),
        matching: find.byIcon(Icons.check_circle_outline),
      ),
      findsNothing,
    );
    final selectedRow = tester.widget<Row>(
      find.descendant(of: roleOption(''), matching: find.byType(Row)).first,
    );
    final unselectedRow = tester.widget<Row>(
      find
          .descendant(
            of: roleOption('ភិក្ខុ'),
            matching: find.byType(Row),
          )
          .first,
    );
    expect(selectedRow.children.first, isA<Icon>());
    expect(unselectedRow.children.first, isA<SizedBox>());
    expect((unselectedRow.children.first as SizedBox).width, 20);
    expect((selectedRow.children[1] as SizedBox).width, 12);
    expect((unselectedRow.children[1] as SizedBox).width, 12);
  });

  testWidgets('tapping a name opens the full-screen editor', (tester) async {
    await pumpManageScreen(tester, stateWithOneMonk());

    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    expect(find.text('កែប្រែព្រះសង្ឃ'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('ស្ថានភាព'), findsOneWidget);
    expect(
        tester.widget<TextFormField>(find.byType(TextFormField).first).enabled,
        isFalse);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });

  testWidgets('edit icon enables fields and cancel restores saved values',
      (tester) async {
    await pumpManageScreen(tester, stateWithOneMonk());
    await tester.tap(find.byType(ListTile).first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('កែប្រែព័ត៌មាន'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextFormField>(find.byType(TextFormField).first).enabled,
        isTrue);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);

    await tester.enterText(find.byType(TextFormField).first, 'Changed Monk');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
    await tester.tap(find.byTooltip('បោះបង់ការកែប្រែ'));
    await tester.pumpAndSettle();

    expect(find.text('Test Monk'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(find.byType(TextFormField).first).enabled,
      isFalse,
    );
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
  });

  testWidgets('Vassa arrows adjust the count without allowing negative values',
      (tester) async {
    await pumpManageScreen(tester, stateWithOneMonk());
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final vassaField = find.byType(TextFormField).at(1);

    await tester.tap(find.byTooltip('បន្ថែមវស្សា'));
    await tester.pump();
    expect(tester.widget<TextFormField>(vassaField).controller!.text, '1');

    await tester.tap(find.byTooltip('បន្ថយវស្សា'));
    await tester.pump();
    expect(tester.widget<TextFormField>(vassaField).controller!.text, '0');

    await tester.tap(find.byTooltip('បន្ថយវស្សា'));
    await tester.pump();
    expect(tester.widget<TextFormField>(vassaField).controller!.text, '0');
  });

  testWidgets('long-press edit action opens the full-screen editor',
      (tester) async {
    await pumpManageScreen(tester, stateWithOneMonk());

    await tester.longPress(find.byType(ListTile).first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('កែប្រែ'));
    await tester.pumpAndSettle();

    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('កែប្រែព្រះសង្ឃ'), findsOneWidget);
  });

  testWidgets('add action opens a full-screen editor', (tester) async {
    await pumpManageScreen(tester, stateWithOneMonk());

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    expect(find.text('បន្ថែមព្រះសង្ឃ'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byType(FilledButton), findsOneWidget);
    expect(find.text('រក្សាទុក'), findsOneWidget);
    expect(find.byTooltip('រក្សាទុក'), findsNothing);
    expect(tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
        isNull);
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'ចំនួនវស្សា'),
          )
          .value,
      isTrue,
    );
    expect(
      tester
          .widget<CheckboxListTile>(
            find.widgetWithText(CheckboxListTile, 'ថ្ងៃខែឆ្នាំបួស'),
          )
          .value,
      isFalse,
    );

    await tester.tap(
      find.widgetWithText(CheckboxListTile, 'ថ្ងៃខែឆ្នាំបួស'),
    );
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.byIcon(Icons.calendar_today_outlined), findsOneWidget);
    expect(
      tester.getSize(find.byType(TextFormField).at(1)).height,
      lessThan(tester.getSize(find.byType(TextFormField).first).height),
    );

    await tester.enterText(find.byType(TextFormField).first, 'New Monk');
    await tester.pump();
    expect(
      tester.widget<FilledButton>(find.byType(FilledButton)).onPressed,
      isNotNull,
    );
  });
}
