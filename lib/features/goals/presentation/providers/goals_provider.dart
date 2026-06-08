import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive/hive.dart';
import '../../../../core/database/database_helper.dart';
import '../../data/models/goal_model.dart';
import '../../data/models/plan_model.dart';
import '../../data/models/task_model.dart';
import '../../data/models/adjustment_model.dart';
import '../../data/models/period_types.dart';
import '../../data/repositories/goal_repository.dart';
import '../../../../core/services/notification_service.dart';

// SharedPreferences Provider (overridden in main.dart)
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences not initialized');
});

// Database Helper Provider
final databaseHelperProvider = Provider<DatabaseHelper>((ref) {
  return DatabaseHelper();
});

// Hive Box Provider
final goalsBoxProvider = Provider<Box>((ref) {
  return Hive.box('goals_box');
});

// Repository Provider
final goalRepositoryProvider = Provider<GoalRepository>((ref) {
  final dbHelper = ref.watch(databaseHelperProvider);
  final box = ref.watch(goalsBoxProvider);
  final prefs = ref.watch(sharedPreferencesProvider);
  return SqliteGoalRepository(dbHelper, box, prefs);
});

final goalsProvider = AsyncNotifierProvider<GoalsNotifier, List<GoalModel>>(
  GoalsNotifier.new,
);

class GoalsNotifier extends AsyncNotifier<List<GoalModel>> {
  final _uuid = const Uuid();

  GoalRepository get _repository => ref.read(goalRepositoryProvider);

  @override
  FutureOr<List<GoalModel>> build() async {
    return await _repository.getGoals();
  }

