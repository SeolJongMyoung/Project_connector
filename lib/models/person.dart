class Person {
  final int? id;
  final String? contactId;
  final String name;
  final String? phone;
  final String? company;
  final String? position;
  final String? department;
  final String? email;

  Person({
    this.id,
    this.contactId,
    required this.name,
    this.phone,
    this.company,
    this.position,
    this.department,
    this.email,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'contact_id': contactId,
      'name': name,
      'phone': phone,
      'company': company,
      'position': position,
      'department': department,
      'email': email,
    };
  }

  factory Person.fromMap(Map<String, dynamic> map) {
    return Person(
      id: map['id'] as int?,
      contactId: map['contact_id'] as String?,
      name: map['name'] as String,
      phone: map['phone'] as String?,
      company: map['company'] as String?,
      position: map['position'] as String?,
      department: map['department'] as String?,
      email: map['email'] as String?,
    );
  }
}
