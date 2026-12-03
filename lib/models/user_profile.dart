import 'package:cloud_firestore/cloud_firestore.dart';

/// Модель профілю користувача для Firebase Auth, Cloud Firestore (`users/{uid}`)
/// та локального кешування SharedPreferences.
class UserProfile {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String? photoUrl;
  final bool isDarkTheme;
  final bool notificationsEnabled;
  final DateTime? updatedAt;

  const UserProfile({
    this.uid = 'demo_user',
    required this.fullName,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.isDarkTheme = false,
    this.notificationsEnabled = true,
    this.updatedAt,
  });

  UserProfile copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? phone,
    String? photoUrl,
    bool? isDarkTheme,
    bool? notificationsEnabled,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      isDarkTheme: isDarkTheme ?? this.isDarkTheme,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'photoUrl': photoUrl,
        'isDarkTheme': isDarkTheme,
        'notificationsEnabled': notificationsEnabled,
        'updatedAt': updatedAt?.toIso8601String(),
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    DateTime? parsedUpdated;
    final rawUpdated = json['updatedAt'];
    if (rawUpdated is Timestamp) {
      parsedUpdated = rawUpdated.toDate();
    } else if (rawUpdated is String) {
      parsedUpdated = DateTime.tryParse(rawUpdated);
    }
    return UserProfile(
      uid: (json['uid'] as String?) ?? 'demo_user',
      fullName: (json['fullName'] as String?) ?? 'Користувач',
      email: (json['email'] as String?) ?? '',
      phone: (json['phone'] as String?) ?? '+380 67 123 45 67',
      photoUrl: json['photoUrl'] as String?,
      isDarkTheme: (json['isDarkTheme'] as bool?) ?? false,
      notificationsEnabled: (json['notificationsEnabled'] as bool?) ?? true,
      updatedAt: parsedUpdated,
    );
  }

  Map<String, dynamic> toFirestore() => {
        'uid': uid,
        'fullName': fullName,
        'email': email,
        'phone': phone,
        'photoUrl': photoUrl,
        'isDarkTheme': isDarkTheme,
        'notificationsEnabled': notificationsEnabled,
        'updatedAt': Timestamp.fromDate(updatedAt ?? DateTime.now()),
      };

  static UserProfile? fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final data = doc.data();
    if (data == null) return null;
    return UserProfile.fromJson({
      ...data,
      'uid': doc.id,
    });
  }

  static const defaultUser = UserProfile(
    uid: 'demo_user',
    fullName: 'Максим Меленевич',
    email: 'maks@example.com',
    phone: '+380 67 123 45 67',
    photoUrl: null,
    isDarkTheme: false,
    notificationsEnabled: true,
  );
}
