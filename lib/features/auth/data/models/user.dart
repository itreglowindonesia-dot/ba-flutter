import 'dart:convert';

import '../../../../core/utils/media_url.dart';

/// Referensi distributor ringkas yang tertanam di beberapa response.
class DistributorRef {
  final int id;
  final String name;

  const DistributorRef({required this.id, required this.name});

  factory DistributorRef.fromJson(Map<String, dynamic> json) => DistributorRef(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '-',
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name};
}

/// Detail profil kepegawaian BA.
class UserProfile {
  final String? nik;
  final String? gender;
  final String? dob;
  final String? address;
  final String? phone;
  final String? employmentStatus;
  final String? joinDate;

  const UserProfile({
    this.nik,
    this.gender,
    this.dob,
    this.address,
    this.phone,
    this.employmentStatus,
    this.joinDate,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        nik: json['nik'] as String?,
        gender: json['gender'] as String?,
        dob: json['dob'] as String?,
        address: json['address'] as String?,
        phone: json['phone'] as String?,
        employmentStatus: json['employment_status'] as String?,
        joinDate: json['join_date'] as String?,
      );

  Map<String, dynamic> toJson() => {
        'nik': nik,
        'gender': gender,
        'dob': dob,
        'address': address,
        'phone': phone,
        'employment_status': employmentStatus,
        'join_date': joinDate,
      };
}

/// User yang sedang login (role `ba`).
class User {
  final int id;
  final String name;
  final String email;
  final String role;
  final String? photoUrl;
  final String? rbsName;
  final String? kamName;
  final DistributorRef? distributor;
  final UserProfile? profile;

  const User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.photoUrl,
    this.rbsName,
    this.kamName,
    this.distributor,
    this.profile,
  });

  factory User.fromJson(Map<String, dynamic> json) => User(
        id: (json['id'] as num?)?.toInt() ?? 0,
        name: json['name'] as String? ?? '-',
        email: json['email'] as String? ?? '-',
        role: json['role'] as String? ?? 'ba',
        photoUrl: absoluteMediaUrl(json['photo_url'] as String?),
        rbsName: json['rbs_name'] as String?,
        kamName: json['kam_name'] as String? ?? json['kam'] as String?,
        distributor: json['distributor'] is Map<String, dynamic>
            ? DistributorRef.fromJson(json['distributor'] as Map<String, dynamic>)
            : null,
        profile: json['profile'] is Map<String, dynamic>
            ? UserProfile.fromJson(json['profile'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'role': role,
        'photo_url': photoUrl,
        'rbs_name': rbsName,
        'kam_name': kamName,
        'distributor': distributor?.toJson(),
        'profile': profile?.toJson(),
      };

  /// Serialisasi untuk cache di secure storage.
  String encode() => jsonEncode(toJson());

  static User decode(String source) =>
      User.fromJson(jsonDecode(source) as Map<String, dynamic>);
}
