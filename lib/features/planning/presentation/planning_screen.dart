import 'package:material_ui/material_ui.dart';

import '../../budgets/presentation/budgets_tab.dart';
import '../../gamification/presentation/progress_tab.dart';
import '../../goals/presentation/goals_tab.dart';

/// Milestone 3: budgets, savings goals and progress in one place.
class PlanningScreen extends StatelessWidget {
  const PlanningScreen({super.key});

  @override
  Widget build(BuildContext context) => const DefaultTabController(
        length: 3,
        child: Column(children: [
          TabBar(tabs: [
            Tab(icon: Icon(Icons.pie_chart_outline), text: 'Anggaran'),
            Tab(icon: Icon(Icons.savings_outlined), text: 'Target'),
            Tab(icon: Icon(Icons.emoji_events_outlined), text: 'Progres'),
          ]),
          Expanded(child: TabBarView(children: [BudgetsTab(), GoalsTab(), ProgressTab()])),
        ]),
      );
}
