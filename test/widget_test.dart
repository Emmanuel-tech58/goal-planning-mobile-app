import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:goals_tracker/main.dart';
import 'package:goals_tracker/features/goals/data/models/goal_model.dart';
import 'package:goals_tracker/features/goals/data/repositories/goal_repository.dart';
import 'package:goals_tracker/features/goals/presentation/providers/goals_provider.dart';

void main() {
  testWidgets('Goals Tracker Dashboard rendering smoke test', (
    WidgetTester tester,
  ) async {
    // Setup mock values for SharedPreferences
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          goalRepositoryProvider.overrideWithValue(_FakeGoalRepository()),
        ],
        child: const MyApp(),
      ),
    );

    // Let any async loading finish
    await tester.pumpAndSettle();

    // Verify dashboard renders parts of the custom title layout
    expect(find.textContaining('Goals'), findsWidgets);
  });
}

class _FakeGoalRepository implements GoalRepository {
  @override
  Future<List<GoalModel>> getGoals() async => const [];

  @override
  List<GoalModel> getGoalsSync() => const [];

  @override
  Future<void> saveGoals(List<GoalModel> goals) async {}
}
