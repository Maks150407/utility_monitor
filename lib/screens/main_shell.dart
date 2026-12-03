import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../bloc/auth/auth_bloc.dart';
import '../bloc/media_upload/media_upload_cubit.dart';
import '../bloc/readings/readings_bloc.dart';
import '../bloc/profile/profile_cubit.dart';
import '../core/config/app_config.dart';
import '../core/constants/app_colors.dart';
import 'dashboard/home_screen.dart';
import 'readings/readings_screen.dart';
import 'profile/profile_screen.dart';
import 'auth/login_screen.dart';

/// Головна оболонка застосунку з навігацією та інтеграцією BLoC.
///
/// Всі дочірні екрани отримують доступ до BLoC через контекст (context.read/watch).
/// Дані ReadingsBloc та ProfileCubit зберігаються між перемиканнями вкладок.
class MainShellScreen extends StatefulWidget {
  final int initialIndex;

  const MainShellScreen({
    super.key,
    this.initialIndex = 0,
  });

  @override
  State<MainShellScreen> createState() => _MainShellScreenState();
}

class _MainShellScreenState extends State<MainShellScreen> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    // Завантажуємо показники через ReadingsBloc при старті
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ReadingsBloc>().add(ReadingsLoaded());
      context.read<ProfileCubit>().loadProfile();
      context.read<MediaUploadCubit>().loadHistory();
    });
  }

  void _onTabSelected(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  /// Вихід з акаунту через AuthBloc
  void _handleLogout() {
    context.read<AuthBloc>().add(AuthLogoutRequested());
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(
        builder: (context) => const LoginScreen(),
      ),
      (route) => false,
    );
  }

  String get _appBarTitle {
    switch (_currentIndex) {
      case 0:
        return AppConfig.appName;
      case 1:
        return 'Показники лічильників';
      case 2:
        return 'Профіль';
      default:
        return AppConfig.appName;
    }
  }

  List<Widget> _buildAppBarActions() {
    switch (_currentIndex) {
      case 0:
        return [
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: Stack(
              alignment: Alignment.topRight,
              children: [
                IconButton(
                  icon: const Icon(Icons.notifications_none,
                      color: Colors.white, size: 26),
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Сповіщення: термін передачі показників спливає 20-го числа!'),
                        backgroundColor: AppColors.primary,
                      ),
                    );
                  },
                  tooltip: 'Сповіщення',
                ),
                Positioned(
                  right: 8,
                  top: 8,
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: const BoxDecoration(
                      color: AppColors.accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ];
      case 1:
        return [
          // BlocBuilder для відображення кількості показників
          BlocBuilder<ReadingsBloc, ReadingsState>(
            builder: (context, state) {
              if (state is ReadingsSuccess) {
                return Padding(
                  padding: const EdgeInsets.only(right: 16.0),
                  child: Center(
                    child: Text(
                      '${state.totalCount} записів',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 13,
                      ),
                    ),
                  ),
                );
              }
              return const SizedBox.shrink();
            },
          ),
        ];
      case 2:
        return [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white, size: 24),
            onPressed: _handleLogout,
            tooltip: 'Вийти з акаунта',
          ),
          const SizedBox(width: 8),
        ];
      default:
        return [];
    }
  }

  Widget _buildBody() {
    switch (_currentIndex) {
      case 0:
        return BlocBuilder<ReadingsBloc, ReadingsState>(
          builder: (context, state) {
            if (state is ReadingsSuccess) {
              return HomeScreen(
                readingsState: state,
                onViewAllReadings: () => _onTabSelected(1),
                onRefreshRates: () =>
                    context.read<ReadingsBloc>().add(ReadingsRatesRefreshed()),
              );
            }
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            );
          },
        );
      case 1:
        // ReadingsScreen інтегрований з ReadingsBloc
        return const ReadingsScreen();
      case 2:
        return ProfileScreen(
          onLogout: _handleLogout,
        );
      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 800;

        if (isDesktop) {
          return Scaffold(
            backgroundColor: AppColors.background,
            body: Row(
              children: [
                _buildDesktopSidebar(),
                Expanded(
                  child: Column(
                    children: [
                      Container(
                        height: 64,
                        color: AppColors.primary,
                        padding:
                            const EdgeInsets.symmetric(horizontal: 24.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _appBarTitle,
                                  style: const TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white,
                                  ),
                                ),
                                if (AppConfig.isDev) ...[
                                  const SizedBox(width: 10),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFF59E0B),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: const Text(
                                      'DEV • LOGGING ON',
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: _buildAppBarActions(),
                            ),
                          ],
                        ),
                      ),
                      Expanded(child: _buildBody()),
                    ],
                  ),
                ),
              ],
            ),
          );
        } else {
          return Scaffold(
            backgroundColor: AppColors.background,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              title: Text(
                _appBarTitle,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              elevation: 0,
              actions: _buildAppBarActions(),
            ),
            body: _buildBody(),
            bottomNavigationBar: Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                border:
                    Border(top: BorderSide(color: AppColors.border, width: 1)),
              ),
              child: NavigationBar(
                selectedIndex: _currentIndex,
                onDestinationSelected: _onTabSelected,
                backgroundColor: Colors.white,
                elevation: 0,
                indicatorColor: const Color(0xFFD8EFEA),
                destinations: const [
                  NavigationDestination(
                    icon: Icon(Icons.home_outlined),
                    selectedIcon:
                        Icon(Icons.home, color: AppColors.primary),
                    label: 'Головна',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.speed_outlined),
                    selectedIcon:
                        Icon(Icons.speed, color: AppColors.primary),
                    label: 'Показники',
                  ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline),
                    selectedIcon:
                        Icon(Icons.person, color: AppColors.primary),
                    label: 'Профіль',
                  ),
                ],
              ),
            ),
          );
        }
      },
    );
  }

  Widget _buildDesktopSidebar() {
    return Container(
      width: 90,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          right: BorderSide(color: AppColors.border, width: 1.2),
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 20),
          _buildSidebarItem(
              index: 0,
              icon: Icons.home_outlined,
              selectedIcon: Icons.home,
              label: 'Головна'),
          const SizedBox(height: 16),
          _buildSidebarItem(
              index: 1,
              icon: Icons.speed_outlined,
              selectedIcon: Icons.speed,
              label: 'Показники'),
          const SizedBox(height: 16),
          _buildSidebarItem(
              index: 2,
              icon: Icons.person_outline,
              selectedIcon: Icons.person,
              label: 'Профіль'),
        ],
      ),
    );
  }

  Widget _buildSidebarItem({
    required int index,
    required IconData icon,
    required IconData selectedIcon,
    required String label,
  }) {
    final isSelected = _currentIndex == index;

    return InkWell(
      onTap: () => _onTabSelected(index),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 76,
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFD8EFEA) : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              isSelected ? selectedIcon : icon,
              color:
                  isSelected ? AppColors.primary : AppColors.textSecondary,
              size: 26,
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    isSelected ? FontWeight.bold : FontWeight.normal,
                color:
                    isSelected ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
