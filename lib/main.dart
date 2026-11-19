import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'firebase_options.dart';
import 'core/constants/app_colors.dart';
import 'bloc/auth/auth_bloc.dart';
import 'bloc/readings/readings_bloc.dart';
import 'bloc/profile/profile_cubit.dart';
import 'repositories/auth_repository.dart';
import 'screens/auth/forgot_password_screen.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/register_screen.dart';
import 'screens/main_shell.dart';
import 'screens/readings/add_reading_screen.dart';
import 'services/analytics_service.dart';
import 'services/crash_reporting_service.dart';
import 'services/preferences_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Налаштування перехоплення помилок для моніторингу стабільності (Вимога Лаб. 4)
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);
    CrashReportingService.instance.recordFlutterError(details);
  };

  PlatformDispatcher.instance.onError = (Object error, StackTrace stack) {
    CrashReportingService.instance.recordError(error, stack, fatal: true);
    return true;
  };

  // Безпечна ініціалізація Firebase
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

  // Ініціалізація сервісів
  AnalyticsService.instance.initialize();
  AuthRepository.instance.initialize();

  // Ініціалізація SharedPreferences (Лаб. 5 — Вимога 4)
  await PreferencesService.instance.initialize();

  runApp(const UtilityMonitorApp());
}

class UtilityMonitorApp extends StatelessWidget {
  const UtilityMonitorApp({super.key});

  @override
  Widget build(BuildContext context) {
    final observer = AnalyticsService.instance.observer;

    // MultiRepositoryProvider + MultiBlocProvider — Dependency Injection для BLoC
    // Відповідно до методичних вказівок Лаб. 5 (стор. 11-14)
    return MultiRepositoryProvider(
      providers: [
        // Репозиторій авторизації — надається через дерево віджетів
        RepositoryProvider<AuthRepository>.value(
          value: AuthRepository.instance,
        ),
        // Сервіс SharedPreferences — надається через дерево віджетів
        RepositoryProvider<PreferencesService>.value(
          value: PreferencesService.instance,
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          // AuthBloc — керує станом авторизації (Вимога 3.1)
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              authRepository: context.read<AuthRepository>(),
              prefsService: context.read<PreferencesService>(),
            ),
          ),
          // ReadingsBloc — керує списком показників (Вимоги 3.3, 3.4)
          BlocProvider<ReadingsBloc>(
            create: (context) => ReadingsBloc(
              prefsService: context.read<PreferencesService>(),
            )..add(ReadingsLoaded()),
          ),
          // ProfileCubit — керує профілем (Вимоги 3.2, 4)
          BlocProvider<ProfileCubit>(
            create: (context) => ProfileCubit(
              authRepository: context.read<AuthRepository>(),
              prefsService: context.read<PreferencesService>(),
            )..loadProfile(),
          ),
        ],
        child: BlocBuilder<ProfileCubit, ProfileState>(
          builder: (context, profileState) {
            return MaterialApp(
              debugShowCheckedModeBanner: false,
              title: 'Монітор комунальних витрат',
              navigatorObservers: [
                if (observer != null) observer,
              ],
              // Динамічна тема залежно від налаштувань профілю (Вимога 4)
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
              themeMode: profileState.isDarkTheme ? ThemeMode.dark : ThemeMode.light,
              initialRoute: '/',
              routes: {
                '/': (context) => const LoginScreen(),
                '/login': (context) => const LoginScreen(),
                '/register': (context) => const RegisterScreen(),
                '/forgot_password': (context) => const ForgotPasswordScreen(),
                '/home': (context) => const MainShellScreen(initialIndex: 0),
                '/readings': (context) => const MainShellScreen(initialIndex: 1),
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
