import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hive/hive.dart';
import '../../../../core/database/database_helper.dart';
import '../models/goal_model.dart';
import '../models/plan_model.dart';
import '../models/task_model.dart';
import '../models/adjustment_model.dart';
import '../models/period_types.dart';

abstract class GoalRepository {
  Future<List<GoalModel>> getGoals();
  List<GoalModel> getGoalsSync();
  Future<void> saveGoals(List<GoalModel> goals);
}

class SqliteGoalRepository implements GoalRepository {
  final DatabaseHelper _dbHelper;
  final Box? _hiveBox;
  final SharedPreferences? _oldPrefs;

  static const String _oldSharedPrefsKey = 'goals_tracker_data';

  List<GoalModel> _cachedGoals = [];

  SqliteGoalRepository(this._dbHelper, [this._hiveBox, this._oldPrefs]);

  @override
  List<GoalModel> getGoalsSync() => _cachedGoals;

  @override
  Future<List<GoalModel>> getGoals() async {
    try {
      final db = await _dbHelper.database;
      debugPrint('SQLITE: Fetching goals from database...');

      final List<Map<String, dynamic>> goalMaps = await db.query(
        'goals',
        orderBy: 'createdAt DESC',
      );
      debugPrint('SQLITE: Found ${goalMaps.length} goals in SQLite');

      if (goalMaps.isEmpty) {
        return await _migrateFromOldSources();
      }

      // Fetch ALL plans, tasks, and adjustments at once to avoid N+1 queries
      // This is a major performance optimization for startup and refresh
      final List<Map<String, dynamic>> allPlanMaps = await db.query('plans', orderBy: 'createdAt ASC');
      final List<Map<String, dynamic>> allTaskMaps = await db.query('tasks', orderBy: 'createdAt ASC');
      final List<Map<String, dynamic>> allAdjMaps = await db.query('adjustments', orderBy: 'timestamp ASC');

      // Group tasks by planId
      final Map<String, List<TaskModel>> tasksByPlanId = {};
      for (var t in allTaskMaps) {
        final planId = t['planId'] as String;
        tasksByPlanId.putIfAbsent(planId, () => []).add(
          TaskModel(
            id: t['id'],
            planId: planId,
            title: t['title'],
            isCompleted: t['isCompleted'] == 1,
            dueDate: t['dueDate'] != null ? DateTime.parse(t['dueDate']) : null,
            createdAt: DateTime.parse(t['createdAt']),
          ),
        );
      }

      // Group adjustments by planId
      final Map<String, List<AdjustmentModel>> adjsByPlanId = {};
      for (var a in allAdjMaps) {
        final planId = a['planId'] as String;
        adjsByPlanId.putIfAbsent(planId, () => []).add(
          AdjustmentModel(
            id: a['id'],
            timestamp: DateTime.parse(a['timestamp']),
            originalTargetValue: (a['originalTargetValue'] as num).toDouble(),
            newTargetValue: (a['newTargetValue'] as num).toDouble(),
            originalDeadline: DateTime.parse(a['originalDeadline']),
            newDeadline: DateTime.parse(a['newDeadline']),
            reason: a['reason'],
          ),
        );
      }

      // Group plans by goalId
      final Map<String, List<PlanModel>> plansByGoalId = {};
      for (var p in allPlanMaps) {
        final goalId = p['goalId'] as String;
        final planId = p['id'] as String;
        plansByGoalId.putIfAbsent(goalId, () => []).add(
          PlanModel(
            id: planId,
            goalId: goalId,
            title: p['title'],
            description: p['description'] ?? '',
            startDate: DateTime.parse(p['startDate']),
            endDate: DateTime.parse(p['endDate']),
            targetValue: (p['targetValue'] as num).toDouble(),
            completedValue: (p['completedValue'] as num).toDouble(),
            status: PlanStatus.fromJson(p['status']),
            createdAt: DateTime.parse(p['createdAt']),
            tasks: tasksByPlanId[planId] ?? [],
            adjustments: adjsByPlanId[planId] ?? [],
          ),
        );
      }

      final List<GoalModel> goals = goalMaps.map((g) {
        final goalId = g['id'] as String;
        return GoalModel(
          id: goalId,
          title: g['title'],
          description: g['description'] ?? '',
          startDate: DateTime.parse(g['startDate']),
          endDate: DateTime.parse(g['endDate']),
          category: GoalCategory.fromJson(g['category']),
          targetValue: (g['targetValue'] as num).toDouble(),
          currentValue: (g['currentValue'] as num).toDouble(),
          unit: g['unit'],
          isCompleted: g['isCompleted'] == 1,
          createdAt: DateTime.parse(g['createdAt']),
          plans: plansByGoalId[goalId] ?? [],
        );
      }).toList();

      _cachedGoals = goals;
      return goals;
    } catch (e, stack) {
      debugPrint('SQLITE ERROR in getGoals: $e');
      debugPrint(stack.toString());
      return _cachedGoals;
    }
  }

