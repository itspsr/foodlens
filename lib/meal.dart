typedef Json = Map<String, dynamic>;
const fields = ['calories', 'protein', 'carbs', 'fat'];
double amount(Json item, String key) => item[key] * item['grams'] / 100;
double total(List<Json> items, String key) =>
    items.fold<double>(0, (s, i) => s + amount(i, key));
String summary(List<Json> items) => [
  for (final key in fields)
    '${total(items, key).toStringAsFixed(1)} ${key == "calories" ? "kcal" : "g $key"}',
].join('  ·  ');
