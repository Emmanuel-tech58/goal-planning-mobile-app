import 'package:flutter_test/flutter_test.dart';
import 'package:goals_tracker/core/services/goal_notification_planner.dart';
import 'package:goals_tracker/features/goals/data/models/goal_model.dart';
import 'package:goals_tracker/features/goals/data/models/period_types.dart';
import 'package:goals_tracker/features/goals/data/models/plan_model.dart';
import 'package:goals_tracker/features/goals/data/models/task_model.dart';

void main() {
  group('GoalNotificationPlanner', () {
    test('returns null when every goal is complete', () {
      final planner = GoalNotificationPlanner();
      final plan = planner.buildDailyPlan([
        _goal(isCompleted: true),
      ], now: DateTime(2026, 5, 22, 10));

      expect(plan, isNull);
    });

    test('summarizes overdue, due today, and upcoming incomplete work', () {
      final planner = GoalNotificationPlanner();
      final plan = planner.buildDailyPlan([
        _goal(
          endDate: DateTime(2026, 5, 29),
          plans: [
            _plan(
              title: 'Write project outline',
              endDate: DateTime(2026, 5, 21),
              tasks: [
                _task('Draft intro', dueDate: DateTime(2026, 5, 22)),
                _task('Collect notes', dueDate: DateTime(2026, 5, 25)),
                _task(
                  'Already done',
                  dueDate: DateTime(2026, 5, 20),
                  isCompleted: true,
                ),
              ],
            ),
          ],
        ),
      ], now: DateTime(2026, 5, 22, 10));

      expect(plan, isNotNull);
      expect(plan!.title, 'Your focus queue needs you');
      expect(plan.incompleteGoalCount, 1);
      expect(plan.overdueItemCount, 1);
      expect(plan.dueTodayItemCount, 1);
      expect(plan.upcomingItemCount, 2);
      expect(plan.body, contains('overdue'));
      expect(plan.body, contains('due today'));
      expect(plan.body, contains('coming up'));
      expect(plan.body, isNot(contains('Already done')));
    });

    test('keeps active goals visible even without near deadlines', () {
      final planner = GoalNotificationPlanner();
      final plan = planner.buildDailyPlan([
        _goal(endDate: DateTime(2026, 7, 1)),
      ], now: DateTime(2026, 5, 22, 10));

      expect(plan, isNotNull);
      expect(plan!.title, 'Your goals are warmed up');
      expect(plan.body, '1 active goal. Pick one move and keep your rhythm.');
    });
  });
}

GoalModel _goal({
  bool isCompleted = false,
  DateTime? endDate,
  List<PlanModel> plans = const [],
}) {
  return GoalModel(
    id: 'goal-1',
    title: 'Finish portfolio',
    description: '',
    startDate: DateTime(2026, 5, 1),
    endDate: endDate ?? DateTime(2026, 5, 31),
    category: GoalCategory.career,
    targetValue: 1,
    currentValue: isCompleted ? 1 : 0,
    unit: 'project',
    plans: plans,
    isCompleted: isCompleted,
    createdAt: DateTime(2026, 5, 1),
  );
}

PlanModel _plan({
  required String title,
  required DateTime endDate,
  List<TaskModel> tasks = const [],
}) {
  return PlanModel(
    id: 'plan-1',
    goalId: 'goal-1',
    title: title,
    description: '',
    startDate: DateTime(2026, 5, 1),
    endDate: endDate,
    targetValue: 1,
    completedValue: 0,
    status: PlanStatus.active,
    tasks: tasks,
    createdAt: DateTime(2026, 5, 1),
  );
}

TaskModel _task(String title, {DateTime? dueDate, bool isCompleted = false}) {
  return TaskModel(
    id: title,
    planId: 'plan-1',
    title: title,
    dueDate: dueDate,
    isCompleted: isCompleted,
    createdAt: DateTime(2026, 5, 1),
  );
}
