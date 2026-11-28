import 'package:equatable/equatable.dart';

enum MealSlot {
  breakfast('Breakfast'),
  lunch('Lunch'),
  dinner('Dinner'),
  snack('Snack');

  const MealSlot(this.label);
  final String label;

  /// Rough share of the daily calorie target each slot should take.
  /// Used by the planner; values are a common 25/35/30/10 split.
  double get calorieShare => switch (this) {
        MealSlot.breakfast => 0.25,
        MealSlot.lunch => 0.35,
        MealSlot.dinner => 0.30,
        MealSlot.snack => 0.10,
      };
}

const weekDayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// A week of planned meals. Only recipe ids are stored, so the plan stays
/// small and survives dataset updates. Day index 0 is Monday.
class WeekPlan extends Equatable {
  const WeekPlan({this.slots = const {}, this.householdSize = 2});

  const WeekPlan.empty() : this();

  /// Key is `day:slot`, e.g. `0:breakfast`; value is the recipe id.
  final Map<String, String> slots;
  final int householdSize;

  static String _key(int day, MealSlot slot) => '$day:${slot.name}';

  String? recipeAt(int day, MealSlot slot) => slots[_key(day, slot)];

  bool isFilled(int day, MealSlot slot) => slots.containsKey(_key(day, slot));

  int get plannedCount => slots.length;

  bool get isEmpty => slots.isEmpty;

  Iterable<String> get recipeIds => slots.values;

  List<String> recipeIdsForDay(int day) => [
        for (final s in MealSlot.values)
          if (recipeAt(day, s) case final id?) id,
      ];

  WeekPlan assign(int day, MealSlot slot, String recipeId) =>
      WeekPlan(
        slots: {...slots, _key(day, slot): recipeId},
        householdSize: householdSize,
      );

  WeekPlan remove(int day, MealSlot slot) => WeekPlan(
        slots: Map.of(slots)..remove(_key(day, slot)),
        householdSize: householdSize,
      );

  WeekPlan cleared() => WeekPlan(householdSize: householdSize);

  WeekPlan withHouseholdSize(int size) =>
      WeekPlan(slots: slots, householdSize: size.clamp(1, 12));

  /// Drops entries whose recipe no longer exists.
  WeekPlan retainWhere(bool Function(String recipeId) keep) => WeekPlan(
        slots: {
          for (final e in slots.entries)
            if (keep(e.value)) e.key: e.value,
        },
        householdSize: householdSize,
      );

  Map<String, dynamic> toJson() => {
        'version': 1,
        'household_size': householdSize,
        'slots': slots,
      };

  factory WeekPlan.fromJson(Map<String, dynamic> json) {
    final raw = (json['slots'] as Map?) ?? const {};
    return WeekPlan(
      slots: {
        for (final e in raw.entries) '${e.key}': '${e.value}',
      },
      householdSize: (json['household_size'] as num?)?.toInt() ?? 2,
    );
  }

  @override
  List<Object?> get props => [slots, householdSize];
}
