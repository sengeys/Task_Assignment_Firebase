import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:task_assignment/screens/details_screen.dart';
import 'package:task_assignment/state/app_state.dart';

void main() {
  testWidgets('temporary template locks festival title in assignment details',
      (tester) async {
    final state = AppState()
      ..title = 'បុណ្យបណ្ដោះអាសន្ន'
      ..template = {
        'id': 1,
        'title': 'បុណ្យបណ្ដោះអាសន្ន',
        'is_temporary': 1,
      };

    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const MaterialApp(home: DetailsScreen()),
      ),
    );

    final titleDropdown = find.byWidgetPredicate(
      (widget) => widget is DropdownButton<String> && widget.onChanged == null,
    );
    expect(titleDropdown, findsOneWidget);
    expect(find.byTooltip('បន្ថែមឈ្មោះបុណ្យថ្មី'), findsNothing);
  });
}
