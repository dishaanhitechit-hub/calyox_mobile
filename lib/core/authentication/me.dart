/// A company, as remembered between app starts.
class CompanyRef {
  const CompanyRef({required this.id, required this.code, required this.name});

  factory CompanyRef.fromJson(Map<String, dynamic> json) => CompanyRef(
    id: json['id'] as String,
    code: json['code'] as String,
    name: json['name'] as String,
  );

  final String id;
  final String code;
  final String name;

  Map<String, dynamic> toJson() => {'id': id, 'code': code, 'name': name};
}

class ProjectRef {
  const ProjectRef({required this.id, required this.code, required this.name});

  factory ProjectRef.fromJson(Map<String, dynamic> json) => ProjectRef(
    id: json['id'] as String,
    code: json['code'] as String,
    name: json['name'] as String,
  );

  final String id;
  final String code;
  final String name;
}

/// A company the person belongs to, with their own projects in it.
class Membership {
  const Membership({
    required this.company,
    required this.isCompanyAdmin,
    required this.projects,
  });

  factory Membership.fromJson(Map<String, dynamic> json) => Membership(
    company: CompanyRef.fromJson(json),
    isCompanyAdmin: json['is_company_admin'] as bool,
    projects: [
      for (final item in json['projects'] as List)
        ProjectRef.fromJson(item as Map<String, dynamic>),
    ],
  );

  final CompanyRef company;
  final bool isCompanyAdmin;
  final List<ProjectRef> projects;
}

/// The signed-in person, from `/api/auth/me`.
class Me {
  const Me({
    required this.id,
    required this.email,
    required this.fullName,
    required this.phone,
    required this.isSuperAdmin,
    required this.memberships,
  });

  factory Me.fromJson(Map<String, dynamic> json) => Me(
    id: json['id'] as String,
    email: json['email'] as String,
    fullName: json['full_name'] as String,
    phone: json['phone'] as String?,
    isSuperAdmin: json['is_super_admin'] as bool,
    memberships: [
      for (final item in json['companies'] as List)
        Membership.fromJson(item as Map<String, dynamic>),
    ],
  );

  final String id;
  final String email;
  final String fullName;
  final String? phone;
  final bool isSuperAdmin;
  final List<Membership> memberships;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  /// A Super Admin may open every company, even without being a member.
  bool get canSwitchCompany => isSuperAdmin || memberships.length > 1;

  Membership? membershipIn(String? companyId) =>
      memberships.where((item) => item.company.id == companyId).firstOrNull;
}
