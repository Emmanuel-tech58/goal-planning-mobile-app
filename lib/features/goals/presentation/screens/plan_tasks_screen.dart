import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/goal_model.dart';
import '../../data/models/plan_model.dart';
import '../../data/models/task_model.dart';
import '../providers/goals_provider.dart';

class PlanTasksScreen extends ConsumerWidget {
  final String goalId;
  final String planId;

  const PlanTasksScreen({
    super.key,
    required this.goalId,
    required this.planId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final goalsAsync = ref.watch(goalsProvider);
    return goalsAsync.when(
      skipLoadingOnReload: true,
      loading: () =>
          const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (error, _) => Scaffold(
        appBar: AppBar(title: const Text('Tasks')),
        body: Center(child: Text('Error: $error')),
      ),
      data: (goals) {
        final goal = goals.where((item) => item.id == goalId).firstOrNull;
        final plan = goal?.plans.where((item) => item.id == planId).firstOrNull;
        if (goal == null || plan == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Tasks')),
            body: const Center(child: Text('This step could not be found.')),
          );
        }
        return _PlanTasksBody(goal: goal, plan: plan);
      },
    );
  }
}

class _PlanTasksBody extends ConsumerStatefulWidget {
  final GoalModel goal;
  final PlanModel plan;

  const _PlanTasksBody({required this.goal, required this.plan});

  @override
  ConsumerState<_PlanTasksBody> createState() => _PlanTasksBodyState();
}

class _PlanTasksBodyState extends ConsumerState<_PlanTasksBody> {
  @override
  void dispose() {
    super.dispose();
  }

  GoalModel get goal => widget.goal;
  PlanModel get plan => widget.plan;