  Future<void> createGoal({
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
    required GoalCategory category,
    required double targetValue,
    required String unit,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final newGoal = GoalModel(
        id: _uuid.v4(),
        title: title,
        description: description,
        startDate: startDate,
        endDate: endDate,
        category: category,
        targetValue: targetValue,
        currentValue: 0.0,
        unit: unit,
        plans: const [],
        isCompleted: false,
        createdAt: DateTime.now(),
      );
      final updated = [...currentGoals, newGoal];
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> deleteGoal(String goalId) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.where((g) => g.id != goalId).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> addPlan({
    required String goalId,
    required String title,
    required String description,
    required DateTime startDate,
    required DateTime endDate,
    required double targetValue,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final newPlan = PlanModel(
          id: _uuid.v4(),
          goalId: goalId,
          title: title,
          description: description,
          startDate: startDate,
          endDate: endDate,
          targetValue: targetValue,
          completedValue: 0.0,
          status: PlanStatus.active,
          tasks: const [],
          adjustments: const [],
          createdAt: DateTime.now(),
        );
        return _recalculateGoal(goal.copyWith(plans: [...goal.plans, newPlan]));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> updatePlanProgress({
    required String goalId,
    required String planId,
    required double completedValue,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final updatedPlans = goal.plans.map((plan) {
          if (plan.id != planId) return plan;
          if (plan.tasks.isNotEmpty) return plan;
          final isFinished = completedValue >= plan.targetValue;
          final newStatus = isFinished
              ? PlanStatus.completed
              : PlanStatus.active;
          return plan.copyWith(
            completedValue: completedValue,
            status: plan.status == PlanStatus.adjusted
                ? PlanStatus.adjusted
                : newStatus,
          );
        }).toList();
        return _recalculateGoal(goal.copyWith(plans: updatedPlans));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> adjustPlan({
    required String goalId,
    required String planId,
    required double newTargetValue,
    required DateTime newEndDate,
    required String reason,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final updatedPlans = goal.plans.map((plan) {
          if (plan.id != planId) return plan;
          final adjustment = AdjustmentModel(
            id: _uuid.v4(),
            timestamp: DateTime.now(),
            originalTargetValue: plan.targetValue,
            newTargetValue: newTargetValue,
            originalDeadline: plan.endDate,
            newDeadline: newEndDate,
            reason: reason,
          );
          double computedVal = plan.completedValue;
          if (plan.tasks.isNotEmpty) {
            final completedCount = plan.tasks
                .where((t) => t.isCompleted)
                .length;
            computedVal = (completedCount / plan.tasks.length) * newTargetValue;
          }
          return plan.copyWith(
            targetValue: newTargetValue,
            endDate: newEndDate,
            completedValue: computedVal,
            status: PlanStatus.adjusted,
            adjustments: [...plan.adjustments, adjustment],
          );
        }).toList();
        return _recalculateGoal(goal.copyWith(plans: updatedPlans));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> skipPlan({
    required String goalId,
    required String planId,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final updatedPlans = goal.plans.map((plan) {
          if (plan.id != planId) return plan;
          return plan.copyWith(status: PlanStatus.skipped);
        }).toList();
        return _recalculateGoal(goal.copyWith(plans: updatedPlans));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> addTaskToPlan({
    required String goalId,
    required String planId,
    required String taskTitle,
    DateTime? dueDate,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final updatedPlans = goal.plans.map((plan) {
          if (plan.id != planId) return plan;
          final newTask = TaskModel(
            id: _uuid.v4(),
            planId: planId,
            title: taskTitle,
            isCompleted: false,
            dueDate: dueDate,
            createdAt: DateTime.now(),
          );
          final updatedTasks = [...plan.tasks, newTask];
          final completedCount = updatedTasks
              .where((t) => t.isCompleted)
              .length;
          final computedVal =
              (completedCount / updatedTasks.length) * plan.targetValue;
          final isFinished = completedCount == updatedTasks.length;
          final newStatus = isFinished
              ? PlanStatus.completed
              : PlanStatus.active;
          return plan.copyWith(
            tasks: updatedTasks,
            completedValue: computedVal,
            status: plan.status == PlanStatus.adjusted
                ? PlanStatus.adjusted
                : newStatus,
          );
        }).toList();
        return _recalculateGoal(goal.copyWith(plans: updatedPlans));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> toggleTaskCompletion({
    required String goalId,
    required String planId,
    required String taskId,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final updatedPlans = goal.plans.map((plan) {
          if (plan.id != planId) return plan;
          final updatedTasks = plan.tasks.map((task) {
            if (task.id != taskId) return task;
            return task.copyWith(isCompleted: !task.isCompleted);
          }).toList();
          final completedCount = updatedTasks
              .where((t) => t.isCompleted)
              .length;
          final computedVal =
              (completedCount / updatedTasks.length) * plan.targetValue;
          final isFinished = completedCount == updatedTasks.length;
          final newStatus = isFinished
              ? PlanStatus.completed
              : PlanStatus.active;
          return plan.copyWith(
            tasks: updatedTasks,
            completedValue: computedVal,
            status: plan.status == PlanStatus.adjusted
                ? PlanStatus.adjusted
                : newStatus,
          );
        }).toList();
        return _recalculateGoal(goal.copyWith(plans: updatedPlans));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> updateTaskDueDate({
    required String goalId,
    required String planId,
    required String taskId,
    required DateTime dueDate,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final updatedPlans = goal.plans.map((plan) {
          if (plan.id != planId) return plan;
          final updatedTasks = plan.tasks.map((task) {
            if (task.id != taskId) return task;
            return task.copyWith(dueDate: dueDate);
          }).toList();
          return plan.copyWith(tasks: updatedTasks);
        }).toList();
        return _recalculateGoal(goal.copyWith(plans: updatedPlans));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> deleteTaskFromPlan({
    required String goalId,
    required String planId,
    required String taskId,
  }) async {
    state = await AsyncValue.guard(() async {
      final currentGoals = state.value ?? await _repository.getGoals();
      final updated = currentGoals.map((goal) {
        if (goal.id != goalId) return goal;
        final updatedPlans = goal.plans.map((plan) {
          if (plan.id != planId) return plan;
          final updatedTasks = plan.tasks.where((t) => t.id != taskId).toList();
          double computedVal = plan.completedValue;
          PlanStatus newStatus = plan.status;
          if (updatedTasks.isNotEmpty) {
            final completedCount = updatedTasks
                .where((t) => t.isCompleted)
                .length;
            computedVal =
                (completedCount / updatedTasks.length) * plan.targetValue;
            final isFinished = completedCount == updatedTasks.length;
            newStatus = isFinished ? PlanStatus.completed : PlanStatus.active;
          } else {
            computedVal = 0.0;
            newStatus = PlanStatus.active;
          }
          return plan.copyWith(
            tasks: updatedTasks,
            completedValue: computedVal,
            status: plan.status == PlanStatus.adjusted
                ? PlanStatus.adjusted
                : newStatus,
          );
        }).toList();
        return _recalculateGoal(goal.copyWith(plans: updatedPlans));
      }).toList();
      await _repository.saveGoals(updated);
      await NotificationService().refreshNotifications();
      return updated;
    });
  }

  Future<void> resetAllData() async {
    state = await AsyncValue.guard(() async {
      await _repository.saveGoals([]);
      await NotificationService().refreshNotifications();
      return [];
    });
  }

  GoalModel _recalculateGoal(GoalModel goal) {
    if (goal.plans.isEmpty) {
      return goal.copyWith(currentValue: 0.0, isCompleted: false);
    }
    final activePlans = goal.plans
        .where((p) => p.status != PlanStatus.skipped)
        .toList();
    final double totalCurrentValue = activePlans.fold(
      0.0,
      (sum, plan) => sum + plan.completedValue,
    );
    final bool finished = totalCurrentValue >= goal.targetValue;
    return goal.copyWith(
      currentValue: totalCurrentValue,
      isCompleted: finished,
    );
  }
}
