import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/theme/theme_cubit.dart';
import 'core/theme/app_themes.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'features/location/data/datasources/location_service.dart';
import 'features/location/data/repositories/location_repository_impl.dart';
import 'features/location/domain/repositories/location_repository.dart';
import 'features/location/presentation/bloc/location_bloc.dart';
import 'features/location/presentation/bloc/location_event.dart';

import 'features/auth/data/datasources/firebase_auth_service.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/repositories/auth_repository.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';
import 'features/auth/presentation/bloc/auth_state.dart';

import 'features/profile/data/datasources/firebase_profile_service.dart';
import 'features/profile/data/repositories/profile_repository_impl.dart';
import 'features/profile/domain/repositories/profile_repository.dart';
import 'features/profile/presentation/bloc/profile_bloc.dart';

import 'features/auth/presentation/screens/login_screen.dart';
import 'package:flutter/services.dart';
import 'features/alarm/presentation/screens/main_drawer_screen.dart';
import 'core/widgets/location_overlay_bubble.dart';

// Overlay entry point — called by flutter_overlay_window in a separate engine
@pragma('vm:entry-point')
void overlayMain() => overlayMainEntryPoint();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await dotenv.load(fileName: "API/.env");
  } catch (e) {
    debugPrint('Error loading .env: $e');
  }
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } on FirebaseException catch (e) {
    if (e.code != 'duplicate-app') {
      rethrow;
    }
  } catch (e) {
    rethrow;
  }

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      systemNavigationBarColor:
          Colors.black, // Merge navigation bar background with app background
      systemNavigationBarIconBrightness:
          Brightness.light, // Make buttons light/visible on black
      statusBarColor: Colors.transparent, // Seamless status bar
      statusBarIconBrightness: Brightness.light,
    ),
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider<LocationRepository>(
          create: (context) => LocationRepositoryImpl(LocationService()),
        ),
        RepositoryProvider<AuthRepository>(
          create: (context) => AuthRepositoryImpl(FirebaseAuthService()),
        ),
        RepositoryProvider<ProfileRepository>(
          create: (context) => ProfileRepositoryImpl(FirebaseProfileService()),
        ),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider<LocationBloc>(
            create: (context) =>
                LocationBloc(RepositoryProvider.of<LocationRepository>(context))
                  ..add(CheckLocationSettings()),
          ),
          BlocProvider<AuthBloc>(
            create: (context) => AuthBloc(
              RepositoryProvider.of<AuthRepository>(context),
              RepositoryProvider.of<ProfileRepository>(context),
            )..add(AuthCheckRequested()),
          ),
          BlocProvider<ProfileBloc>(
            create: (context) =>
                ProfileBloc(RepositoryProvider.of<ProfileRepository>(context)),
          ),
          BlocProvider<ThemeCubit>(create: (context) => ThemeCubit()),
        ],
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, themeMode) {
            return MaterialApp(
              title: 'Alert Alarmer',
              debugShowCheckedModeBanner: false,
              theme: AppThemes.lightTheme,
              darkTheme: AppThemes.darkTheme,
              themeMode: themeMode,
              home: BlocBuilder<AuthBloc, AuthState>(
                builder: (context, state) {
                  if (state is Authenticated) {
                    return const MainDrawerScreen();
                  } else if (state is AuthInitial) {
                    return const Scaffold(
                      backgroundColor: Colors.black,
                      body: Center(
                        child: CircularProgressIndicator(
                          color: Colors.amberAccent,
                        ),
                      ),
                    );
                  } else {
                    return const LoginScreen();
                  }
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
