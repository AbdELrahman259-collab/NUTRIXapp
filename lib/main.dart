import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'data/local_foods.dart';

void main() {
  runApp(const NutrixApp());
}

class NutrixApp extends StatelessWidget {
  const NutrixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'NUTRIX',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101418),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF38D996),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: const HomePage(),
    );
  }
}

class FoodEntry {
  final String label;
  final double grams;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double sodium;

  const FoodEntry({
    required this.label,
    required this.grams,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.sodium,
  });
}

class NutritionLookup {
  static Future<FoodEntry?> lookup(String rawInput) async {
    final parsed = parseFoodInput(rawInput);

    for (final food in localFoods) {
      final matched = food.aliases.any((alias) {
        final normAlias = normalizeArabic(alias);
        return parsed.query.contains(normAlias) ||
            normAlias.contains(parsed.query);
      });

      if (matched) {
        final double grams;
        if (parsed.isCount || parsed.isSpoon) {
          grams = parsed.amount * food.defaultGrams;
        } else {
          grams = parsed.amount;
        }

        final factor = grams / 100.0;
        return FoodEntry(
          label: '${food.aliases.first} (${grams.toStringAsFixed(0)}g)',
          grams: grams,
          calories: food.calories * factor,
          protein: food.protein * factor,
          carbs: food.carbs * factor,
          fat: food.fat * factor,
          sodium: food.sodium * factor,
        );
      }
    }

    final uri = Uri.https(
      'world.openfoodfacts.org',
      '/cgi/search.pl',
      {
        'search_terms': parsed.query,
        'search_simple': '1',
        'action': 'process',
        'json': '1',
        'page_size': '1',
      },
    );

    final res = await http.get(uri).timeout(const Duration(seconds: 7));
    if (res.statusCode != 200) return null;

    final data = jsonDecode(res.body) as Map<String, dynamic>;
    final products = (data['products'] as List?) ?? [];
    if (products.isEmpty) return null;

    final p = products.first as Map<String, dynamic>;
    final nut = (p['nutriments'] as Map?) ?? {};

    double numVal(String key) {
      final v = nut[key];
      if (v is num) return v.toDouble();
      return double.tryParse(v?.toString() ?? '') ?? 0;
    }

    final grams = parsed.amount <= 1 ? 100.0 : parsed.amount;
    final factor = grams / 100.0;
    final sod100 = numVal('sodium_100g') > 0
        ? numVal('sodium_100g') * 1000
        : numVal('salt_100g') * 400;

    final productName = (p['product_name']?.toString().trim().isNotEmpty == true)
        ? p['product_name'].toString().trim()
        : parsed.query;

    return FoodEntry(
      label: '$productName (${grams.toStringAsFixed(0)}g)',
      grams: grams,
      calories: numVal('energy-kcal_100g') * factor,
      protein: numVal('proteins_100g') * factor,
      carbs: numVal('carbohydrates_100g') * factor,
      fat: numVal('fat_100g') * factor,
      sodium: sod100 * factor,
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final List<FoodEntry> _items = [];

  double get _totalCalories => _items.fold(0, (s, e) => s + e.calories);
  double get _totalProtein => _items.fold(0, (s, e) => s + e.protein);
  double get _totalCarbs => _items.fold(0, (s, e) => s + e.carbs);
  double get _totalFat => _items.fold(0, (s, e) => s + e.fat);
  double get _totalSodium => _items.fold(0, (s, e) => s + e.sodium);

  String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(1);

  Future<void> _openSmartAddSheet() async {
    final ctrl = TextEditingController();
    FoodEntry? preview;
    bool loading = false;
    String? error;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF151B20),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            Future<void> search() async {
              final text = ctrl.text.trim();
              if (text.isEmpty) return;
              setModalState(() {
                loading = true;
                error = null;
                preview = null;
              });
              try {
                final found = await NutritionLookup.lookup(text);
                setModalState(() {
                  loading = false;
                  if (found == null) {
                    error = 'مش لاقي الأكلة دي، جرب اسم أوضح (مثال: 150جم بانيه).';
                  } else {
                    preview = found;
                  }
                });
              } catch (_) {
                setModalState(() {
                  loading = false;
                  error = 'تعذر البحث الآن، جرّب أكلة من القاموس المحلي.';
                });
              }
            }

            return Directionality(
              textDirection: TextDirection.rtl,
              child: Padding(
                padding: EdgeInsets.only(
                  left: 20,
                  right: 20,
                  top: 20,
                  bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'إضافة أكلة ذكية',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'مثال: 100 جرام فراخ، 150جم بانيه، 3 بيض، معلقة عسل',
                      style: TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: ctrl,
                            onSubmitted: (_) => search(),
                            decoration: const InputDecoration(
                              hintText: 'اكتب الأكلة والكمية...',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          height: 54,
                          child: FilledButton(
                            onPressed: loading ? null : search,
                            child: const Text('احسب'),
                          ),
                        ),
                      ],
                    ),
                    if (loading) ...[
                      const SizedBox(height: 16),
                      const Center(child: CircularProgressIndicator()),
                    ],
                    if (error != null) ...[
                      const SizedBox(height: 12),
                      Text(error!, style: const TextStyle(color: Colors.redAccent)),
                    ],
                    if (preview != null) ...[
                      const SizedBox(height: 16),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1B2329),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              preview!.label,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'السعرات: ${_fmt(preview!.calories)} kcal  |  البروتين: ${_fmt(preview!.protein)}g',
                            ),
                            Text(
                              'الكارب: ${_fmt(preview!.carbs)}g  |  الدهون: ${_fmt(preview!.fat)}g  |  الصوديوم: ${_fmt(preview!.sodium)}mg',
                              style: const TextStyle(color: Colors.white70),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: FilledButton.icon(
                          onPressed: () {
                            setState(() => _items.insert(0, preview!));
                            Navigator.pop(ctx);
                          },
                          icon: const Icon(Icons.check),
                          label: const Text('إضافة لليوم'),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NUTRIX', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (_items.isNotEmpty)
            IconButton(
              onPressed: () => setState(() => _items.clear()),
              icon: const Icon(Icons.refresh),
            ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Your daily nutrition',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: NutrientCard(
                    title: 'Calories',
                    value: _fmt(_totalCalories),
                    unit: 'kcal',
                    icon: Icons.local_fire_department,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NutrientCard(
                    title: 'Protein',
                    value: _fmt(_totalProtein),
                    unit: 'g',
                    icon: Icons.fitness_center,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NutrientCard(
                    title: 'Fat',
                    value: _fmt(_totalFat),
                    unit: 'g',
                    icon: Icons.opacity,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: NutrientCard(
                    title: 'Carbs',
                    value: _fmt(_totalCarbs),
                    unit: 'g',
                    icon: Icons.grain,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: NutrientCard(
                    title: 'Sodium',
                    value: _fmt(_totalSodium),
                    unit: 'mg',
                    icon: Icons.water_drop_outlined,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: _items.isEmpty
                  ? const Center(
                      child: Text(
                        'اضغط ADD FOOD واكتب مثلاً: 100 جرام فراخ',
                        textDirection: TextDirection.rtl,
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : ListView.separated(
                      itemCount: _items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final it = _items[i];
                        return Dismissible(
                          key: ValueKey('${it.label}_$i'),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) => setState(() => _items.removeAt(i)),
                          background: Container(
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 16),
                            decoration: BoxDecoration(
                              color: Colors.red.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.delete_outline),
                          ),
                          child: ListTile(
                            tileColor: const Color(0xFF1B2329),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            title: Text(it.label),
                            subtitle: Text(
                              'P: ${_fmt(it.protein)}g · F: ${_fmt(it.fat)}g · C: ${_fmt(it.carbs)}g · Na: ${_fmt(it.sodium)}mg',
                              style: const TextStyle(color: Colors.white60),
                            ),
                            trailing: Text(
                              '${_fmt(it.calories)} kcal',
                              style: const TextStyle(
                                color: Color(0xFF38D996),
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 54,
              child: FilledButton.icon(
                onPressed: _openSmartAddSheet,
                icon: const Icon(Icons.search),
                label: const Text('ADD FOOD'),
              ),
            ),
            const SizedBox(height: 8),
            const Center(
              child: Text(
                'directed by khalifa',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white38,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NutrientCard extends StatelessWidget {
  final String title;
  final String value;
  final String unit;
  final IconData icon;

  const NutrientCard({
    super.key,
    required this.title,
    required this.value,
    required this.unit,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2329),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFF38D996), size: 22),
          const SizedBox(height: 10),
          Text(title, style: const TextStyle(color: Colors.white70, fontSize: 13)),
          Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          Text(unit, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}
