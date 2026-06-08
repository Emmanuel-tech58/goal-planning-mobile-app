import '../../features/goals/data/models/goal_model.dart';
import '../../features/goals/data/models/period_types.dart';
import '../../features/goals/data/models/plan_model.dart';

class GoalNotificationPlan {
  final String title;
  final String body;
  final int incompleteGoalCount;
  final int overdueItemCount;
  final int dueTodayItemCount;
  final int upcomingItemCount;

  const GoalNotificationPlan({
    required this.title,
    required this.body,
    required this.incompleteGoalCount,
    required this.overdueItemCount,
    required this.dueTodayItemCount,
    required this.upcomingItemCount,
  });

  int get totalActionItemCount =>
      overdueItemCount + dueTodayItemCount + upcomingItemCount;
}

class GoalNotificationPlanner {
  const GoalNotificationPlanner();

  GoalNotificationPlan? buildDailyPlan(
    List<GoalModel> goals, {
    DateTime? now,
    int toneSeed = 0,
  }) {
    final today = _dateOnly(now ?? DateTime.now());
    final activeGoals = goals.where((goal) => !goal.isCompleted).toList();
    if (activeGoals.isEmpty) return null;

    final overdue = <String>[];
    final dueToday = <String>[];
    final upcoming = <String>[];

    for (final goal in activeGoals) {
      _classifyDeadline(
        label: 'Goal: ${goal.title}',
        deadline: goal.endDate,
        today: today,
        overdue: overdue,
        dueToday: dueToday,
        upcoming: upcoming,
      );

      for (final plan in goal.plans.where(_isOpenPlan)) {
        final openTasks = plan.tasks
            .where((task) => !task.isCompleted)
            .toList();
        if (openTasks.isEmpty && plan.progressPercentage >= 1.0) continue;

        _classifyDeadline(
          label: 'Plan: ${plan.title}',
          deadline: plan.endDate,
          today: today,
          overdue: overdue,
          dueToday: dueToday,
          upcoming: upcoming,
        );

        for (final task in openTasks) {
          final dueDate = task.dueDate ?? plan.endDate;
          _classifyDeadline(
            label: 'Task: ${task.title}',
            deadline: dueDate,
            today: today,
            overdue: overdue,
            dueToday: dueToday,
            upcoming: upcoming,
          );
        }
      }
    }

    final body = _buildBody(
      activeGoals: activeGoals.length,
      overdue: overdue,
      dueToday: dueToday,
      upcoming: upcoming,
    );

    return GoalNotificationPlan(
      title: _buildTitle(overdue.length, dueToday.length, toneSeed: toneSeed),
      body: body,
      incompleteGoalCount: activeGoals.length,
      overdueItemCount: overdue.length,
      dueTodayItemCount: dueToday.length,
      upcomingItemCount: upcoming.length,
    );
  }

  bool _isOpenPlan(PlanModel plan) {
    return plan.status == PlanStatus.active ||
        plan.status == PlanStatus.adjusted;
  }

  void _classifyDeadline({
    required String label,
    required DateTime deadline,
    required DateTime today,
    required List<String> overdue,
    required List<String> dueToday,
    required List<String> upcoming,
  }) {
    final date = _dateOnly(deadline);
    if (date.isBefore(today)) {
      overdue.add(label);
    } else if (date == today) {
      dueToday.add(label);
    } else if (!date.isAfter(today.add(const Duration(days: 7)))) {
      upcoming.add(label);
    }
  }

  String _buildTitle(
    int overdueCount,
    int dueTodayCount, {
    required int toneSeed,
  }) {
    if (overdueCount > 0) {
      return _pick([
        'Your focus queue needs you',
        'A goal is waiting on you',
        'Deadline check: time to move',
      ], toneSeed);
    }
    if (dueTodayCount > 0) {
      return _pick([
        'Today has a goal with your name on it',
        'Your next win is due today',
        'Tiny push, real progress',
      ], toneSeed);
    }
    return _pick([
      'Your goals are warmed up',
      'A quick progress check-in',
      'Keep the streak alive',
    ], toneSeed);
  }

  String _buildBody({
    required int activeGoals,
    required List<String> overdue,
    required List<String> dueToday,
    required List<String> upcoming,
  }) {
    final parts = <String>[];
    if (overdue.isNotEmpty) {
      parts.add('${overdue.length} overdue: ${_preview(overdue)}.');
    }
    if (dueToday.isNotEmpty) {
      parts.add('${dueToday.length} due today: ${_preview(dueToday)}.');
    }
    if (upcoming.isNotEmpty) {
      parts.add('${upcoming.length} coming up: ${_preview(upcoming)}.');
    }
    if (parts.isEmpty) {
      parts.add(
        '$activeGoals active ${activeGoals == 1 ? 'goal' : 'goals'}. Pick one move and keep your rhythm.',
      );
    }
    return parts.join(' ');
  }

  String _preview(List<String> items) {
    const maxPreviewItems = 2;
    final preview = items.take(maxPreviewItems).join(', ');
    final remaining = items.length - maxPreviewItems;
    if (remaining <= 0) return preview;
    return '$preview, +$remaining more';
  }

  String _pick(List<String> options, int seed) {
    return options[seed.abs() % options.length];
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}
