import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../../features/auth/presentation/bloc/auth_event.dart';
import '../../../../features/auth/presentation/bloc/auth_state.dart';
import '../../../../features/profile/presentation/bloc/profile_bloc.dart';
import '../../../../features/profile/presentation/bloc/profile_event.dart';
import '../../../../features/profile/presentation/bloc/profile_state.dart';
import '../../../../features/profile/presentation/screens/profile_screen.dart';
import '../../../../features/profile/presentation/screens/settings_screen.dart';
import 'live_map_screen.dart';

enum DrawerTab { map, profile, settings }

class MainDrawerScreen extends StatefulWidget {
  const MainDrawerScreen({super.key});

  @override
  State<MainDrawerScreen> createState() => _MainDrawerScreenState();
}

class _MainDrawerScreenState extends State<MainDrawerScreen> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  DrawerTab _selectedTab = DrawerTab.map;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    // Trigger profile load on start to populate drawer details
    final authState = context.read<AuthBloc>().state;
    if (authState is Authenticated) {
      context.read<ProfileBloc>().add(LoadProfile(authState.user.uid));
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _toggleDrawer() {
    if (_animationController.isDismissed) {
      _animationController.forward();
    } else {
      _animationController.reverse();
    }
  }



  void _showLogoutConfirmation() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Logout', style: TextStyle(color: Colors.white)),
          content: const Text('Are you sure you want to log out?', style: TextStyle(color: Colors.white70)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel', style: TextStyle(color: Colors.amberAccent)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                context.read<AuthBloc>().add(SignOutRequested());
              },
              child: const Text('Logout', style: TextStyle(color: Colors.redAccent)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildMenuItem(BuildContext context, IconData icon, String title, bool isSelected, VoidCallback onTap) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              width: 4,
              height: 24,
              decoration: BoxDecoration(
                color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 16),
            Icon(
              icon,
              color: isSelected ? theme.colorScheme.primary : (isDark ? Colors.white60 : Colors.black54),
              size: 24,
            ),
            const SizedBox(width: 16),
            Text(
              title,
              style: TextStyle(
                color: isSelected ? theme.colorScheme.primary : (isDark ? Colors.white.withValues(alpha: 0.6) : Colors.black87),
                fontSize: 16,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      body: Stack(
        children: [
          // 1. BACKGROUND DRAWER MENU
          SafeArea(
            child: Container(
              width: 250,
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 30),
                  // User Profile Section
                  BlocBuilder<ProfileBloc, ProfileState>(
                    builder: (context, state) {
                      String name = 'Loading Profile...';
                      String email = '';
                      String photoUrl = '';
                      
                      if (state is ProfileLoaded) {
                        name = state.profile.displayName.isNotEmpty
                            ? state.profile.displayName
                            : 'Bus Alarmer User';
                        email = state.profile.email;
                        photoUrl = state.profile.photoUrl;
                      }

                      return Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: theme.cardColor,
                            backgroundImage: photoUrl.isNotEmpty ? NetworkImage(photoUrl) : null,
                            child: photoUrl.isEmpty
                                ? Icon(Icons.person, color: theme.colorScheme.primary, size: 30)
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  name,
                                  style: TextStyle(
                                    color: theme.textTheme.bodyLarge?.color,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                if (email.isNotEmpty)
                                  Text(
                                    email,
                                    style: TextStyle(
                                      color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                                      fontSize: 12,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: 60),
                  // Menu Items
                  _buildMenuItem(
                    context,
                    Icons.map_rounded,
                    'Map View',
                    _selectedTab == DrawerTab.map,
                    () {
                      setState(() => _selectedTab = DrawerTab.map);
                      _toggleDrawer();
                    },
                  ),
                  _buildMenuItem(
                    context,
                    Icons.person_rounded,
                    'Profile',
                    _selectedTab == DrawerTab.profile,
                    () {
                      setState(() => _selectedTab = DrawerTab.profile);
                      _toggleDrawer();
                    },
                  ),
                  _buildMenuItem(
                    context,
                    Icons.settings_rounded,
                    'Settings',
                    _selectedTab == DrawerTab.settings,
                    () {
                      setState(() => _selectedTab = DrawerTab.settings);
                      _toggleDrawer();
                    },
                  ),
                  const Spacer(),
                  _buildMenuItem(
                    context,
                    Icons.logout_rounded,
                    'Logout',
                    false,
                    _showLogoutConfirmation,
                  ),
                  const SizedBox(height: 30),
                ],
              ),
            ),
          ),

          // 2. MAIN SCREEN WITH ZOOM & 3D ROTATION TRANSITION
          AnimatedBuilder(
            animation: _animationController,
            builder: (context, child) {
              double slide = 220.0 * _animationController.value;
              double scale = 1.0 - (_animationController.value * 0.18);
              double rotate = -0.05 * _animationController.value; // Sleek 3D rotation tilt

              return Transform(
                transform: Matrix4.identity()
                  ..translateByDouble(slide, 0.0, 0.0, 1.0)
                  ..scaleByDouble(scale, scale, 1.0, 1.0)
                  ..setEntry(3, 2, 0.001) // perspective depth
                  ..rotateY(rotate),
                alignment: Alignment.centerLeft,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(_animationController.value * 24.0),
                    boxShadow: [
                      if (_animationController.value > 0)
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.5 * _animationController.value),
                          blurRadius: 20 * _animationController.value,
                          spreadRadius: 2 * _animationController.value,
                          offset: const Offset(-8, 8),
                        ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(_animationController.value * 24.0),
                    child: GestureDetector(
                      onTap: () {
                        if (_animationController.value > 0.0) {
                          _toggleDrawer();
                        }
                      },
                      behavior: HitTestBehavior.opaque,
                      child: IgnorePointer(
                        ignoring: _animationController.value > 0.0,
                        child: child,
                      ),
                    ),
                  ),
                ),
              );
            },
            child: IndexedStack(
              index: _selectedTab.index,
              children: [
                LiveMapScreen(onMenuPressed: _toggleDrawer),
                ProfileScreen(onMenuPressed: _toggleDrawer),
                SettingsScreen(onMenuPressed: _toggleDrawer),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
