class TaskModel {
  final String id;
  final String planId;
  final String title;
  final bool isCompleted;
  final DateTime? dueDate;
  final DateTime createdAt;

  const TaskModel({
    required this.id,
    required this.planId,
    required this.title,
    this.isCompleted = false,
    this.dueDate,
    required this.createdAt,
  });

  TaskModel copyWith({
    String? id,
    String? planId,
    String? title,
    bool? isCompleted,
    DateTime? dueDate,
    DateTime? createdAt,
  }) {
    return TaskModel(
      id: id ?? this.id,
      planId: planId ?? this.planId,
      title: title ?? this.title,
      isCompleted: isCompleted ?? this.isCompleted,
      dueDate: dueDate ?? this.dueDate,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'planId': planId,
      'title': title,
      'isCompleted': isCompleted,
      'dueDate': dueDate?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id'] as String,
      planId: json['planId'] as String,
      title: json['title'] as String,
      isCompleted: json['isCompleted'] as bool? ?? false,
      dueDate: json['dueDate'] != null ? DateTime.parse(json['dueDate'] as String) : null,
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is TaskModel &&
        other.id == id &&
        other.planId == planId &&
        other.title == title &&
        other.isCompleted == isCompleted &&
        other.dueDate == dueDate &&
        other.createdAt == createdAt;
  }

  @override
  int get hashCode {
    return Object.hash(id, planId, title, isCompleted, dueDate, createdAt);
  }
}
