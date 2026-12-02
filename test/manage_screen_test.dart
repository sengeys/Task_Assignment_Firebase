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
          home: ManageCategoryScreen(category: category),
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
    Finder statusOption(String status) => find.byWidgetPredicate(
          (widget) =>
              widget is CheckedPopupMenuItem<String> &&
              widget.value == '__status__:$status',
        );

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
    await tester.tap(find.byTooltip('ត្រងតាមស្ថានភាព'));
    await tester.pumpAndSettle();
    await tester.tap(statusOption('នៅវត្ត'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsOneWidget);

    await tester.tap(find.byTooltip('ត្រងតាមស្ថានភាព'));
    await tester.pumpAndSettle();
    await tester.tap(statusOption('មិននៅវត្ត'));
    await tester.pumpAndSettle();
    expect(find.byType(ListTile), findsNWidgets(2));

    final leaderState = AppState()
      ..leaders = [
        {'id': 1, 'name': 'Leader 1', 'status': 'អាចធ្វើបាន'},
        {'id': 2, 'name': 'Leader 2', 'status': 'មិនអាចធ្វើបាន'},
      ];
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
