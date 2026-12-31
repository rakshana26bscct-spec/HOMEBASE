abstract final class HazardAuditStorageKeys {
  static String checklist(String room) =>
      'homebase.fall_checks.${Uri.encodeComponent(room)}';

  static String roomDetails(String room) =>
      'homebase.room_details.${Uri.encodeComponent(room)}';

  static String note(String room, String hazardId) =>
      'homebase.fall_notes.${Uri.encodeComponent(room)}.$hazardId';

  static String risk(String room, String hazardId) =>
      'homebase.fall_risk.${Uri.encodeComponent(room)}.$hazardId';

  static String photos(String room, String hazardId) =>
      'homebase.hazard_photos.${Uri.encodeComponent(room)}.$hazardId';

  static String recheckReminder(String room, String hazardId) =>
      'homebase.recheck.${Uri.encodeComponent(room)}.$hazardId';
}
