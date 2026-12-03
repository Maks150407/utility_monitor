import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../bloc/media_upload/media_upload_cubit.dart';
import '../../bloc/profile/profile_cubit.dart';
import '../../core/config/app_config.dart';
import '../../core/config/cloud_config.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_styles.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/cached_media_image.dart';
import '../../core/widgets/custom_text_field.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/secondary_button.dart';
import '../../repositories/auth_repository.dart';
import '../../services/analytics_service.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatefulWidget {
  final VoidCallback? onLogout;

  const ProfileScreen({
    super.key,
    this.onLogout,
  });

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileFormKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;

  static const List<String> _presetAvatars = [
    'https://images.unsplash.com/photo-1534528741775-53994a69daeb?auto=format&fit=crop&w=250&q=80',
    'https://images.unsplash.com/photo-1507003211169-0a1dd7228f2d?auto=format&fit=crop&w=250&q=80',
    'https://images.unsplash.com/photo-1494790108377-be9c29b29330?auto=format&fit=crop&w=250&q=80',
    'https://images.unsplash.com/photo-1500648767791-00dcc994a43e?auto=format&fit=crop&w=250&q=80',
  ];

  @override
  void initState() {
    super.initState();
    AnalyticsService.instance.logScreenView(screenName: 'ProfileScreen');
    final state = context.read<ProfileCubit>().state;
    _nameController = TextEditingController(text: state.fullName);
    _phoneController = TextEditingController(text: state.phone);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<ProfileCubit>().loadProfile();
      context.read<MediaUploadCubit>().loadHistory();

      final dialog = Uri.base.queryParameters['dialog'];
      if (dialog == 'avatar') {
        _showAvatarPickerDialog();
      } else if (dialog == 'password') {
        _showChangePasswordDialog();
      }
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _saveProfile() {
    if (!_profileFormKey.currentState!.validate()) return;
    context.read<ProfileCubit>().updateProfile(
          fullName: _nameController.text.trim(),
          phone: _phoneController.text.trim(),
        );
  }

  Future<void> _uploadAvatarFile() async {
    final file = await FilePicker.pickFile(
      type: FileType.image,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    if (!mounted) return;

    final ext = (file.extension ?? 'jpg').toLowerCase();
    final mime = ext == 'png'
        ? 'image/png'
        : (ext == 'webp' ? 'image/webp' : 'image/jpeg');

    final attachment = await context.read<MediaUploadCubit>().uploadFile(
          category: 'avatars',
          fileName: file.name,
          bytes: bytes,
          contentType: mime,
        );

    if (attachment != null && mounted) {
      await context.read<ProfileCubit>().updateAvatar(attachment.url);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              attachment.isCloudStored
                  ? 'Фото завантажено у Supabase Storage і збережено в Firestore!'
                  : 'Фото збережено локально (налаштуйте Supabase для хмарного URL).',
            ),
            backgroundColor: AppColors.primary,
          ),
        );
      }
    }
  }

  void _showSupabaseConfigDialog() {
    final urlCtrl = TextEditingController(text: CloudConfig.supabaseUrl);
    final keyCtrl = TextEditingController(text: CloudConfig.supabaseAnonKey);
    final bucketCtrl = TextEditingController(text: CloudConfig.storageBucket);
    final cfgFormKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: AppStyles.radiusXl),
        title: const Row(
          children: [
            Icon(Icons.cloud_sync_outlined, color: AppColors.primary),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Налаштування Supabase Storage',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: SingleChildScrollView(
            child: Form(
              key: cfgFormKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Скопіюйте Project URL та Anon Key з Project Settings -> API у вашому проєкті Supabase:',
                    style:
                        TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: urlCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Project URL',
                      hintText: 'https://xxxxxxxx.supabase.co',
                      border: OutlineInputBorder(),
                    ),
                    validator: Validators.httpsUrl,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: keyCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Anon / Publishable Key',
                      hintText: 'eyJhbGciOi...',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        Validators.required(v, fieldName: 'Anon Key'),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: bucketCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Назва Public Bucket',
                      hintText: 'utility-media',
                      border: OutlineInputBorder(),
                    ),
                    validator: (v) =>
                        Validators.required(v, fieldName: 'Назва bucket'),
                  ),
                ],
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Скасувати'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () async {
              if (!cfgFormKey.currentState!.validate()) return;
              await context.read<ProfileCubit>().saveSupabaseConfig(
                    url: urlCtrl.text.trim(),
                    anonKey: keyCtrl.text.trim(),
                    bucket: bucketCtrl.text.trim(),
                  );
              if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
              if (mounted) {
                setState(() {});
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Параметри Supabase Storage збережено!'),
                    backgroundColor: AppColors.primary,
                  ),
                );
              }
            },
            child: const Text('Зберегти'),
          ),
        ],
      ),
    );
  }

  void _showAvatarPickerDialog() {
    final profileState = context.read<ProfileCubit>().state;
    String? selectedUrl = profileState.photoUrl;
    final customUrlController =
        TextEditingController(text: profileState.photoUrl ?? '');
    final avatarFormKey = GlobalKey<FormState>();

    showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: AppStyles.radiusXl),
              title: const Row(
                children: [
                  Icon(Icons.photo_library, color: AppColors.primary),
                  SizedBox(width: 8),
                  Text('Вибір фото профілю',
                      style:
                          TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                ],
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: SingleChildScrollView(
                  child: Form(
                    key: avatarFormKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.accent,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: () async {
                              Navigator.of(dialogContext).pop();
                              await _uploadAvatarFile();
                            },
                            icon: const Icon(Icons.upload_file),
                            label: const Text(
                              'Завантажити файл у Supabase Storage',
                              style: TextStyle(fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(),
                        const SizedBox(height: 10),
                        const Text(
                          'Або оберіть готовий аватар:',
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textPrimary),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: _presetAvatars.map((url) {
                            final isSelected = selectedUrl == url;
                            return GestureDetector(
                              onTap: () {
                                setDialogState(() {
                                  selectedUrl = url;
                                  customUrlController.text = url;
                                });
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.primary
                                        : Colors.transparent,
                                    width: 3.0,
                                  ),
                                ),
                                child: CircleAvatar(
                                  radius: 26,
                                  backgroundImage: NetworkImage(url),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: customUrlController,
                          decoration: InputDecoration(
                            labelText: 'Власне HTTPS-посилання',
                            hintText: 'https://example.com/avatar.jpg',
                            prefixIcon: const Icon(Icons.link, size: 20),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(12)),
                          ),
                          validator: Validators.httpsUrl,
                          onChanged: (val) {
                            setDialogState(() {
                              selectedUrl = val.trim();
                            });
                          },
                        ),
                        if (selectedUrl != null &&
                            selectedUrl!.startsWith('https://')) ...[
                          const SizedBox(height: 12),
                          Center(
                            child: ClipOval(
                              child: CachedMediaImage(
                                imageUrl: selectedUrl!,
                                width: 68,
                                height: 68,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  child: const Text('Скасувати',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () async {
                    if (customUrlController.text.trim().isNotEmpty &&
                        !avatarFormKey.currentState!.validate()) {
                      return;
                    }
                    final finalUrl = selectedUrl?.trim();
                    if (finalUrl != null && finalUrl.isNotEmpty) {
                      await context.read<ProfileCubit>().updateAvatar(finalUrl);
                    }
                    if (dialogContext.mounted) {
                      Navigator.of(dialogContext).pop();
                    }
                  },
                  child: const Text('Зберегти аватар'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showChangePasswordDialog() {
    final passwordFormKey = GlobalKey<FormState>();
    final currentPasswordController = TextEditingController();
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool isChanging = false;
    String? dialogError;

    showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: AppStyles.radiusXl),
              title: const Text(
                'Зміна пароля',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              content: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: SingleChildScrollView(
                  child: Form(
                    key: passwordFormKey,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (dialogError != null) ...[
                          Container(
                            padding: const EdgeInsets.all(8.0),
                            margin: const EdgeInsets.only(bottom: 12.0),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFEE2E2),
                              borderRadius: BorderRadius.circular(8.0),
                            ),
                            child: Text(
                              dialogError!,
                              style: const TextStyle(
                                  fontSize: 12, color: AppColors.error),
                            ),
                          ),
                        ],
                        CustomTextField(
                          label: 'Поточний пароль',
                          controller: currentPasswordController,
                          prefixIcon: Icons.lock_outline,
                          isPassword: true,
                          validator: (val) => Validators.required(val,
                              fieldName: 'Поточний пароль'),
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Новий пароль',
                          controller: newPasswordController,
                          prefixIcon: Icons.lock_reset,
                          isPassword: true,
                          validator: (val) {
                            final baseCheck = Validators.password(val);
                            if (baseCheck != null) return baseCheck;
                            if (val == currentPasswordController.text) {
                              return 'Новий пароль повинен відрізнятися від старого';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 12),
                        CustomTextField(
                          label: 'Підтвердження нового пароля',
                          controller: confirmPasswordController,
                          prefixIcon: Icons.lock_reset,
                          isPassword: true,
                          validator: (val) => Validators.confirmPassword(
                            val,
                            newPasswordController.text,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed:
                      isChanging ? null : () => Navigator.of(context).pop(),
                  child: const Text('Скасувати',
                      style: TextStyle(color: AppColors.textSecondary)),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isChanging
                      ? null
                      : () async {
                          if (!passwordFormKey.currentState!.validate()) {
                            return;
                          }
                          setDialogState(() {
                            isChanging = true;
                            dialogError = null;
                          });

                          try {
                            await AuthRepository.instance.updatePassword(
                              currentPassword: currentPasswordController.text,
                              newPassword: newPasswordController.text,
                            );
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Пароль успішно змінено!'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          } catch (e) {
                            setDialogState(() {
                              isChanging = false;
                              dialogError =
                                  e.toString().replaceFirst('Exception: ', '');
                            });
                          }
                        },
                  child: isChanging
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text('Зберегти пароль'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _handleLogout() {
    showDialog<void>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: AppStyles.radiusXl),
          title: const Text('Вихід з акаунта'),
          content:
              const Text('Ви дійсно бажаєте вийти зі свого облікового запису?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Скасувати'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.error,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogCtx).pop();
                if (widget.onLogout != null) {
                  widget.onLogout!();
                } else {
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute<void>(
                      builder: (_) => const LoginScreen(),
                    ),
                    (route) => false,
                  );
                }
              },
              child: const Text('Вийти'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listener: (context, state) {
        if (_nameController.text != state.fullName) {
          _nameController.text = state.fullName;
        }
        if (_phoneController.text != state.phone) {
          _phoneController.text = state.phone;
        }
        if (state.savedSuccessfully) {
          context.read<ProfileCubit>().resetSavedFlag();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Зміни профілю збережено!'),
              backgroundColor: AppColors.primary,
            ),
          );
        } else if (state.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(state.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, profileState) {
        final photoUrl = profileState.photoUrl;

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 28.0),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Form(
                key: _profileFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // Аватар з кнопкою завантаження
                    Stack(
                      alignment: Alignment.bottomRight,
                      children: [
                        Container(
                          width: 96,
                          height: 96,
                          decoration: const BoxDecoration(
                            color: Color(0xFFD8EFEA),
                            shape: BoxShape.circle,
                          ),
                          child: ClipOval(
                            child: (photoUrl != null && photoUrl.isNotEmpty)
                                ? CachedMediaImage(
                                    imageUrl: photoUrl,
                                    width: 96,
                                    height: 96,
                                    fallback: const Center(
                                      child: Icon(Icons.person,
                                          color: AppColors.primary, size: 52),
                                    ),
                                  )
                                : const Center(
                                    child: Icon(Icons.person,
                                        color: AppColors.primary, size: 52),
                                  ),
                          ),
                        ),
                        InkWell(
                          onTap: _showAvatarPickerDialog,
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            width: 32,
                            height: 32,
                            decoration: const BoxDecoration(
                              color: AppColors.accent,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black26,
                                  blurRadius: 4,
                                  offset: Offset(0, 2),
                                ),
                              ],
                            ),
                            child: const Icon(
                              Icons.camera_alt,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Text(
                      profileState.fullName,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      profileState.email,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    CustomTextField(
                      label: 'Ім\'я та прізвище',
                      controller: _nameController,
                      prefixIcon: Icons.person_outline,
                      validator: Validators.name,
                    ),
                    const SizedBox(height: 16),

                    CustomTextField(
                      label: 'Телефон',
                      controller: _phoneController,
                      prefixIcon: Icons.phone_outlined,
                      keyboardType: TextInputType.phone,
                      validator: Validators.phone,
                    ),
                    const SizedBox(height: 20),

                    PrimaryButton(
                      text: 'Зберегти зміни',
                      isLoading: profileState.isSaving,
                      onPressed: _saveProfile,
                    ),
                    const SizedBox(height: 28),

                    // Налаштування застосунку (ProfileCubit)
                    _buildSettingsCard(profileState),
                    const SizedBox(height: 20),

                    // Хмарне сховище та медіа (Supabase Storage + Firestore subcollection)
                    _buildCloudMediaCard(profileState),
                    const SizedBox(height: 20),

                    // Середовище виконання та конфігурація (ЛР №7)
                    _buildEnvironmentCard(),
                    const SizedBox(height: 24),

                    // Безпека
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Безпека акаунта',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          SecondaryButton(
                            text: 'Змінити пароль',
                            icon: Icons.key_outlined,
                            onPressed: _showChangePasswordDialog,
                          ),
                          const SizedBox(height: 12),
                          SecondaryButton(
                            text: 'Вийти з акаунта',
                            borderColor: AppColors.error,
                            textColor: AppColors.error,
                            icon: Icons.logout,
                            onPressed: _handleLogout,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSettingsCard(ProfileState profileState) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppStyles.radiusXl,
        border: Border.all(color: AppColors.border, width: 1.2),
        boxShadow: AppStyles.softShadow,
      ),
      child: Column(
        children: [
          SwitchListTile(
            title: const Text(
              'Темна тема',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
            ),
            subtitle: const Text(
              'Зберігається у Firestore та SharedPreferences',
              style: TextStyle(fontSize: 12),
            ),
            secondary: const Icon(Icons.dark_mode_outlined,
                color: AppColors.primary),
            activeThumbColor: AppColors.primary,
            value: profileState.isDarkTheme,
            onChanged: (_) => context.read<ProfileCubit>().toggleTheme(),
          ),
          const Divider(height: 1, color: AppColors.divider),
          SwitchListTile(
            title: const Text(
              'Нагадування про подачу показників',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14.5),
            ),
            subtitle: const Text(
              'Локальне нагадування щомісяця до 20 числа',
              style: TextStyle(fontSize: 12),
            ),
            secondary: const Icon(Icons.notifications_active_outlined,
                color: AppColors.primary),
            activeThumbColor: AppColors.primary,
            value: profileState.notificationsEnabled,
            onChanged: (_) =>
                context.read<ProfileCubit>().toggleNotifications(),
          ),
        ],
      ),
    );
  }

  Widget _buildCloudMediaCard(ProfileState profileState) {
    return BlocConsumer<MediaUploadCubit, MediaUploadState>(
      listener: (context, mediaState) {
        if (mediaState.errorMessage != null) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(mediaState.errorMessage!),
              backgroundColor: AppColors.error,
            ),
          );
        }
      },
      builder: (context, mediaState) {
        final supabaseReady = CloudConfig.isSupabaseConfigured;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: AppStyles.radiusXl,
            border: Border.all(color: AppColors.border, width: 1.2),
            boxShadow: AppStyles.softShadow,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Expanded(
                    child: Text(
                      'Хмарні файли (Supabase + Firestore)',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _showSupabaseConfigDialog,
                    icon: const Icon(Icons.settings, size: 16),
                    label: const Text('Налаштувати'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Chip(
                    avatar: Icon(
                      profileState.isCloudSynced
                          ? Icons.cloud_done
                          : Icons.storage,
                      size: 16,
                      color: profileState.isCloudSynced
                          ? AppColors.primary
                          : const Color(0xFFB45309),
                    ),
                    label: Text(
                      profileState.isCloudSynced
                          ? 'Firestore: users/${profileState.uid}'
                          : 'Firestore: локальний режим',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                  Chip(
                    avatar: Icon(
                      supabaseReady ? Icons.check_circle : Icons.info_outline,
                      size: 16,
                      color: supabaseReady
                          ? AppColors.primary
                          : const Color(0xFFB45309),
                    ),
                    label: Text(
                      supabaseReady
                          ? 'Supabase Bucket: ${CloudConfig.storageBucket}'
                          : 'Supabase: локальний fallback',
                      style: const TextStyle(fontSize: 11.5),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (mediaState.isUploading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator(color: AppColors.primary),
                ),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: mediaState.isUploading ? null : _uploadAvatarFile,
                  icon: const Icon(Icons.add_photo_alternate_outlined),
                  label: const Text('Завантажити нове фото профілю'),
                ),
              ),
              if (mediaState.history.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Журнал медіа (${mediaState.history.length}):',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ...mediaState.history.take(4).map(
                      (m) => ListTile(
                        dense: true,
                        contentPadding: EdgeInsets.zero,
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedMediaImage(
                            imageUrl: m.url,
                            width: 38,
                            height: 38,
                          ),
                        ),
                        title: Text(
                          m.fileName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13),
                        ),
                        subtitle: Text(
                          '${m.category} • ${m.formattedSize} • ${m.isCloudStored ? "Supabase URL" : "Локально"}',
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildEnvironmentCard() {
    final isDev = AppConfig.isDev;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppStyles.radiusXl,
        border: Border.all(
          color: isDev ? const Color(0xFFF59E0B) : AppColors.border,
          width: 1.2,
        ),
        boxShadow: AppStyles.softShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Середовище збірки (ЛР №7)',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: isDev
                      ? const Color(0xFFFEF3C7)
                      : const Color(0xFFD8EFEA),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  AppConfig.shortTag,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: isDev
                        ? const Color(0xFFB45309)
                        : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _envRow('APP_ENV', AppConfig.environment),
          _envRow('APP_NAME', AppConfig.appName),
          _envRow('API_BASE_URL', AppConfig.apiBaseUrl),
          _envRow(
            'ENABLE_LOGGING',
            AppConfig.enableLogging ? 'true (детальні логи)' : 'false (release)',
          ),
          _envRow('SHOW_ENV_BANNER', AppConfig.showEnvBanner.toString()),
          _envRow('Версія', AppConfig.fullVersionLabel),
        ],
      ),
    );
  }

  Widget _envRow(String key, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(
              '$key:',
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
