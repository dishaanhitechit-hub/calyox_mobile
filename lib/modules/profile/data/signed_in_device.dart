/// A place where the person is signed in, from `/api/auth/sessions`.
class SignedInDevice {
  const SignedInDevice({
    required this.id,
    required this.client,
    required this.userAgent,
    required this.ipAddress,
    required this.lastUsed,
    required this.isCurrent,
  });

  factory SignedInDevice.fromJson(Map<String, dynamic> json) => SignedInDevice(
    id: json['id'] as String,
    client: json['client'] as String,
    userAgent: json['user_agent'] as String? ?? '',
    ipAddress: json['ip_address'] as String?,
    lastUsed: DateTime.parse(json['refreshed_at'] as String),
    isCurrent: json['is_current'] as bool,
  );

  final String id;
  final String client;
  final String userAgent;
  final String? ipAddress;
  final DateTime lastUsed;
  final bool isCurrent;

  bool get isPhone => client == 'mobile';

  /// For example "Clayox app on Android" or "Chrome on Windows".
  String get name {
    final system = _find(const {
      'Android': 'Android',
      'iPhone': 'iPhone',
      'iPad': 'iPad',
      'iOS': 'iPhone or iPad',
      'Windows': 'Windows',
      'Mac OS': 'Mac',
      'Linux': 'Linux',
    });
    final app = isPhone
        ? 'Clayox app'
        // Edge and Chrome also call themselves Safari, so the order matters.
        : _find(const {
                'Edg': 'Edge',
                'Firefox': 'Firefox',
                'Chrome': 'Chrome',
                'Safari': 'Safari',
              }) ??
              'Web browser';
    return system == null ? app : '$app on $system';
  }

  String? _find(Map<String, String> names) => names.entries
      .where((entry) => userAgent.contains(entry.key))
      .firstOrNull
      ?.value;
}
