abstract final class HomeRoom {
  static const bedroom = 'Bedroom';
  static const bathroom = 'Bathroom';
  static const kitchen = 'Kitchen';
  static const stairs = 'Stairs';
  static const livingRooms = 'Living Rooms';
  static const generalCategory = 'General';

  static const defaultNames = [
    bedroom,
    bathroom,
    kitchen,
    stairs,
    livingRooms,
  ];

  static String canonicalize(String name) {
    final trimmed = name.trim();
    final normalized = trimmed.toLowerCase();
    if (normalized == 'living room' || normalized == 'living rooms') {
      return livingRooms;
    }
    return trimmed;
  }

  static bool containsName(Iterable<String> names, String candidate) {
    final normalizedCandidate = canonicalize(candidate).toLowerCase();
    return names.any(
      (name) => canonicalize(name).toLowerCase() == normalizedCandidate,
    );
  }

  static List<String> normalizeCustomNames(Iterable<String> names) {
    final reservedNames = [generalCategory, ...defaultNames];
    final normalized = <String>[];
    for (final name in names) {
      final room = canonicalize(name);
      if (room.isEmpty ||
          containsName(reservedNames, room) ||
          containsName(normalized, room)) {
        continue;
      }
      normalized.add(room);
    }
    return normalized;
  }
}
