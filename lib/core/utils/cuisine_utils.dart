class CuisineUtils {
  CuisineUtils._();

  static String canonicalize(String? value, {String fallback = 'Unknown'}) {
    final resolved = _canonicalizeMaybe(value);
    return resolved ?? fallback;
  }

  static String? resolve(String? cuisineTag, String? category) {
    final fromCuisine = _canonicalizeMaybe(cuisineTag);
    if (fromCuisine != null) return fromCuisine;
    return _canonicalizeMaybe(category);
  }

  static String? _canonicalizeMaybe(String? value) {
    if (value == null) return null;
    final normalized = _normalize(value);
    if (normalized.isEmpty || normalized == 'unknown' || normalized == 'n/a') {
      return null;
    }

    final parts = normalized.split(RegExp('[;,/]+'));
    for (final part in parts) {
      final trimmed = part.trim();
      if (trimmed.isEmpty) continue;
      for (final entry in _keywordMap.entries) {
        if (trimmed.contains(entry.key)) {
          return entry.value;
        }
      }
    }

    return _toTitleCase(parts.first.trim());
  }

  static String _normalize(String value) => value
        .toLowerCase()
        .replaceAll('_', ' ')
        .replaceAll('-', ' ')
        .replaceAll(RegExp(r'\\s+'), ' ')
        .trim();

  static String _toTitleCase(String value) {
    if (value.isEmpty) return value;
    return value
        .split(' ')
        .map((word) {
          if (word.isEmpty) return word;
          final first = word.substring(0, 1).toUpperCase();
          final rest = word.length > 1 ? word.substring(1) : '';
          return '$first$rest';
        })
        .join(' ');
  }

  static const Map<String, String> _keywordMap = {
    'filipino': 'Filipino',
    'pinoy': 'Filipino',
    'turo': 'Filipino',
    'karinderya': 'Filipino',
    'lutong bahay': 'Filipino',
    'korean': 'Korean',
    'samgyup': 'Korean',
    'japanese': 'Japanese',
    'ramen': 'Japanese',
    'sushi': 'Japanese',
    'chinese': 'Chinese',
    'noodles': 'Noodles',
    'mami': 'Noodles',
    'pancit': 'Noodles',
    'pizza': 'Pizza',
    'burger': 'Burger',
    'bbq': 'Grill',
    'grill': 'Grill',
    'barbecue': 'Grill',
    'chicken': 'Chicken',
    'seafood': 'Seafood',
    'cafe': 'Cafe',
    'coffee': 'Cafe',
    'bakery': 'Bakery',
    'bread': 'Bakery',
    'pandesal': 'Bakery',
    'dessert': 'Desserts',
    'ice cream': 'Desserts',
    'milktea': 'Desserts',
    'milk tea': 'Desserts',
    'fast food': 'Fast Food',
    'fastfood': 'Fast Food',
    'street food': 'Street Food',
    'streetfood': 'Street Food',
  };
}
