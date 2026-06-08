/// Category tag for a goal — used for filtering and display only.
enum GoalCategory {
  health,
  fitness,
  learning,
  finance,
  career,
  personal,
  creative,
  other;

  String toJson() => name;
  static GoalCategory fromJson(String json) {
    // Graceful fallback: old PeriodType values map to 'other'
    try {
      return GoalCategory.values.byName(json);
    } catch (_) {
      return GoalCategory.other;
    }
  }

  String get label {
    switch (this) {
      case GoalCategory.health:
        return 'Health';
      case GoalCategory.fitness:
        return 'Fitness';
      case GoalCategory.learning:
        return 'Learning';
      case GoalCategory.finance:
        return 'Finance';
      case GoalCategory.career:
        return 'Career';
      case GoalCategory.personal:
        return 'Personal';
      case GoalCategory.creative:
        return 'Creative';
      case GoalCategory.other:
        return 'Other';
    }
  }

  String get emoji {
    switch (this) {
      case GoalCategory.health:
        return '🏥';
      case GoalCategory.fitness:
        return '💪';
      case GoalCategory.learning:
        return '📚';
      case GoalCategory.finance:
        return '💰';
      case GoalCategory.career:
        return '💼';
      case GoalCategory.personal:
        return '🌱';
      case GoalCategory.creative:
        return '🎨';
      case GoalCategory.other:
        return '⭐';
    }
  }
}

enum PlanStatus {
  active,
  completed,
  skipped,
  adjusted;

  String toJson() => name;
  static PlanStatus fromJson(String json) => PlanStatus.values.byName(json);
}
