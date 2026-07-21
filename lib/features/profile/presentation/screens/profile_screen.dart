import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../../../features/auth/presentation/bloc/auth_state.dart';
import '../bloc/profile_bloc.dart';
import '../bloc/profile_event.dart';
import '../bloc/profile_state.dart';
import 'edit_profile_screen.dart';

class ProfileScreen extends StatelessWidget {
  final VoidCallback? onMenuPressed;
  const ProfileScreen({super.key, this.onMenuPressed});

  @override
  Widget build(BuildContext context) {
    final profileState = context.read<ProfileBloc>().state;
    if (profileState is ProfileInitial) {
      final authState = context.read<AuthBloc>().state;
      if (authState is Authenticated) {
        context.read<ProfileBloc>().add(LoadProfile(authState.user.uid));
      }
    }

    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        leading: onMenuPressed != null
            ? IconButton(
                icon: const Icon(Icons.menu),
                onPressed: onMenuPressed,
              )
            : null,
        actions: [
          IconButton(
            icon: const Icon(Icons.edit, color: Colors.amberAccent),
            onPressed: () {
              final state = context.read<ProfileBloc>().state;
              if (state is ProfileLoaded) {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EditProfileScreen(profile: state.profile),
                  ),
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: BlocBuilder<ProfileBloc, ProfileState>(
          builder: (context, state) {
            if (state is ProfileLoading) {
              return const Center(child: CircularProgressIndicator(color: Colors.amberAccent));
            } else if (state is ProfileLoaded) {
              final profile = state.profile;
              return SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Center(
                      child: CircleAvatar(
                        radius: 60,
                        backgroundColor: Colors.grey[800],
                        backgroundImage: profile.photoUrl.isNotEmpty
                            ? NetworkImage(profile.photoUrl)
                            : null,
                        child: profile.photoUrl.isEmpty
                            ? const Icon(Icons.person, size: 60, color: Colors.amberAccent)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      profile.displayName.isNotEmpty ? profile.displayName : 'No Name Set',
                      style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: theme.textTheme.bodyLarge?.color),
                    ),
                    Text(
                      profile.email,
                      style: TextStyle(fontSize: 16, color: theme.textTheme.bodyMedium?.color),
                    ),
                    const SizedBox(height: 30),
                    _buildProfileItem(context, Icons.phone, 'Phone', profile.phoneNumber),
                    _buildProfileItem(context, Icons.info_outline, 'Bio', profile.bio),
                  ],
                ),
              );
            } else if (state is ProfileError) {
              return Center(child: Text(state.message, style: const TextStyle(color: Colors.redAccent)));
            }
            return const Center(child: Text('Initialize Profile...', style: TextStyle(color: Colors.white)));
          },
        ),
      ),
    );
  }

  Widget _buildProfileItem(BuildContext context, IconData icon, String label, String value) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: theme.cardColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Icon(icon, color: theme.primaryColor),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7), fontSize: 12)),
                Text(
                  value.isNotEmpty ? value : 'Not set',
                  style: TextStyle(color: theme.textTheme.bodyLarge?.color, fontSize: 16),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
