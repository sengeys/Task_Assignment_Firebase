// អេក្រង់គ្រប់គ្រងទិន្នន័យ: បុគ្គលិក អ្នកដឹកនាំ ទីតាំង
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/khmer.dart';
import '../state/app_state.dart';
import 'manage_category_screen.dart';

export 'manage_category_screen.dart' show ManageCategory, ManageCategoryScreen;

class ManageScreen extends StatelessWidget {
  const ManageScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final theme = Theme.of(context);

    Widget categoryTile(ManageCategory category) {
      final borderRadius = BorderRadius.circular(12);
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F6F9),
          borderRadius: borderRadius,
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: borderRadius,
          child: InkWell(
            borderRadius: borderRadius,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ManageCategoryScreen(category: category),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
              child: Row(
                children: [
                  Icon(category.icon, color: theme.colorScheme.primary),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      '${category.title} (${kh(category.rows(state).length)})',
                      style: const TextStyle(color: Color(0xFF757575)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Icon(
                    Icons.arrow_forward_ios,
                    size: 16,
                    color: Color(0xFF757575),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('គ្រប់គ្រងទិន្នន័យ')),
      body: ListView(
        children: [
          for (final category in ManageCategory.values) categoryTile(category),
        ],
      ),
    );
  }
}