  @override
  Widget build(BuildContext context) {
    final tasks = [...plan.tasks]
      ..sort((a, b) => _taskDueDate(a).compareTo(_taskDueDate(b)));
    final completed = tasks.where((task) => task.isCompleted).length;
    final textSecondary = AppTheme.textSecondary(context);
    final textPrimary = AppTheme.textPrimary(context);
    final border = AppTheme.borderColor(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(plan.title, overflow: TextOverflow.ellipsis),
        actions: [
          IconButton(
            icon: const Icon(Icons.tune),
            onPressed: () => _showAdjustSheet(context),
            tooltip: 'Adjust Step',
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.cardColor(context),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: border),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: AppTheme.accentCyan.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.task_alt_rounded,
                            color: AppTheme.accentCyan,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                plan.tasks.isNotEmpty
                                    ? '$completed of ${tasks.length} tasks done'
                                    : '${(plan.progressPercentage * 100).toStringAsFixed(0)}% Complete',
                                style: TextStyle(
                                  color: textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Deadline: ${DateFormat('MMM d, yyyy').format(plan.endDate)}',
                                style: TextStyle(
                                  color: textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${plan.completedValue.toStringAsFixed(1)} / ${plan.targetValue.toStringAsFixed(1)} ${goal.unit}',
                          style: TextStyle(
                            fontSize: 13,
                            color: textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          '${(plan.progressPercentage * 100).toStringAsFixed(0)}%',
                          style: const TextStyle(
                            color: AppTheme.accentCyan,
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Stack(
                      children: [
                        Container(
                          height: 8,
                          decoration: BoxDecoration(
                            color: border,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        FractionallySizedBox(
                          widthFactor: plan.progressPercentage.clamp(0.0, 1.0),
                          child: Container(
                            height: 8,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [
                                  AppTheme.accentCyan,
                                  Color(0xFF22D3EE),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Tasks',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryIndigo,
                ),
              ),
            ),

            if (tasks.isEmpty)
              _EmptyTasks(
                onAdd: () => _showTaskSheet(context, ref),
                onLog: () => _showLogProgressSheet(context),
              )
            else
              ListView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                itemCount: tasks.length,
                itemBuilder: (_, index) => _TaskCard(
                  goal: goal,
                  plan: plan,
                  task: tasks[index],
                  onEdit: () =>
                      _showTaskSheet(context, ref, task: tasks[index]),
                ),
              ),

            if (plan.adjustments.isNotEmpty) ...[
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
                child: Text(
                  'Adjustment History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                child: Column(
                  children: plan.adjustments.map((adj) {
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppTheme.cardColor(context),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.history,
                                size: 14,
                                color: AppTheme.warningOrange,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                DateFormat('MMM d, yyyy').format(adj.timestamp),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Target: ${adj.originalTargetValue} → ${adj.newTargetValue} ${goal.unit}',
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                          Text(
                            'Reason: ${adj.reason}',
                            style: TextStyle(
                              fontSize: 12,
                              color: textSecondary,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ] else
              const SizedBox(height: 100),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showTaskSheet(context, ref),
        icon: const Icon(Icons.add_task_rounded),
        label: const Text('Add Task'),
      ),
    );
  }

  void _showLogProgressSheet(BuildContext context) async {
    final result = await showModalBottomSheet<double>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _LogProgressSheet(
        initialValue: plan.completedValue,
        unit: goal.unit,
        title: plan.title,
      ),
    );

    if (result != null) {
      // Defer state update to next frame to avoid "rebuild during dismissal" errors
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref
            .read(goalsProvider.notifier)
            .updatePlanProgress(
              goalId: goal.id,
              planId: plan.id,
              completedValue: result,
            );
      });
    }
  }

  void _showAdjustSheet(BuildContext context) async {
    final result =
        await showModalBottomSheet<
          ({double target, DateTime endDate, String reason, bool skip})
        >(
          context: context,
          isScrollControlled: true,
          backgroundColor: AppTheme.cardColor(context),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (ctx) => _AdjustStepSheet(
            initialTarget: plan.targetValue,
            initialEndDate: plan.endDate,
            unit: goal.unit,
            minDate: goal.startDate,
            maxDate: goal.endDate,
          ),
        );

    if (result != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (result.skip) {
          Navigator.pop(context); // Go back to goal details
          ref
              .read(goalsProvider.notifier)
              .skipPlan(goalId: goal.id, planId: plan.id);
        } else {
          ref
              .read(goalsProvider.notifier)
              .adjustPlan(
                goalId: goal.id,
                planId: plan.id,
                newTargetValue: result.target,
                newEndDate: result.endDate,
                reason: result.reason,
              );
        }
      });
    }
  }

  DateTime _taskDueDate(TaskModel task) => task.dueDate ?? plan.endDate;

  void _showTaskSheet(
    BuildContext context,
    WidgetRef ref, {
    TaskModel? task,
  }) async {
    final result = await showModalBottomSheet<({String title, DateTime date})>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppTheme.cardColor(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _TaskEditSheet(
        task: task,
        planEndDate: plan.endDate,
        planStartDate: plan.startDate,
      ),
    );

    if (result != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (task == null) {
          ref
              .read(goalsProvider.notifier)
              .addTaskToPlan(
                goalId: goal.id,
                planId: plan.id,
                taskTitle: result.title,
                dueDate: result.date,
              );
        } else {
          ref
              .read(goalsProvider.notifier)
              .updateTaskDueDate(
                goalId: goal.id,
                planId: plan.id,
                taskId: task.id,
                dueDate: result.date,
              );
        }
      });
    }
  }
}

// ── Internal Modal Sheets ───────────────────────────────────────────────────

class _LogProgressSheet extends StatefulWidget {
  final double initialValue;
  final String unit;
  final String title;

  const _LogProgressSheet({
    required this.initialValue,
    required this.unit,
    required this.title,
  });

  @override
  State<_LogProgressSheet> createState() => _LogProgressSheetState();
}

class _LogProgressSheetState extends State<_LogProgressSheet> {
  late TextEditingController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialValue.toString());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderColor(context),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text(
            'Log Progress: ${widget.title}',
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Enter your total progress for this step in ${widget.unit}.',
            style: TextStyle(
              color: AppTheme.textSecondary(context),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 20),
          TextField(
            controller: _ctrl,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'Total Completed',
              suffixText: widget.unit,
              prefixIcon: const Icon(Icons.edit_rounded),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                final val = double.tryParse(_ctrl.text.trim());
                if (val != null && val >= 0) {
                  Navigator.pop(context, val);
                }
              },
              child: const Text('Update Progress'),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdjustStepSheet extends StatefulWidget {
  final double initialTarget;
  final DateTime initialEndDate;
  final String unit;
  final DateTime minDate;
  final DateTime maxDate;

  const _AdjustStepSheet({
    required this.initialTarget,
    required this.initialEndDate,
    required this.unit,
    required this.minDate,
    required this.maxDate,
  });

  @override
  State<_AdjustStepSheet> createState() => _AdjustStepSheetState();
}

class _AdjustStepSheetState extends State<_AdjustStepSheet> {
  late TextEditingController _targetCtrl;
  late TextEditingController _reasonCtrl;
  late DateTime _endDate;

  @override
  void initState() {
    super.initState();
    _targetCtrl = TextEditingController(text: widget.initialTarget.toString());
    _reasonCtrl = TextEditingController();
    _endDate = widget.initialEndDate;
  }

  @override
  void dispose() {
    _targetCtrl.dispose();
    _reasonCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        left: 24,
        right: 24,
        top: 12,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Adjust Step',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _targetCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: InputDecoration(
              labelText: 'New Target (${widget.unit})',
            ),
          ),
          const SizedBox(height: 16),
          ListTile(
            title: const Text('New Deadline'),
            subtitle: Text(DateFormat('MMM d, yyyy').format(_endDate)),
            trailing: const Icon(Icons.calendar_today),
            onTap: () async {
              final p = await showDatePicker(
                context: context,
                initialDate: _endDate,
                firstDate: widget.minDate,
                lastDate: widget.maxDate,
              );
              if (p != null) setState(() => _endDate = p);
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _reasonCtrl,
            decoration: const InputDecoration(labelText: 'Reason for change'),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.pop(context, (
                      target: widget.initialTarget,
                      endDate: _endDate,
                      reason: '',
                      skip: true,
                    ));
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.accentRose,
                  ),
                  child: const Text('Skip Step'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () {
                    final val = double.tryParse(_targetCtrl.text) ?? 0.0;
                    if (val <= 0) return;
                    Navigator.pop(context, (
                      target: val,
                      endDate: _endDate,
                      reason: _reasonCtrl.text.trim().isEmpty
                          ? 'Manual adjustment'
                          : _reasonCtrl.text.trim(),
                      skip: false,
                    ));
                  },
                  child: const Text('Save Changes'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TaskEditSheet extends StatefulWidget {
  final TaskModel? task;
  final DateTime planEndDate;
  final DateTime planStartDate;

  const _TaskEditSheet({
    this.task,
    required this.planEndDate,
    required this.planStartDate,
  });

  @override
  State<_TaskEditSheet> createState() => _TaskEditSheetState();
}

class _TaskEditSheetState extends State<_TaskEditSheet> {
  late TextEditingController _titleCtrl;
  late DateTime _dueDate;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.task?.title ?? '');
    _dueDate = widget.task?.dueDate ?? widget.planEndDate;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        left: 20,
        right: 20,
        top: 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.borderColor(context),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              widget.task == null ? 'Add Task' : 'Edit Task Deadline',
              style: TextStyle(
                color: AppTheme.textPrimary(context),
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _titleCtrl,
              enabled: widget.task == null,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Task name',
                prefixIcon: Icon(Icons.add_task_rounded),
              ),
            ),
            const SizedBox(height: 16),
            InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _dueDate,
                  firstDate: widget.planStartDate,
                  lastDate: widget.planEndDate,
                );
                if (picked != null) setState(() => _dueDate = picked);
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.scaffoldBg(context),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.borderColor(context)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.event_available_rounded,
                      color: AppTheme.primaryIndigo,
                      size: 18,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      DateFormat('MMM d, yyyy').format(_dueDate),
                      style: TextStyle(
                        color: AppTheme.textPrimary(context),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      'Task deadline',
                      style: TextStyle(
                        color: AppTheme.textMuted(context),
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  final title = _titleCtrl.text.trim();
                  if (title.isEmpty) return;
                  Navigator.pop(context, (title: title, date: _dueDate));
                },
                child: Text(widget.task == null ? 'Add Task' : 'Save Deadline'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskCard extends ConsumerWidget {
  final GoalModel goal;
  final PlanModel plan;
  final TaskModel task;
  final VoidCallback onEdit;

  const _TaskCard({
    required this.goal,
    required this.plan,
    required this.task,
    required this.onEdit,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dueDate = task.dueDate ?? plan.endDate;
    final dateLabel = DateFormat('MMM d').format(dueDate);
    final overdue = _dateOnly(dueDate).isBefore(_dateOnly(DateTime.now()));

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: AppTheme.cardColor(context),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppTheme.borderColor(context)),
      ),
      child: ListTile(
        leading: Checkbox(
          value: task.isCompleted,
          activeColor: AppTheme.accentCyan,
          onChanged: (_) => ref
              .read(goalsProvider.notifier)
              .toggleTaskCompletion(
                goalId: goal.id,
                planId: plan.id,
                taskId: task.id,
              ),
        ),
        title: Text(
          task.title,
          style: TextStyle(
            color: task.isCompleted
                ? AppTheme.textMuted(context)
                : AppTheme.textPrimary(context),
            decoration: task.isCompleted ? TextDecoration.lineThrough : null,
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Row(
          children: [
            Icon(
              Icons.event_rounded,
              size: 14,
              color: overdue
                  ? AppTheme.accentRose
                  : AppTheme.textMuted(context),
            ),
            const SizedBox(width: 4),
            Text(
              overdue ? 'Overdue: $dateLabel' : 'Due $dateLabel',
              style: TextStyle(
                color: overdue
                    ? AppTheme.accentRose
                    : AppTheme.textMuted(context),
                fontSize: 12,
              ),
            ),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'edit') onEdit();
            if (value == 'delete') {
              ref
                  .read(goalsProvider.notifier)
                  .deleteTaskFromPlan(
                    goalId: goal.id,
                    planId: plan.id,
                    taskId: task.id,
                  );
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'edit', child: Text('Edit deadline')),
            PopupMenuItem(value: 'delete', child: Text('Delete')),
          ],
        ),
      ),
    );
  }

  DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);
}

class _EmptyTasks extends StatelessWidget {
  final VoidCallback onAdd;
  final VoidCallback onLog;

  const _EmptyTasks({required this.onAdd, required this.onLog});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppTheme.accentCyan.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.task_alt_rounded,
                size: 40,
                color: AppTheme.accentCyan,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'No tasks yet',
              style: TextStyle(
                color: AppTheme.textPrimary(context),
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Add specific tasks or log progress manually.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppTheme.textSecondary(context),
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                OutlinedButton.icon(
                  onPressed: onLog,
                  icon: const Icon(Icons.add_chart_rounded, size: 18),
                  label: const Text('Log Progress'),
                  style: OutlinedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  onPressed: onAdd,
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('Add Task'),
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
