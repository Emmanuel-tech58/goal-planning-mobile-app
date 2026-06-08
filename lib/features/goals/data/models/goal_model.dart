import 'period_types.dart';
import 'plan_model.dart';

class GoalModel {
  final String id;
  final String title;
  final String description;
  final DateTime startDate;
  final DateTime endDate;
  final GoalCategory category;
  final double targetValue;
  final double currentValue;
  final String unit;
  final List<PlanModel> plans;
  final bool isCompleted;
  final DateTime createdAt;

  const GoalModel({
    required this.id,
    required this.title,
    required this.description,
    required this.startDate,
    required this.endDate,
    required this.category,
    required this.targetValue,
    this.currentValue = 0.0,
    required this.unit,
    this.plans = const [],
    this.isCompleted = false,
    required this.createdAt,
  });

  double get progressPercentage {
    if (targetValue <= 0.0) return 0.0;
    final pct = currentValue / targetValue;
    return pct > 1.0 ? 1.0 : (pct < 0.0 ? 0.0 : pct);
  }

  GoalModel copyWith({
    String? id,
    String? title,
    String? description,
    DateTime? startDate,
    DateTime? endDate,
    GoalCategory? category,
    double? targetValue,
    double? currentValue,
    String? unit,
    List<PlanModel>? plans,
    bool? isCompleted,
    DateTime? createdAt,
  }) {
    return GoalModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      category: category ?? this.category,
      targetValue: targetValue ?? this.targetValue,
      currentValue: currentValue ?? this.currentValue,
      unit: unit ?? this.unit,
      plans: plans ?? this.plans,
      isCompleted: isCompleted ?? this.isCompleted,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'description': description,
      'startDate': startDate.toIso8601String(),
      'endDate': endDate.toIso8601String(),
      // stored as 'periodType' key for backwards-compat read, but we write 'category'
      'category': category.toJson(),
      'targetValue': targetValue,
      'currentValue': currentValue,
      'unit': unit,
      'plans': plans.map((p) => p.toJson()).toList(),
      'isCompleted': isCompleted,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory GoalModel.fromJson(Map<String, dynamic> json) {
    // Support both old key ('periodType') and new key ('category')
    final categoryRaw =
        (json['category'] ?? json['periodType']) as String? ?? 'other';
    return GoalModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String? ?? '',
      startDate: DateTime.parse(json['startDate'] as String),
      endDate: DateTime.parse(json['endDate'] as String),
      category: GoalCategory.fromJson(categoryRaw),
      targetValue: (json['targetValue'] as num).toDouble(),
      currentValue: (json['currentValue'] as num? ?? 0.0).toDouble(),
      unit: json['unit'] as String? ?? '',
      plans: (json['plans'] as List? ?? [])
          .map((p) => PlanModel.fromJson(p as Map<String, dynamic>))
          .toList(),
      isCompleted: json['isCompleted'] as bool? ?? false,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is GoalModel &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.startDate == startDate &&
        other.endDate == endDate &&
        other.category == category &&
        other.targetValue == targetValue &&
        other.currentValue == currentValue &&
        other.unit == unit &&
        _listEquals(other.plans, plans) &&
        other.isCompleted == isCompleted &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      title,
      description,
      startDate,
      endDate,
      category,
      targetValue,
      currentValue,
      unit,
      Object.hashAll(plans),
      isCompleted,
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
