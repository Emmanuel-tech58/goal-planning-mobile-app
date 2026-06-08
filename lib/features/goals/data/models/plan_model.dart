import 'period_types.dart';
import 'task_model.dart';
import 'adjustment_model.dart';

class PlanModel {
  final String id;
  final String goalId;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final double targetValue;
  final double completedValue;
  final PlanStatus status;
  final List<TaskModel> tasks;
  final List<AdjustmentModel> adjustments;
  final DateTime createdAt;

  const PlanModel({
    required this.id,
    required this.goalId,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.targetValue,
    this.completedValue = 0.0,
    this.status = PlanStatus.active,
    this.tasks = const [],
    this.adjustments = const [],
    required this.createdAt,
  });

  double get progressPercentage {
    if (targetValue <= 0.0) return 0.0;
    final pct = completedValue / targetValue;
    return pct > 1.0 ? 1.0 : (pct < 0.0 ? 0.0 : pct);
  }

  PlanModel copyWith({
    String? id,
    String? goalId,
    String? title,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    double? targetValue,
    double? completedValue,
    PlanStatus? status,
    List<TaskModel>? tasks,
    List<AdjustmentModel>? adjustments,
    DateTime? createdAt,
  }) {
    return PlanModel(
      id: id ?? this.id,
      goalId: goalId ?? this.goalId,
      title: title ?? this.title,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      targetValue: targetValue ?? this.targetValue,
      completedValue: completedValue ?? this.completedValue,
      status: status ?? this.status,
      tasks: tasks ?? this.tasks,
      adjustments: adjustments ?? this.adjustments,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'goalId': goalId,
      'title': title,
      'description': description,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      'targetValue': targetValue,
      'completedValue': completedValue,
      'status': status.toJson(),
      'tasks': tasks.map((t) => t.toJson()).toList(),
      'adjustments': adjustments.map((a) => a.toJson()).toList(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory PlanModel.fromJson(Map<String, dynamic> json) {
    return PlanModel(
      id: json['id'] as String,
      goalId: json['goalId'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(
        // support old 'deadline' key as fallback for endDate
        (json['endDate'] ?? json['deadline']) as String,
      ),
      targetValue: (json['targetValue'] as num).toDouble(),
      completedValue: (json['completedValue'] as num? ?? 0.0).toDouble(),
      status: PlanStatus.fromJson(json['status'] as String),
      tasks: (json['tasks'] as List? ?? [])
          .map((t) => TaskModel.fromJson(t as Map<String, dynamic>))
          .toList(),
      adjustments: (json['adjustments'] as List? ?? [])
          .map((a) => AdjustmentModel.fromJson(a as Map<String, dynamic>))
          .toList(),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PlanModel &&
        other.id == id &&
        other.goalId == goalId &&
        other.title == title &&
        other.description == description &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.targetValue == targetValue &&
        other.completedValue == completedValue &&
        other.status == status &&
        _listEquals(other.tasks, tasks) &&
        _listEquals(other.adjustments, adjustments) &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      goalId,
      title,
      description,
      startDate,
      endDate,
      targetValue,
      completedValue,
      status,
      Object.hashAll(tasks),
      Object.hashAll(adjustments),
      createdAt,
    );
  }

  bool _listEquals(List a, List b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
