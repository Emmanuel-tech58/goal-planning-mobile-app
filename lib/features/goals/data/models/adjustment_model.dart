class AdjustmentModel {
  final String id;
  final DateTime timestamp;
  final double originalTargetValue;
  final double newTargetValue;
  final DateTime originalDeadline;
  final DateTime newDeadline;
  final String reason;

  const AdjustmentModel({
    required this.id,
    required this.timestamp,
    required this.originalTargetValue,
    required this.newTargetValue,
    required this.originalDeadline,
    required this.newDeadline,
    required this.reason,
  });

  AdjustmentModel copyWith({
    String? id,
    DateTime? timestamp,
    double? originalTargetValue,
    double? newTargetValue,
    DateTime? originalDeadline,
    DateTime? newDeadline,
    String? reason,
  }) {
    return AdjustmentModel(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      originalTargetValue: originalTargetValue ?? this.originalTargetValue,
      newTargetValue: newTargetValue ?? this.newTargetValue,
      originalDeadline: originalDeadline ?? this.originalDeadline,
      newDeadline: newDeadline ?? this.newDeadline,
      reason: reason ?? this.reason,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'timestamp': timestamp.toIso8601String(),
      'originalTargetValue': originalTargetValue,
      'newTargetValue': newTargetValue,
      'originalDeadline': originalDeadline.toIso8601String(),
      'newDeadline': newDeadline.toIso8601String(),
      'reason': reason,
    };
  }

  factory AdjustmentModel.fromJson(Map<String, dynamic> json) {
    return AdjustmentModel(
      id: json['id'] as String,
      timestamp: DateTime.parse(json['timestamp'] as String),
      originalTargetValue: (json['originalTargetValue'] as num).toDouble(),
      newTargetValue: (json['newTargetValue'] as num).toDouble(),
      originalDeadline: DateTime.parse(json['originalDeadline'] as String),
      newDeadline: DateTime.parse(json['newDeadline'] as String),
      reason: json['reason'] as String,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AdjustmentModel &&
        other.id == id &&
        other.timestamp == timestamp &&
        other.originalTargetValue == originalTargetValue &&
        other.newTargetValue == newTargetValue &&
        other.originalDeadline == originalDeadline &&
        other.newDeadline == newDeadline &&
        other.reason == reason;
  }

  @override
  int get hashCode {
    return Object.hash(
      id,
      timestamp,
      originalTargetValue,
      newTargetValue,
      originalDeadline,
      newDeadline,
      reason,
    );
  }
}
