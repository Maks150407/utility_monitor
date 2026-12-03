part of 'profile_cubit.dart';

/// Стан куба профілю користувача
class ProfileState {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final String? photoUrl;
  final bool isSaving;
  final bool isDarkTheme;
  final bool notificationsEnabled;
  final bool isCloudSynced;
  final String? errorMessage;
  final bool savedSuccessfully;

  const ProfileState({
    this.uid = 'demo_user',
    required this.fullName,
    required this.email,
    required this.phone,
    this.photoUrl,
    this.isSaving = false,
    this.isDarkTheme = false,
    this.notificationsEnabled = true,
    this.isCloudSynced = false,
    this.errorMessage,
    this.savedSuccessfully = false,
  });

  ProfileState copyWith({
    String? uid,
    String? fullName,
    String? email,
    String? phone,
    String? photoUrl,
    bool? isSaving,
    bool? isDarkTheme,
    bool? notificationsEnabled,
    bool? isCloudSynced,
    String? errorMessage,
    bool? savedSuccessfully,
  }) {
    return ProfileState(
      uid: uid ?? this.uid,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      photoUrl: photoUrl ?? this.photoUrl,
      isSaving: isSaving ?? this.isSaving,
      isDarkTheme: isDarkTheme ?? this.isDarkTheme,
      notificationsEnabled: notificationsEnabled ?? this.notificationsEnabled,
      isCloudSynced: isCloudSynced ?? this.isCloudSynced,
      errorMessage: errorMessage,
      savedSuccessfully: savedSuccessfully ?? this.savedSuccessfully,
    );
  }
}
