import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:caloriq/main.dart';
import 'package:caloriq/providers/auth_provider.dart';
import 'package:caloriq/providers/meal_log_provider.dart';
import 'package:caloriq/providers/theme_provider.dart';
import 'package:caloriq/providers/user_profile_provider.dart';

void main() {
  testWidgets('CaloriqApp renders SplashScreen without provider errors', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => ThemeProvider()),
          ChangeNotifierProvider(create: (_) => UserProfileProvider()),
          ChangeNotifierProvider(create: (_) => MealLogProvider()),
          ChangeNotifierProvider(create: (_) => AuthProvider()),
        ],
        child: const CaloriqApp(),
      ),
    );

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.text('Caloriq'), findsOneWidget);

    // Advance past the 1800ms splash timer + transition so no pending timers remain.
    await tester.pump(const Duration(milliseconds: 2200));
    await tester.pumpAndSettle();
  });
}
