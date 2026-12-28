class Project {
  const Project({
    required this.id,
    required this.code,
    required this.name,
    required this.description,
    required this.location,
    required this.startDate,
    required this.endDate,
    required this.isActive,
  });

  factory Project.fromJson(Map<String, dynamic> json) => Project(
    id: json['id'] as String,
    code: json['code'] as String,
    name: json['name'] as String,
    description: json['description'] as String?,
    location: json['location'] as String?,
    startDate: _date(json['start_date']),
    endDate: _date(json['end_date']),
    isActive: json['is_active'] as bool,
  );

  static DateTime? _date(Object? value) =>
      value == null ? null : DateTime.parse(value as String);

  final String id;
  final String code;
  final String name;
  final String? description;
  final String? location;
  final DateTime? startDate;
  final DateTime? endDate;
  final bool isActive;
}

class ProjectMember {
  const ProjectMember({
    required this.fullName,
    required this.email,
    required this.jobTitle,
  });

  factory ProjectMember.fromJson(Map<String, dynamic> json) => ProjectMember(
    fullName: json['full_name'] as String,
    email: json['email'] as String,
    jobTitle: json['job_title'] as String?,
  );

  final String fullName;
  final String email;
  final String? jobTitle;
}
