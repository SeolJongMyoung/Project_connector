class Project {
  final int? id;
  final String title;
  final String? client;
  final String? startDate;
  final bool isActive;

  Project({
    this.id,
    required this.title,
    this.client,
    this.startDate,
    this.isActive = true,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'title': title,
      'client': client,
      'start_date': startDate,
      'is_active': isActive ? 1 : 0,
    };
  }

  factory Project.fromMap(Map<String, dynamic> map) {
    return Project(
      id: map['id'] as int?,
      title: map['title'] as String,
      client: map['client'] as String?,
      startDate: map['start_date'] as String?,
      isActive: (map['is_active'] as int) == 1,
    );
  }
}
