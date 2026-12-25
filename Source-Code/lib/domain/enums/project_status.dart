enum ProjectStatus {
  planned('Planned'),
  active('Active'),
  onHold('On Hold'),
  completed('Completed');

  const ProjectStatus(this.label);
  final String label;

  static ProjectStatus fromName(String value) {
    return ProjectStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => ProjectStatus.planned,
    );
  }
}
