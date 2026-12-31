import 'home_room.dart';

enum HazardRiskLevel {
  low('Low'),
  medium('Medium'),
  high('High');

  const HazardRiskLevel(this.label);

  final String label;
}

class FallHazardCheck {
  const FallHazardCheck(this.id, this.label);

  final String id;
  final String label;
}

abstract final class FallHazardChecks {
  static const _common = [
    FallHazardCheck(
      'clear_path',
      'Walkways are clear of clutter and obstacles.',
    ),
    FallHazardCheck(
      'secure_rugs',
      'Rugs and mats are secure and lie flat.',
    ),
    FallHazardCheck('clear_cords', 'Cords are kept away from walking paths.'),
    FallHazardCheck('good_lighting', 'Lighting is adequate along the walking path.'),
    FallHazardCheck('dry_floor', 'Floors are dry and even.'),
  ];

  static const _bedroom = [
    FallHazardCheck(
      'bedside_light',
      'A bedside light is within easy reach.',
    ),
    FallHazardCheck(
      'bedside_items',
      'Frequently used items are within easy reach from the bed.',
    ),
  ];

  static const _bathroom = [
    FallHazardCheck(
      'bath_mat',
      'Bath and shower mats have a secure, non-slip backing.',
    ),
    FallHazardCheck(
      'bathroom_grab_bars',
      'Grab bars feel secure, if installed.',
    ),
    FallHazardCheck(
      'bathroom_items',
      'Towels and toiletries are within easy reach.',
    ),
  ];

  static const _kitchen = [
    FallHazardCheck(
      'kitchen_spills',
      'Spills are wiped up promptly.',
    ),
    FallHazardCheck(
      'kitchen_storage',
      'Frequently used items are stored within easy reach.',
    ),
    FallHazardCheck(
      'kitchen_reaching',
      'Chairs and counters are not used to reach high shelves.',
    ),
  ];

  static const _stairs = [
    FallHazardCheck(
      'stair_handrail',
      'Handrails are secure and easy to grip.',
    ),
    FallHazardCheck(
      'stair_steps',
      'Steps are clear, dry, and in good repair.',
    ),
    FallHazardCheck(
      'stair_lighting',
      'Lighting works at the top and bottom of the stairs.',
    ),
    FallHazardCheck(
      'stair_edges',
      'Step edges are easy to see.',
    ),
  ];

  static const _livingRooms = [
    FallHazardCheck(
      'living_paths',
      'Furniture leaves a clear path through the room.',
    ),
    FallHazardCheck(
      'living_furniture',
      'Furniture is stable and does not wobble.',
    ),
  ];

  static List<FallHazardCheck> forRoom(String room) {
    final specific = switch (HomeRoom.canonicalize(room)) {
      HomeRoom.bedroom => _bedroom,
      HomeRoom.bathroom => _bathroom,
      HomeRoom.kitchen => _kitchen,
      HomeRoom.stairs => _stairs,
      HomeRoom.livingRooms => _livingRooms,
      _ => const <FallHazardCheck>[],
    };
    return [..._common, ...specific];
  }
}
