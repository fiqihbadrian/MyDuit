class GoalModel {
  final String id;
  final String name;
  final int icon;
  final int color;
  final double targetAmount;
  final double currentAmount;
  final DateTime createdAt;
  final DateTime? deadline;
  final String? description;

  GoalModel({
    required this.id,
    required this.name,
    required this.icon,
    required this.color,
    required this.targetAmount,
    required this.currentAmount,
    required this.createdAt,
    this.deadline,
    this.description,
  });

  double get progressPercentage {
    if (targetAmount == 0) return 0;
    return (currentAmount / targetAmount * 100).clamp(0, 100);
  }

  double get remainingAmount {
    return (targetAmount - currentAmount).clamp(0, double.infinity);
  }

  bool get isCompleted => currentAmount >= targetAmount;

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'icon': icon,
      'color': color,
      'targetAmount': targetAmount,
      'currentAmount': currentAmount,
      'createdAt': createdAt.toIso8601String(),
      'deadline': deadline?.toIso8601String(),
      'description': description,
    };
  }

  factory GoalModel.fromMap(Map<String, dynamic> map) {
    return GoalModel(
      id: map['id'],
      name: map['name'],
      icon: map['icon'],
      color: map['color'],
      targetAmount: map['targetAmount'],
      currentAmount: map['currentAmount'],
      createdAt: DateTime.parse(map['createdAt']),
      deadline: map['deadline'] != null ? DateTime.parse(map['deadline']) : null,
      description: map['description'],
    );
  }
}
