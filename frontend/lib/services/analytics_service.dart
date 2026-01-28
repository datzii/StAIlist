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

Map<String, double> topEightWithOther(Map<String, double> stats) {
  if (stats.length <= 8) return stats;

  final sorted = stats.entries.toList()
    ..sort((a, b) => b.value.compareTo(a.value));

  final topEight = sorted.take(8);
  final rest = sorted.skip(8);

  double otherTotal = rest.fold(0, (sum, e) => sum + e.value);

  return {
    for (final e in topEight) e.key: e.value,
    if (otherTotal > 0) 'Other': otherTotal,
  };
}
