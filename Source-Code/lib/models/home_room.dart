abstract final class HomeRoom {
  static const bedroom = 'Bedroom';
  static const bathroom = 'Bathroom';
  static const kitchen = 'Kitchen';
  static const stairs = 'Stairs';
  static const livingRooms = 'Living Rooms';

  static const defaultNames = [
    bedroom,
    bathroom,
    kitchen,
    stairs,
    livingRooms,
  ];

  static String canonicalize(String name) =>
      name == 'Living room' ? livingRooms : name;
}
