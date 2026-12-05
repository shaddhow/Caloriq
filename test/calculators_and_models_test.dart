import 'package:flutter_test/flutter_test.dart';
import 'package:caloriq/models/food_item.dart';
import 'package:caloriq/models/meal_log.dart';
import 'package:caloriq/models/scanned_meal_result.dart';
import 'package:caloriq/models/user_profile.dart';
import 'package:caloriq/utils/calculators.dart';

void main() {
  group('Calculators', () {
    test('calcBMI handles valid and zero height', () {
      expect(calcBMI(68, 172), closeTo(22.98, 0.05));
      expect(calcBMI(68, 0), 0.0);
    });

    test('getBMICategory returns expected ranges', () {
      expect(getBMICategory(17.5), 'Underweight');
      expect(getBMICategory(22.0), 'Healthy');
      expect(getBMICategory(27.0), 'Overweight');
      expect(getBMICategory(31.5), 'Obese');
    });

    test('getBMIPosition clamps between 0 and 1', () {
      expect(getBMIPosition(10.0), 0.0);
      expect(getBMIPosition(25.0), 0.5);
      expect(getBMIPosition(45.0), 1.0);
    });

    test('calcTDEE and calcBudget enforce safety floor', () {
      final tdee = calcTDEE(
        weightKg: 70,
        heightCm: 175,
        age: 26,
        gender: 'Male',
        activityLevel: 'Moderate',
      );
      expect(tdee, greaterThan(2000));

      expect(
        calcBudget(tdee: 1800, goal: 'Lose fat', pace: 'Extreme', gender: 'Male'),
        1500,
      );
      expect(
        calcBudget(tdee: 1600, goal: 'Lose fat', pace: 'Extreme', gender: 'Female'),
        1200,
      );
    });
  });

  group('Model serialization', () {
    test('FoodItem round-trip toMap/fromMap', () {
      final item = FoodItem(
        id: 'f1',
        name: 'Chicken Curry',
        kcal: 210,
        protein: 22.0,
        carbs: 4.0,
        fat: 12.0,
        mealType: 'Lunch',
        cuisine: 'Bangladeshi',
      );

      final restored = FoodItem.fromMap(item.toMap());
      expect(restored.id, 'f1');
      expect(restored.name, 'Chicken Curry');
      expect(restored.kcal, 210);
      expect(restored.protein, 22.0);
      expect(restored.mealType, 'Lunch');
    });

    test('MealLog aggregates macros and round-trips', () {
      final log = MealLog(
        id: 'm1',
        mealType: 'Breakfast',
        date: DateTime(2026, 12, 5, 8, 30),
        items: [
          FoodItem(name: '2 Ruti', kcal: 200, protein: 6, carbs: 40, fat: 2),
          FoodItem(name: '1 Dim', kcal: 70, protein: 6.5, carbs: 0.5, fat: 4.5),
        ],
      );

      expect(log.totalKcal, 270);
      expect(log.totalProtein, 12.5);

      final restored = MealLog.fromMap(log.toMap());
      expect(restored.items.length, 2);
      expect(restored.totalKcal, 270);
      expect(restored.mealType, 'Breakfast');
    });

    test('UserProfile round-trip toMap/fromMap', () {
      const profile = UserProfile(
        gender: 'Female',
        age: 24,
        height: 162.0,
        weight: 56.0,
        activityLevel: 'Active',
        goal: 'Maintain',
        pace: 'Mild',
        cuisine: 'Indian',
      );

      final restored = UserProfile.fromMap(profile.toMap());
      expect(restored.gender, 'Female');
      expect(restored.age, 24);
      expect(restored.cuisine, 'Indian');
    });

    test('ScannedMealResult round-trip toMap/fromMap', () {
      final result = ScannedMealResult(
        mealName: 'Bangladeshi Lunch',
        totalKcal: 560,
        totalCarbs: 72,
        totalProtein: 28,
        totalFat: 18,
        items: [
          FoodItem(name: 'Rice', kcal: 240, protein: 4, carbs: 52, fat: 1),
        ],
        omitAdvice: 'Reduce rice',
        omitSavingsKcal: 130,
        volumeSwapAdvice: 'Add salad',
        healthInsight: 'Balanced protein',
        confidence: 0.94,
      );

      final restored = ScannedMealResult.fromMap(result.toMap());
      expect(restored.mealName, 'Bangladeshi Lunch');
      expect(restored.omitSavingsKcal, 130);
      expect(restored.items.length, 1);
    });
  });
}
