class NutritionPer100 {
  final String key;
  final List<String> aliases;
  final double calories;
  final double protein;
  final double carbs;
  final double fat;
  final double sodium;
  final double defaultGrams;

  const NutritionPer100({
    required this.key,
    required this.aliases,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
    required this.sodium,
    this.defaultGrams = 100,
  });
}

const List<NutritionPer100> localFoods = [
  NutritionPer100(
    key: 'chicken',
    aliases: ['فراخ', 'بانيه', 'صدور فراخ', 'دجاج', 'chicken', 'chicken breast'],
    calories: 165,
    protein: 31,
    carbs: 0,
    fat: 3.6,
    sodium: 74,
  ),
  NutritionPer100(
    key: 'rice',
    aliases: ['رز', 'ارز', 'أرز', 'rice', 'cooked rice'],
    calories: 130,
    protein: 2.7,
    carbs: 28,
    fat: 0.3,
    sodium: 1,
  ),
  NutritionPer100(
    key: 'egg',
    aliases: ['بيض', 'بيضة', 'بيض مسلوق', 'egg', 'eggs'],
    calories: 143,
    protein: 12.6,
    carbs: 0.7,
    fat: 9.5,
    sodium: 142,
    defaultGrams: 55,
  ),
  NutritionPer100(
    key: 'oats',
    aliases: ['شوفان', 'oats', 'oatmeal'],
    calories: 389,
    protein: 16.9,
    carbs: 66.3,
    fat: 6.9,
    sodium: 2,
  ),
  NutritionPer100(
    key: 'peanut_butter',
    aliases: ['زبدة فول سوداني', 'فول سوداني', 'peanut butter'],
    calories: 588,
    protein: 25,
    carbs: 20,
    fat: 50,
    sodium: 450,
  ),
  NutritionPer100(
    key: 'olive_oil',
    aliases: ['زيت زيتون', 'olive oil'],
    calories: 884,
    protein: 0,
    carbs: 0,
    fat: 100,
    sodium: 2,
    defaultGrams: 14,
  ),
  NutritionPer100(
    key: 'honey',
    aliases: ['عسل', 'عسل ابيض', 'عسل نحل', 'honey'],
    calories: 304,
    protein: 0.3,
    carbs: 82.4,
    fat: 0,
    sodium: 4,
    defaultGrams: 21,
  ),
  NutritionPer100(
    key: 'tuna',
    aliases: ['تونة', 'تونه', 'tuna'],
    calories: 132,
    protein: 28,
    carbs: 0,
    fat: 1.3,
    sodium: 247,
  ),
  NutritionPer100(
    key: 'potato',
    aliases: ['بطاطس', 'بطاطا', 'potato'],
    calories: 77,
    protein: 2,
    carbs: 17,
    fat: 0.1,
    sodium: 6,
  ),
  NutritionPer100(
    key: 'pasta',
    aliases: ['مكرونة', 'مكرونه', 'pasta'],
    calories: 131,
    protein: 5,
    carbs: 25,
    fat: 1.1,
    sodium: 1,
  ),
  NutritionPer100(
    key: 'bread',
    aliases: ['عيش', 'عيش بلدي', 'توست', 'bread'],
    calories: 265,
    protein: 9,
    carbs: 49,
    fat: 3.2,
    sodium: 490,
    defaultGrams: 30,
  ),
  NutritionPer100(
    key: 'milk',
    aliases: ['لبن', 'حليب', 'milk'],
    calories: 61,
    protein: 3.2,
    carbs: 4.8,
    fat: 3.3,
    sodium: 44,
    defaultGrams: 200,
  ),
  NutritionPer100(
    key: 'yogurt',
    aliases: ['زبادي', 'يوناني', 'yogurt', 'greek yogurt'],
    calories: 59,
    protein: 10,
    carbs: 3.6,
    fat: 0.4,
    sodium: 36,
    defaultGrams: 170,
  ),
  NutritionPer100(
    key: 'cottage_cheese',
    aliases: ['جبنة قريش', 'قريش', 'cottage cheese'],
    calories: 98,
    protein: 11,
    carbs: 3.4,
    fat: 4.3,
    sodium: 364,
  ),
  NutritionPer100(
    key: 'banana',
    aliases: ['موز', 'موزة', 'banana'],
    calories: 89,
    protein: 1.1,
    carbs: 22.8,
    fat: 0.3,
    sodium: 1,
    defaultGrams: 120,
  ),
];

String normalizeArabic(String input) {
  return input
      .toLowerCase()
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .replaceAll(RegExp(r'[\u064B-\u065F]'), '');
}

class ParsedFoodInput {
  final double amount;
  final bool isCount;
  final bool isSpoon;
  final String query;

  const ParsedFoodInput({
    required this.amount,
    required this.isCount,
    required this.isSpoon,
    required this.query,
  });
}

ParsedFoodInput parseFoodInput(String raw) {
  final normalized = normalizeArabic(raw.trim());

  final spaced = normalized.replaceAllMapped(
    RegExp(r'(\d+(?:\.\d+)?)(جم|جرام|ج|g|kg|كيلو|مل|ml)'),
    (m) => '${m[1]} ${m[2]}',
  );

  final numMatch = RegExp(r'(\d+(?:\.\d+)?)').firstMatch(spaced);
  double amount = numMatch != null ? double.parse(numMatch.group(1)!) : 1;

  final isCount = RegExp(r'\b(بيض|بيضه|قطعه|piece|pieces|egg|eggs|موزه|banana)\b')
      .hasMatch(spaced);
  final isSpoon = RegExp(r'\b(معلقه|ملعقه|spoon|tbsp)\b').hasMatch(spaced);

  if (RegExp(r'\b(كيلو|kg)\b').hasMatch(spaced)) {
    amount *= 1000;
  }

  var query = spaced
      .replaceAll(RegExp(r'(\d+(?:\.\d+)?)'), ' ')
      .replaceAll(
        RegExp(
          r'\b(grams?|gram|جرام|جم|ج|g|kg|كيلو|ml|مل|pieces?|piece|قطعه|معلقه|ملعقه|tbsp|of)\b',
        ),
        ' ',
      )
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  if (query.isEmpty) query = spaced;

  return ParsedFoodInput(
    amount: amount,
    isCount: isCount,
    isSpoon: isSpoon,
    query: query,
  );
}
