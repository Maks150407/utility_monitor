import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'firebase_options.dart';
import 'core/config/app_config.dart';
import 'core/constants/app_colors.dart';
import 'bloc/auth/auth_bloc.dart';
import 'bloc/create_reading/create_reading_bloc.dart';
import 'bloc/media_upload/media_upload_cubit.dart';
import 'bloc/profile/profile_cubit.dart';
import 'bloc/readings/readings_bloc.dart';
import 'bloc/update_reading/update_reading_bloc.dart';
import 'repositories/auth_repository.dart';
import 'repositories/external_rates_repository.dart';
import 'repositories/readings_repository.dart';
import 'repositories/storage_repository.dart';
import 'repositories/tariffs_repository.dart';
import 'repositories/user_profile_repository.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/main_shell.dart';
import 'screens/readings/add_reading_screen.dart';
import 'services/analytics_service.dart';
import 'services/crash_reporting_service.dart';
import 'services/preferences_service.dart';

Future<void> main() async {
  await bootstrapApp();
}

Future<void> bootstrapApp({String entryEnvironment = ''}) async {
  WidgetsFlutterBinding.ensureInitialized();
  if (entryEnvironment.isNotEmpty) {
    AppConfig.configure(entryEnvironment: entryEnvironment);
  }

  if (AppConfig.enableLogging) {
    debugPrint(
      '[${AppConfig.shortTag}] Запуск "${AppConfig.appName}" '
      '(env=${AppConfig.environment}, api=${AppConfig.apiBaseUrl}, '
      'version=${AppConfig.fullVersionLabel})',
    );
  }

  // Налаштування перехоплення помилок для моніторингу стабільності
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    CrashReportingService.instance.recordFlutterError(details);
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    CrashReportingService.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // Ініціалізація Firebase (Auth, Analytics, Cloud Firestore)
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e, stack) {
    debugPrint('Firebase.initializeApp() warning: $e');
    CrashReportingService.instance.recordError(
      e,
      stack,
      reason: 'Firebase initialization (running in safe mode)',
    );
  }

  AnalyticsService.instance.initialize();
  AuthRepository.instance.initialize();
  await PreferencesService.instance.initialize();

  runApp(const UtilityMonitorApp());
}

class UtilityMonitorApp extends StatelessWidget {
  const UtilityMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final observer = AnalyticsService.instance.observer;

    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<AuthRepository>.value(
          value: AuthRepository.instance,
        ),
        RepositoryProvider<PreferencesService>.value(
          value: PreferencesService.instance,
        ),
        RepositoryProvider<BaseReadingsRepository>(
          create: (_) => FirestoreReadingsRepository(),
        ),
        RepositoryProvider<BaseTariffsRepository>(
          create: (_) => FirestoreTariffsRepository(),
        ),
        RepositoryProvider<BaseUserProfileRepository>(
          create: (_) => FirestoreUserProfileRepository(),
        ),
        RepositoryProvider<BaseStorageRepository>(
          create: (_) => SupabaseStorageRepository(),
        ),
        RepositoryProvider<BaseExternalRatesRepository>(
          create: (_) => DioExternalRatesRepository(),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              authRepository: context.read<AuthRepository>(),
              profileRepository: context.read<BaseUserProfileRepository>(),
              prefsService: context.read<PreferencesService>(),
            ),
          ),
          BlocProvider<ReadingsBloc>(
            create: (context) => ReadingsBloc(
              readingsRepository: context.read<BaseReadingsRepository>(),
              tariffsRepository: context.read<BaseTariffsRepository>(),
              ratesRepository: context.read<BaseExternalRatesRepository>(),
              authRepository: context.read<AuthRepository>(),
            )..add(ReadingsLoaded()),
          ),
          BlocProvider<CreateReadingBloc>(
            create: (context) => CreateReadingBloc(
              readingsRepository: context.read<BaseReadingsRepository>(),
              storageRepository: context.read<BaseStorageRepository>(),
              profileRepository: context.read<BaseUserProfileRepository>(),
              authRepository: context.read<AuthRepository>(),
            ),
          ),
          BlocProvider<UpdateReadingBloc>(
            create: (context) => UpdateReadingBloc(
              readingsRepository: context.read<BaseReadingsRepository>(),
              storageRepository: context.read<BaseStorageRepository>(),
              profileRepository: context.read<BaseUserProfileRepository>(),
              authRepository: context.read<AuthRepository>(),
            ),
          ),
          BlocProvider<ProfileCubit>(
            create: (context) => ProfileCubit(
              authRepository: context.read<AuthRepository>(),
              profileRepository: context.read<BaseUserProfileRepository>(),
              prefsService: context.read<PreferencesService>(),
            )..loadProfile(),
          ),
          BlocProvider<MediaUploadCubit>(
            create: (context) => MediaUploadCubit(
              storageRepository: context.read<BaseStorageRepository>(),
              profileRepository: context.read<BaseUserProfileRepository>(),
              authRepository: context.read<AuthRepository>(),
            )..loadHistory(),
          ),
        ],
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, profileState) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: AppConfig.appName,
              builder: (context, child) {
                final content = child ?? const SizedBox.shrink();
                if (!AppConfig.showEnvBanner) return content;
                return Banner(
                  message: AppConfig.shortTag,
                  location: BannerLocation.topStart,
                  color: const Color(0xFFD97706),
                  child: content,
                );
              },
              navigatorObservers: [
                if (observer != null) observer,
              ],
              theme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.light,
                primaryColor: AppColors.primary,
                scaffoldBackgroundColor: AppColors.background,
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.primary,
                  primary: AppColors.primary,
                  secondary: AppColors.accent,
                  surface: Colors.white,
                  brightness: Brightness.light,
                ),
                appBarTheme: const AppBarTheme(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  centerTitle: false,
                ),
              ),
              darkTheme: ThemeData(
                useMaterial3: true,
                brightness: Brightness.dark,
                primaryColor: AppColors.primary,
                scaffoldBackgroundColor: const Color(0xFF1A1A2E),
                colorScheme: ColorScheme.fromSeed(
                  seedColor: AppColors.primary,
                  primary: AppColors.primary,
                  secondary: AppColors.accent,
                  surface: const Color(0xFF16213E),
                  brightness: Brightness.dark,
                ),
              ),
              themeMode: profileState.isDarkTheme
                  ? ThemeMode.dark
                  : ThemeMode.light,
              initialRoute: '/',
              routes: {
                '/': (context) => const LoginScreen(),
                '/login': (context) => const LoginScreen(),
                '/register': (context) => const RegisterScreen(),
                '/forgot_password': (context) => const ForgotPasswordScreen(),
                '/home': (context) => const MainShellScreen(initialIndex: 0),
                '/readings': (context) =>
                    const MainShellScreen(initialIndex: 1),
                '/profile': (context) => const MainShellScreen(initialIndex: 2),
                '/add_reading': (context) => const AddReadingScreen(),
              },
            );
          },
        ),
      ),
    );
  }
}