  Future<List<GoalModel>> _migrateFromOldSources() async {
    // Hive Migration
    final hiveBox = _hiveBox;
    if (hiveBox != null && hiveBox.isNotEmpty) {
      debugPrint('SQLITE: Migrating from Hive...');
      try {
        final List<GoalModel> hiveGoals = hiveBox.values
            .map((item) => GoalModel.fromJson(_deepCastMap(item as Map)))
            .toList();
        await saveGoals(hiveGoals);
        // Clear Hive after successful migration
        await hiveBox.clear();
        return hiveGoals;
      } catch (e) {
        debugPrint('SQLITE ERROR: Hive migration failed: $e');
      }
    }

    // SharedPrefs Migration
    final oldPrefs = _oldPrefs;
    if (oldPrefs != null) {
      final String? jsonString = oldPrefs.getString(_oldSharedPrefsKey);
      if (jsonString != null) {
        debugPrint('SQLITE: Migrating from SharedPrefs...');
        try {
          final List<dynamic> decoded = jsonDecode(jsonString) as List<dynamic>;
          final goals = decoded
              .map((item) => GoalModel.fromJson(item as Map<String, dynamic>))
              .toList();
          await saveGoals(goals);
          // Clear SharedPrefs after successful migration
          await oldPrefs.remove(_oldSharedPrefsKey);
          return goals;
        } catch (e) {
          debugPrint('SQLITE ERROR: SharedPrefs migration failed: $e');
        }
      }
    }
    return [];
  }

  @override
  Future<void> saveGoals(List<GoalModel> goals) async {
    try {
      final db = await _dbHelper.database;
      debugPrint('SQLITE: Saving ${goals.length} goals to SQLite...');
      _cachedGoals = goals;

      await db.transaction((txn) async {
        // Clear all existing data (Order matters for foreign keys if not using CASCADE, but we use it)
        await txn.delete('adjustments');
        await txn.delete('tasks');
        await txn.delete('plans');
        await txn.delete('goals');

        for (var goal in goals) {
          await txn.insert('goals', {
            'id': goal.id,
            'title': goal.title,
            'description': goal.description,
            'startDate': goal.startDate.toIso8601String(),
            'endDate': goal.endDate.toIso8601String(),
            'category': goal.category.toJson(),
            'targetValue': goal.targetValue,
            'currentValue': goal.currentValue,
            'unit': goal.unit,
            'isCompleted': goal.isCompleted ? 1 : 0,
            'createdAt': goal.createdAt.toIso8601String(),
          });

          for (var plan in goal.plans) {
            await txn.insert('plans', {
              'id': plan.id,
              'goalId': goal.id,
              'title': plan.title,
              'description': plan.description,
              'startDate': plan.startDate.toIso8601String(),
              'endDate': plan.endDate.toIso8601String(),
              'targetValue': plan.targetValue,
              'completedValue': plan.completedValue,
              'status': plan.status.toJson(),
              'createdAt': plan.createdAt.toIso8601String(),
            });

            for (var task in plan.tasks) {
              await txn.insert('tasks', {
                'id': task.id,
                'planId': plan.id,
                'title': task.title,
                'isCompleted': task.isCompleted ? 1 : 0,
                'dueDate': task.dueDate?.toIso8601String(),
                'createdAt': task.createdAt.toIso8601String(),
              });
            }

            for (var adj in plan.adjustments) {
              await txn.insert('adjustments', {
                'id': adj.id,
                'planId': plan.id,
                'timestamp': adj.timestamp.toIso8601String(),
                'originalTargetValue': adj.originalTargetValue,
                'newTargetValue': adj.newTargetValue,
                'originalDeadline': adj.originalDeadline.toIso8601String(),
                'newDeadline': adj.newDeadline.toIso8601String(),
                'reason': adj.reason,
              });
            }
          }
        }
      });
      debugPrint('SQLITE: Save successful');
    } catch (e, stack) {
      debugPrint('SQLITE ERROR in saveGoals: $e');
      debugPrint(stack.toString());
      rethrow;
    }
  }

  Map<String, dynamic> _deepCastMap(Map dynamicMap) {
    return dynamicMap.map((key, value) {
      final String stringKey = key.toString();
      if (value is Map) return MapEntry(stringKey, _deepCastMap(value));
      if (value is List) {
        return MapEntry(
          stringKey,
          value.map((e) => e is Map ? _deepCastMap(e) : e).toList(),
        );
      }
      return MapEntry(stringKey, value);
    });
  }
}
