enum HomeRole {
  myHome(
    'My Home',
    'Keep your own home tasks in one simple place.',
  ),
  agingParent(
    'Aging Parent',
    'Stay on top of tasks for a parent you support.',
  ),
  client(
    'Client',
    'Organize home-care tasks for a client.',
  );

  const HomeRole(this.label, this.description);

  final String label;
  final String description;

  static HomeRole? fromStorage(String? value) {
    for (final role in values) {
      if (role.name == value) return role;
    }
    return null;
  }
}
