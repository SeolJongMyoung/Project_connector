class ProjectMember {
  final int? id;
  final int projectId;
  final int personId;
  final String? role;
  final String? field;

  ProjectMember({
    this.id,
    required this.projectId,
    required this.personId,
    this.role,
    this.field,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'project_id': projectId,
      'person_id': personId,
      'role': role,
      'field': field,
    };
  }

  factory ProjectMember.fromMap(Map<String, dynamic> map) {
    return ProjectMember(
      id: map['id'] as int?,
      projectId: map['project_id'] as int,
      personId: map['person_id'] as int,
      role: map['role'] as String?,
      field: map['field'] as String?,
    );
  }
}
