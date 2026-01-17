Map<String, double> calculatePercentages(
  List<Map<String, dynamic>> data,
  String key,
) {
  final Map<String, int> counts = {};

  for (final item in data) {
    final value = item[key];
    if (value == null) continue;

    counts[value] = (counts[value] ?? 0) + 1;
  }

  final total = data.length;
  if (total == 0) return {};

  return counts.map((k, v) => MapEntry(k, v / total));
}

MapEntry<String, double>? dominantEntry(Map<String, double> stats) {
  if (stats.isEmpty) return null;
  return stats.entries.reduce(
    (a, b) => a.value > b.value ? a : b,
  );
}