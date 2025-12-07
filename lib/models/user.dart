import 'package:json_annotation/json_annotation.dart';

part 'user.g.dart';

@JsonSerializable()
class User {
  final String userId;
  final String username;
  final String password;
  final String name;
  final String email;
  final String role;
  final String? phoneNumber;
  final String? designation;
  final String? organization;
  final String? profileImagePath;
  final List<String> assignedSiteIds;
  final bool isActive;
  final DateTime createdAt;
  final DateTime? lastLoginAt;

  User({
    required this.userId,
    required this.username,
    required this.password,
    required this.name,
    required this.email,
    required this.role,
    this.phoneNumber,
    this.designation,
    this.organization,
    this.profileImagePath,
    this.assignedSiteIds = const [],
    this.isActive = true,
    required this.createdAt,
    this.lastLoginAt,
  });

  factory User.fromJson(Map<String, dynamic> json) => _$UserFromJson(json);
  Map<String, dynamic> toJson() => _$UserToJson(this);

  // Database conversion methods
  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'username': username,
      'password': password,
      'name': name,
      'email': email,
      'role': role,
      'phoneNumber': phoneNumber,
      'designation': designation,
      'organization': organization,
      'profileImagePath': profileImagePath,
      'assignedSiteIds': assignedSiteIds.join(','),
      'isActive': isActive ? 1 : 0,
      'createdAt': createdAt.toIso8601String(),
      'lastLoginAt': lastLoginAt?.toIso8601String(),
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      userId: map['userId'] ?? '',
      username: map['username'] ?? map['userId'] ?? '',
      password: map['password'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? 'field_officer',
      phoneNumber: map['phoneNumber'],
      designation: map['designation'],
      organization: map['organization'],
      profileImagePath: map['profileImagePath'],
      assignedSiteIds: map['assignedSiteIds'] != null
          ? (map['assignedSiteIds'] as String).split(',').where((e) => e.isNotEmpty).toList()
          : [],
      isActive: (map['isActive'] ?? 1) == 1,
      createdAt: map['createdAt'] != null 
          ? DateTime.tryParse(map['createdAt']) ?? DateTime.now()
          : DateTime.now(),
      lastLoginAt: map['lastLoginAt'] != null 
          ? DateTime.tryParse(map['lastLoginAt'])
          : null,
    );
  }

  // PostgreSQL Row conversion  
  factory User.fromPostgreSQLRow(List<dynamic> row) {
    return User(
      userId: row[0] as String,
      username: row[1] as String,
      password: row[2] as String,
      name: row[3] as String,
      email: row[4] as String,
      role: row[5] as String,
      phoneNumber: row[6] as String?,
      designation: row[7] as String?,
      organization: row[8] as String?,
      profileImagePath: row[9] as String?,
      assignedSiteIds: row[10] != null
          ? (row[10] as String).split(',').where((e) => e.isNotEmpty).toList()
          : [],
      isActive: row[11] as bool,
      createdAt: row[12] as DateTime,
      lastLoginAt: row[13] as DateTime?,
    );
  }
}