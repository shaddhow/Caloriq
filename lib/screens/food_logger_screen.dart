import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/food_item.dart';
import '../providers/meal_log_provider.dart';
import '../providers/user_profile_provider.dart';
import '../services/ai_food_scanner_service.dart';
import '../utils/app_theme.dart';
import '../utils/food_data.dart';
import '../widgets/custom_button.dart';
import '../widgets/custom_card.dart';
import '../widgets/glassy_badge.dart';
import 'ai_food_scanner_screen.dart';

class FoodLoggerScreen extends StatefulWidget {
  final String? initialMealType;

  const FoodLoggerScreen({super.key, this.initialMealType});

  @override
  State<FoodLoggerScreen> createState() => _FoodLoggerScreenState();
}

class _FoodLoggerScreenState extends State<FoodLoggerScreen> {
  late String _selectedTab;
  String? _selectedCuisine;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<FoodItem> _loggedSessionItems = [];

  final List<String> _mealTabs = const [
    'Breakfast',
    'Lunch',
    'Snacks',
    'Dinner',
  ];

  @override
  void initState() {
    super.initState();
    _selectedTab = widget.initialMealType ?? 'Breakfast';
    if (!_mealTabs.contains(_selectedTab)) {
      _selectedTab = 'Breakfast';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Macro Totals
  int get _totalKcal =>
      _loggedSessionItems.fold(0, (sum, item) => sum + item.kcal);
  double get _totalCarbs =>
      _loggedSessionItems.fold(0.0, (sum, item) => sum + item.carbs);
  double get _totalProtein =>
      _loggedSessionItems.fold(0.0, (sum, item) => sum + item.protein);
  double get _totalFat =>
      _loggedSessionItems.fold(0.0, (sum, item) => sum + item.fat);

  double get _carbsKcal => _totalCarbs * 4.0;
  double get _proteinKcal => _totalProtein * 4.0;
  double get _fatKcal => _totalFat * 9.0;
  double get _totalMacroKcal => _carbsKcal + _proteinKcal + _fatKcal;

  int get _carbsPercent => _totalMacroKcal > 0
      ? ((_carbsKcal / _totalMacroKcal) * 100).round()
      : 0;
  int get _proteinPercent => _totalMacroKcal > 0
      ? ((_proteinKcal / _totalMacroKcal) * 100).round()
      : 0;
  int get _fatPercent => _totalMacroKcal > 0
      ? ((_fatKcal / _totalMacroKcal) * 100).round()
      : 0;

  void _addFoodItem(FoodItem item) {
    setState(() {
      _loggedSessionItems.add(item);
    });
  }

  void _removeFoodItem(int index) {
    setState(() {
      _loggedSessionItems.removeAt(index);
    });
  }

  bool _isAiEstimating = false;

  Future<void> _estimateWithAi(String query, String activeCuisine) async {
    if (query.trim().isEmpty) return;
    setState(() => _isAiEstimating = true);

    try {
      final item = await AiFoodScannerService.estimateNutritionForFood(
        query: query,
        cuisine: activeCuisine,
      );
      if (!mounted) return;
      _addFoodItem(item);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppTheme.lime, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Added "${item.name}" (${item.kcal} kcal) via CaloriQ AI!',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          backgroundColor: AppTheme.ink,
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not estimate: $e'),
          backgroundColor: AppTheme.coral,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isAiEstimating = false);
      }
    }
  }

