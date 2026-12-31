import 'home_room.dart';

enum HazardRiskLevel {
  low('Low'),
  medium('Medium'),
  high('High');

  const HazardRiskLevel(this.label);

  final String label;
}

class FallHazardCheck {
  const FallHazardCheck(this.id, this.label, this.solution);

  final String id;
  final String label;
  final String solution;
}

abstract final class FallHazardChecks {
  static const _common = [
    FallHazardCheck(
      'clear_path',
      'Walkways are clear of clutter and obstacles.',
      'Remove loose items and rearrange furniture to keep a clear walking route. '
          'Keep frequently used belongings within easy reach.',
    ),
    FallHazardCheck(
      'secure_rugs',
      'Rugs and mats are secure and lie flat.',
      'Remove loose rugs or secure them with non-slip backing or floor-safe '
          'tape. Replace rugs that are worn or curled.',
    ),
    FallHazardCheck(
      'clear_cords',
      'Cords are kept away from walking paths.',
      'Route cords along walls, use cord covers, or move devices so cables '
          'do not cross walking paths.',
    ),
    FallHazardCheck(
      'good_lighting',
      'Lighting is adequate along the walking path.',
      'Use brighter bulbs where appropriate and add night-lights. Keep '
          'switches easy to reach at room entrances.',
    ),
    FallHazardCheck(
      'dry_floor',
      'Floors are dry and even.',
      'Wipe up spills promptly, use non-slip mats in wet areas, and repair or '
          'clearly mark uneven floor transitions.',
    ),
  ];

  static const _bedroom = [
    FallHazardCheck(
      'bedside_light',
      'A bedside light is within easy reach.',
      'Place a lamp or reachable light switch beside the bed, and light the '
          'route to the bathroom.',
    ),
    FallHazardCheck(
      'bedside_items',
      'Frequently used items are within easy reach from the bed.',
      'Use a stable bedside table and keep frequently used items on it, '
          'within easy reach.',
    ),
  ];

  static const _bathroom = [
    FallHazardCheck(
      'bath_mat',
      'Bath and shower mats have a secure, non-slip backing.',
      'Use a mat with secure non-slip backing, replace it if worn, and keep '
          'the surrounding floor dry.',
    ),
    FallHazardCheck(
      'bathroom_grab_bars',
      'Grab bars feel secure, if installed.',
      'Have grab bars professionally installed and checked. Do not rely on '
          'towel rails or suction accessories for support.',
    ),
    FallHazardCheck(
      'bathroom_items',
      'Towels and toiletries are within easy reach.',
      'Move toiletries and towels to easy-to-reach shelves or use a shower '
          'caddy at a convenient height.',
    ),
  ];

  static const _kitchen = [
    FallHazardCheck(
      'kitchen_spills',
      'Spills are wiped up promptly.',
      'Wipe spills as soon as possible and dry the area. Keep a cloth or mop '
          'easy to access.',
    ),
    FallHazardCheck(
      'kitchen_storage',
      'Frequently used items are stored within easy reach.',
      'Store frequently used items between waist and shoulder height, and '
          'place heavy items on lower shelves.',
    ),
    FallHazardCheck(
      'kitchen_reaching',
      'Chairs and counters are not used to reach high shelves.',
      'Move often-used items to reachable shelves. Avoid climbing on chairs '
          'or counters; ask for help with high storage.',
    ),
  ];

  static const _stairs = [
    FallHazardCheck(
      'stair_handrail',
      'Handrails are secure and easy to grip.',
      'Have loose handrails repaired by a qualified professional, and use '
          'available handrails when using the stairs.',
    ),
    FallHazardCheck(
      'stair_steps',
      'Steps are clear, dry, and in good repair.',
      'Remove objects promptly, dry wet steps, and have damaged treads or '
          'flooring repaired before using the stairs.',
    ),
    FallHazardCheck(
      'stair_lighting',
      'Lighting works at the top and bottom of the stairs.',
      'Provide lighting at both landings with switches reachable from the '
          'top and bottom; consider motion-activated lights.',
    ),
    FallHazardCheck(
      'stair_edges',
      'Step edges are easy to see.',
      'Use consistent, non-slip contrast marking on step edges, and repair '
          'damaged treads.',
    ),
  ];

  static const _livingRooms = [
    FallHazardCheck(
      'living_paths',
      'Furniture leaves a clear path through the room.',
      'Rearrange furniture to make a clear, predictable route and move small '
          'tables away from walking paths.',
    ),
    FallHazardCheck(
      'living_furniture',
      'Furniture is stable and does not wobble.',
      'Tighten or repair loose furniture, replace unstable pieces, and avoid '
          'using movable furniture for balance.',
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
