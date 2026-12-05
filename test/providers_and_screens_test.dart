import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:caloriq/models/food_item.dart';
import 'package:caloriq/models/user_profile.dart';
import 'package:caloriq/providers/auth_provider.dart';
import 'package:caloriq/providers/meal_log_provider.dart';
import 'package:caloriq/providers/theme_provider.dart';
import 'package:caloriq/providers/user_profile_provider.dart';
import 'package:caloriq/screens/home_screen.dart';
import 'package:caloriq/screens/login_screen.dart';
import 'package:caloriq/widgets/calorie_ring.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Providers', () {
    test('MealLogProvider adds, removes, and tracks water & weight', () async {
      final provider = MealLogProvider();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final initialCount = provider.loggedToday.length;
      final item = FoodItem(
        id: 'test-1',
        name: 'Boiled Egg',
        kcal: 70,
        protein: 6.5,
        carbs: 0.5,
        fat: 4.5,
        mealType: 'Breakfast',
      );

      provider.addLoggedItem(item);
      expect(provider.loggedToday.length, initialCount + 1);

      provider.removeLoggedItem(item);
      expect(provider.loggedToday.length, initialCount);

      final startWater = provider.waterMl;
      provider.addWater(250);
      expect(provider.waterMl, startWater + 250);
      provider.removeWater(250);
      expect(provider.waterMl, startWater);

      provider.setTodayWeight(66.5);
      expect(provider.todayWeight, 66.5);

      provider.clearTodayLogs();
      expect(provider.loggedToday, isEmpty);
      expect(provider.totalKcal, 0);
    });

    test('UserProfileProvider saves and reloads profile', () async {
      final provider = UserProfileProvider();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      const updated = UserProfile(
        gender: 'Female',
        age: 28,
        height: 165.0,
        weight: 60.0,
        activityLevel: 'Active',
        goal: 'Maintain',
        pace: 'Mild',
        cuisine: 'Bangladeshi',
      );

      await provider.saveUserProfile(updated);
      expect(provider.isOnboarded, isTrue);
      expect(provider.cuisine, 'Bangladeshi');
      expect(provider.tdee, greaterThan(1500));

      final reloaded = UserProfileProvider();
      await reloaded.loadUserFromPrefs();
      expect(reloaded.isOnboarded, isTrue);
      expect(reloaded.profile.age, 28);
      expect(reloaded.profile.gender, 'Female');
    });

    test('AuthProvider defaults to unauthenticated and supports guest mode',
        () async {
      final auth = AuthProvider();
      await Future<void>.delayed(const Duration(milliseconds: 50));

      expect(auth.isAuthenticated, isFalse);
      await auth.continueAsGuest();
      expect(auth.isGuest, isTrue);
      expect(auth.isAuthenticated, isTrue);
      expect(auth.userDisplayName, 'Guest User');
    });
  });

  group('Screens', () {
    testWidgets('HomeScreen renders CalorieRing and meal sections',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => UserProfileProvider()),
            ChangeNotifierProvider(create: (_) => MealLogProvider()),
            ChangeNotifierProvider(create: (_) => AuthProvider()),
          ],
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(CalorieRing), findsOneWidget);
      expect(find.text('Breakfast'), findsOneWidget);
    });

    testWidgets('LoginScreen renders sign in controls and guest button',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => ThemeProvider()),
            ChangeNotifierProvider(create: (_) => UserProfileProvider()),
            ChangeNotifierProvider(create: (_) => MealLogProvider()),
            ChangeNotifierProvider(create: (_) => AuthProvider()),
          ],
          child: const MaterialApp(
            home: LoginScreen(),
          ),
        ),
      );

      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byType(TextFormField), findsAtLeastNWidgets(2));
      expect(find.textContaining('Guest'), findsWidgets);
    });
  });
}