  void _saveMealLogs() {
    final mealProvider = Provider.of<MealProvider>(context, listen: false);
    for (final item in _loggedSessionItems) {
      mealProvider.addLoggedItem(item.copyWith(mealType: _selectedTab));
    }

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Saved ${_loggedSessionItems.length} items to $_selectedTab'),
        backgroundColor: AppTheme.ink,
        duration: const Duration(seconds: 2),
      ),
    );

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      setState(() {
        _loggedSessionItems.clear();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final userProvider = Provider.of<UserProfileProvider>(context);
    final activeCuisine = _selectedCuisine ?? userProvider.cuisine;

    List<FoodItem> currentOptions = [];
    if (activeCuisine == 'All') {
      for (final cuisineMap in FoodData.foodsByCuisine.values) {
        if (cuisineMap.containsKey(_selectedTab)) {
          currentOptions.addAll(cuisineMap[_selectedTab]!);
        }
      }
    } else {
      final db = FoodData.getFoodDatabaseForCuisine(activeCuisine);
      currentOptions = db[_selectedTab] ?? [];
    }

    // Search filter
    final filteredOptions = currentOptions.where((item) {
      if (_searchQuery.isEmpty) return true;
      return item.name.toLowerCase().contains(_searchQuery.toLowerCase());
    }).toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. HEADER ROW ("Log meal" + "Close" button)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Log meal',
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.8,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => Navigator.of(context).pop(),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 11,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF1A1A21)
                                  : AppTheme.card,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              'Close',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: isDark ? Colors.white : AppTheme.ink,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 2. HORIZONTAL SCROLLABLE TAB PILLS
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: _mealTabs.map((tab) {
                          final isSelected = _selectedTab == tab;
                          final pillBg = isSelected
                              ? (isDark ? Colors.white : AppTheme.ink)
                              : (isDark
                                  ? const Color(0xFF1A1A21)
                                  : AppTheme.card);
                          final pillFg = isSelected
                              ? (isDark ? AppTheme.ink : Colors.white)
                              : (isDark ? Colors.white : AppTheme.ink);

                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _selectedTab = tab;
                                });
                              },
                              behavior: HitTestBehavior.opaque,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 11,
                                ),
                                decoration: BoxDecoration(
                                  color: pillBg,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: Text(
                                  tab,
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: pillFg,
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Cuisine Filter Pills Row
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      child: Row(
                        children: [
                          _buildCuisineFilterChip(
                            label: 'All Cuisines',
                            flag: '🌍',
                            isSelected: activeCuisine == 'All',
                            onTap: () => setState(() => _selectedCuisine = 'All'),
                            isDark: isDark,
                          ),
                          ...FoodData.supportedCuisines.map((c) {
                            return _buildCuisineFilterChip(
                              label: c,
                              flag: FoodData.cuisineFlags[c] ?? '',
                              isSelected: activeCuisine == c,
                              onTap: () => setState(() => _selectedCuisine = c),
                              isDark: isDark,
                            );
                          }),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // AI Camera Scanner Banner
                    GestureDetector(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => AiFoodScannerScreen(
                              targetMealType: _selectedTab,
                            ),
                          ),
                        );
                      },
                      behavior: HitTestBehavior.opaque,
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: isDark
                                ? const [Color(0xFF22281B), Color(0xFF191D14)]
                                : const [Color(0xFFF1FBE5), Color(0xFFE5F7D0)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.lime.withValues(
                              alpha: isDark ? 0.35 : 0.6,
                            ),
                            width: 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: const BoxDecoration(
                                color: AppTheme.lime,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: AppTheme.ink,
                                size: 20,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Text(
                                        'AI Food Camera Scanner',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 13,
                                          color: isDark ? Colors.white : AppTheme.ink,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: AppTheme.lime,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: const Text(
                                          'NEW',
                                          style: TextStyle(
                                            fontSize: 9,
                                            fontWeight: FontWeight.w900,
                                            color: AppTheme.ink,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    'Snap plate to detect calories, portion & volume swaps',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w500,
                                      color: isDark
                                          ? const Color(0xFFB0B8A6)
                                          : const Color(0xFF5E6D4E),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const Icon(
                              Icons.arrow_forward_ios_rounded,
                              size: 13,
                              color: AppTheme.lime,
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 3. SEARCH BAR
                    TextField(
                      controller: _searchController,
                      onChanged: (val) {
                        setState(() {
                          _searchQuery = val;
                        });
                      },
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: isDark ? Colors.white : AppTheme.ink,
                      ),
                      decoration: InputDecoration(
                        hintText: 'Search rice, dal, hilsa…',
                        suffixIcon: IconButton(
                          icon: const Icon(
                            Icons.camera_alt_rounded,
                            color: AppTheme.lime,
                          ),
                          onPressed: () {
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => AiFoodScannerScreen(
                                  targetMealType: _selectedTab,
                                ),
                              ),
                            );
                          },
                        ),
                        hintStyle: TextStyle(
                          color: Theme.of(context).hintColor,
                          fontSize: 14,
                        ),
                        filled: true,
                        fillColor:
                            isDark ? const Color(0xFF1A1A21) : AppTheme.card,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(99),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // 4. "QUICK PORTIONS" SECTION
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Quick portions',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: Theme.of(context).hintColor,
                          ),
                        ),
                        GestureDetector(
                          onTap: () => _showAddCustomFoodDialog(context),
                          behavior: HitTestBehavior.opaque,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDark
                                  ? const Color(0xFF222B1A)
                                  : const Color(0xFFF1FBE5),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: AppTheme.lime
                                    .withValues(alpha: isDark ? 0.4 : 0.7),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.add_rounded,
                                  size: 14,
                                  color: AppTheme.lime,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Custom food',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: isDark
                                        ? AppTheme.lime
                                        : const Color(0xFF38690D),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    if (filteredOptions.isNotEmpty)
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: filteredOptions.map((food) {
                          final flag = FoodData.cuisineFlags[food.cuisine] ?? '';
                          return GestureDetector(
                            onTap: () => _addFoodItem(food),
                            behavior: HitTestBehavior.opaque,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isDark
                                    ? const Color(0xFF1A1A21)
                                    : AppTheme.card,
                                borderRadius: BorderRadius.circular(99),
                              ),
                              child: RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: isDark ? Colors.white : AppTheme.ink,
                                  ),
                                  children: [
                                    if (activeCuisine == 'All' && flag.isNotEmpty)
                                      TextSpan(text: '$flag '),
                                    TextSpan(text: '+ ${food.name} '),
                                    TextSpan(
                                      text: '${food.kcal}',
                                      style: TextStyle(
                                        color: Theme.of(context).hintColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      )
                    else if (_searchQuery.isNotEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isDark
                              ? const Color(0xFF1F1F2A)
                              : const Color(0xFFF7F6F1),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark
                                ? const Color(0xFF2E2E3E)
                                : const Color(0xFFE4E1D8),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              'Not in local list',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark ? Colors.white : AppTheme.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'CaloriQ AI can estimate macros and calories for "$_searchQuery" instantly.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12,
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                            const SizedBox(height: 12),
                            GestureDetector(
                              onTap: _isAiEstimating
                                  ? null
                                  : () => _estimateWithAi(
                                        _searchQuery,
                                        activeCuisine == 'All'
                                            ? userProvider.cuisine
                                            : activeCuisine,
                                      ),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 16,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.lime,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: _isAiEstimating
                                    ? const SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          valueColor:
                                              AlwaysStoppedAnimation<Color>(
                                            AppTheme.ink,
                                          ),
                                        ),
                                      )
                                    : const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.auto_awesome,
                                            size: 14,
                                            color: AppTheme.ink,
                                          ),
                                          SizedBox(width: 6),
                                          Text(
                                            'Estimate with CaloriQ AI',
                                            style: TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w800,
                                              color: AppTheme.ink,
                                            ),
                                          ),
                                        ],
                                      ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 20),

                    // 5. MEAL SUMMARY CARD
                    CustomCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'This meal',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).hintColor,
                                ),
                              ),
                              RichText(
                                text: TextSpan(
                                  style: TextStyle(
                                    fontFamily: 'Plus Jakarta Sans',
                                    color:
                                        isDark ? Colors.white : AppTheme.ink,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: '$_totalKcal ',
                                      style: const TextStyle(
                                        fontSize: 26,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.5,
                                      ),
                                    ),
                                    TextSpan(
                                      text: 'kcal',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: Theme.of(context).hintColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Segmented Macro Bar
                          _MacroSegmentBar(
                            carbsPercent: _carbsPercent,
                            proteinPercent: _proteinPercent,
                            fatPercent: _fatPercent,
                          ),
                          const SizedBox(height: 10),

                          // Macro Legend Percentages
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _buildMacroLegend(
                                label: 'Carbs',
                                percent: _carbsPercent,
                                color: AppTheme.lime,
                              ),
                              _buildMacroLegend(
                                label: 'Protein',
                                percent: _proteinPercent,
                                color: const Color(0xFFA78BFA),
                              ),
                              _buildMacroLegend(
                                label: 'Fat',
                                percent: _fatPercent,
                                color: const Color(0xFFFF9B71),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),

                          const Divider(height: 1),
                          const SizedBox(height: 10),

                          // Logged Items List
                          if (_loggedSessionItems.isEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Text(
                                'Tap a portion to add it.',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: Theme.of(context).hintColor,
                                ),
                              ),
                            )
                          else
                            ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: _loggedSessionItems.length,
                              separatorBuilder: (_, _) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final item = _loggedSessionItems[index];
                                return Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 12),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        item.name,
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Text(
                                            '${item.kcal} kcal',
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w500,
                                              color:
                                                  Theme.of(context).hintColor,
                                            ),
                                          ),
                                          const SizedBox(width: 8),
                                          GestureDetector(
                                            onTap: () => _removeFoodItem(index),
                                            child: Icon(
                                              Icons.close,
                                              size: 16,
                                              color:
                                                  Theme.of(context).hintColor,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // 6. BOTTOM "SAVE TO [TAB]" BUTTON
            Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 12,
                bottom: Navigator.of(context).canPop() ? 16 : 96,
              ),
              child: CustomButton(
                text: 'Save to $_selectedTab',
                onPressed: _saveMealLogs,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMacroLegend({
    required String label,
    required int percent,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          '$label $percent%',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Theme.of(context).hintColor,
          ),
        ),
      ],
    );
  }

  Widget _buildCuisineFilterChip({
    required String label,
    required String flag,
    required bool isSelected,
    required VoidCallback onTap,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: isSelected
                ? (isDark ? AppTheme.lime : AppTheme.ink)
                : (isDark ? const Color(0xFF1E1E26) : const Color(0xFFF4F3EE)),
            borderRadius: BorderRadius.circular(99),
            border: Border.all(
              color: isSelected
                  ? (isDark ? AppTheme.lime : AppTheme.ink)
                  : (isDark ? const Color(0xFF2B2B36) : const Color(0xFFE4E1D8)),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (flag.isNotEmpty) ...[
                GlassyBadge.flag(flag, size: 20, fontSize: 12),
                const SizedBox(width: 7),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                  color: isSelected
                      ? (isDark ? AppTheme.ink : Colors.white)
                      : (isDark ? const Color(0xFFB5B5C2) : const Color(0xFF5A5A66)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAddCustomFoodDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final nameCtrl = TextEditingController();
    final kcalCtrl = TextEditingController();
    final carbsCtrl = TextEditingController();
    final proteinCtrl = TextEditingController();
    final fatCtrl = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF191924) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: isDark ? Colors.white24 : Colors.black12,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Add Custom Food',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Quickly log homemade recipes or unlisted items',
                  style: TextStyle(
                    fontSize: 13,
                    color: Theme.of(context).hintColor,
                  ),
                ),
                const SizedBox(height: 16),

                // Name input
                TextField(
                  controller: nameCtrl,
                  decoration: InputDecoration(
                    labelText: 'Food Name (e.g. Homemade Khichuri)',
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF22222E)
                        : const Color(0xFFF7F6F2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Calories input
                TextField(
                  controller: kcalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Calories (kcal)',
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF22222E)
                        : const Color(0xFFF7F6F2),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // Macros row
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: carbsCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Carbs (g)',
                          filled: true,
                          fillColor: isDark
                              ? const Color(0xFF22222E)
                              : const Color(0xFFF7F6F2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: proteinCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Protein (g)',
                          filled: true,
                          fillColor: isDark
                              ? const Color(0xFF22222E)
                              : const Color(0xFFF7F6F2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: fatCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: 'Fat (g)',
                          filled: true,
                          fillColor: isDark
                              ? const Color(0xFF22222E)
                              : const Color(0xFFF7F6F2),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                CustomButton(
                  text: 'Add to $_selectedTab',
                  onPressed: () {
                    final name = nameCtrl.text.trim();
                    final kcal = int.tryParse(kcalCtrl.text.trim()) ?? 0;
                    if (name.isEmpty || kcal <= 0) return;

                    final carbs = double.tryParse(carbsCtrl.text.trim()) ?? 0.0;
                    final protein =
                        double.tryParse(proteinCtrl.text.trim()) ?? 0.0;
                    final fat = double.tryParse(fatCtrl.text.trim()) ?? 0.0;

                    final customItem = FoodItem(
                      name: name,
                      kcal: kcal,
                      carbs: carbs,
                      protein: protein,
                      fat: fat,
                      mealType: _selectedTab,
                    );

                    _addFoodItem(customItem);
                    Navigator.of(ctx).pop();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// Colored Macro Segmented Bar
class _MacroSegmentBar extends StatelessWidget {
  final int carbsPercent;
  final int proteinPercent;
  final int fatPercent;

  const _MacroSegmentBar({
    required this.carbsPercent,
    required this.proteinPercent,
    required this.fatPercent,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final trackColor = isDark ? const Color(0xFF2A2A33) : const Color(0xFFE9E6DF);

    final total = carbsPercent + proteinPercent + fatPercent;

    return Container(
      height: 10,
      width: double.infinity,
      decoration: BoxDecoration(
        color: trackColor,
        borderRadius: BorderRadius.circular(9),
      ),
      clipBehavior: Clip.antiAlias,
      child: total == 0
          ? Container(color: trackColor)
          : Row(
              children: [
                if (carbsPercent > 0)
                  Expanded(
                    flex: carbsPercent,
                    child: Container(color: AppTheme.lime),
                  ),
                if (proteinPercent > 0)
                  Expanded(
                    flex: proteinPercent,
                    child: Container(color: const Color(0xFFA78BFA)),
                  ),
                if (fatPercent > 0)
                  Expanded(
                    flex: fatPercent,
                    child: Container(color: const Color(0xFFFF9B71)),
                  ),
              ],
            ),
    );
  }
}
