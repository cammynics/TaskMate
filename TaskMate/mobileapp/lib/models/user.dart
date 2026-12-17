class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.username,
    required this.email,
    this.createdAt,
  });

  final int id;
  final String fullName;
  final String username;
  final String email;
  final DateTime? createdAt;

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['user_id'] is int
            ? json['user_id'] as int
            : int.tryParse('${json['user_id']}') ?? 0,
        fullName: json['fullname']?.toString() ?? '',
        username: json['username']?.toString() ?? '',
        email: json['email']?.toString() ?? '',
        createdAt: json['created_at'] == null
            ? null
            : DateTime.tryParse(json['created_at'].toString()),
      );
}
