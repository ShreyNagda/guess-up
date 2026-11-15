import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:guess_up/blocs/deck/deck_cubit.dart';
import 'package:guess_up/blocs/theme/theme_cubit.dart';
import 'package:guess_up/blocs/theme/theme_state.dart';
import 'package:guess_up/constants/app_info.dart';
import 'package:guess_up/data/sync/deck_sync_service.dart';
import 'package:guess_up/screens/animated_splash_screen.dart';
import 'package:guess_up/services/audio_service.dart';
import 'package:guess_up/services/storage_service.dart';
import 'package:guess_up/theme/app_theme.dart';
import 'package:guess_up/services/sensor_service.dart';

void main() async {
  WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);

  // Initialize Cloud Firebase & Offline Firestore Settings before Cubit creation
  try {
    await Firebase.initializeApp();
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      sslEnabled: true,
    );
  } catch (e) {
    debugPrint("Firebase initialization notice: $e");
  }

  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  // System UI overlay style is now set dynamically in MaterialApp.builder

  // 1. Initialize Game Object Storage
  final storageService = GameStorageService();
  await storageService.init();

  // Bootstrap deck migration/seed before UI; network checks happen in background.
  final deckSyncService = DeckSyncService();
  await deckSyncService.bootstrap();
  unawaited(deckSyncService.maybeScheduledCheck());

  // 2. Hardware Accelerometer Availability Check
  try {
    final isAccelSupported =
        await SensorService().checkAccelerometerAvailability();
    storageService.isAccelerometerSupported = isAccelSupported;
    if (!isAccelSupported) {
      await storageService.setControlMode('tap');
    }
  } catch (e) {
    debugPrint("Sensor check bypass: $e");
  }

  // 2. Pre-load Audio RAM Sound Pool Assets in background (non-blocking & fault-tolerant)
  try {
    GameAudioEngine().init();
  } catch (e) {
    debugPrint("Non-critical audio engine init bypass: $e");
  }

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider<ThemeCubit>(create: (_) => ThemeCubit(storageService)),
        BlocProvider<DeckCubit>(
          create:
              (_) => DeckCubit(
                storageService: storageService,
                syncService: deckSyncService,
              )..loadDecks(),
        ),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {
  final DeckSyncService _deckSyncService = DeckSyncService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_deckSyncService.maybeScheduledCheck());
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeState>(
      buildWhen: (previous, current) => previous.themeMode != current.themeMode,
      builder: (context, themeState) {
        return MaterialApp(
          title: AppInfo.name,
          debugShowCheckedModeBanner: false,
          themeMode: themeState.themeMode,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          builder: (context, child) {
            final isDark = Theme.of(context).brightness == Brightness.dark;
            final mediaQuery = MediaQuery.of(context);
            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: SystemUiOverlayStyle(
                statusBarColor: Colors.transparent,
                statusBarIconBrightness:
                    isDark ? Brightness.light : Brightness.dark,
                statusBarBrightness:
                    isDark ? Brightness.dark : Brightness.light,
                systemNavigationBarColor: Colors.transparent,
              ),
              child: MediaQuery(
                data: mediaQuery.copyWith(
                  textScaler: mediaQuery.textScaler.clamp(
                    minScaleFactor: 0.85,
                    maxScaleFactor: 1.25,
                  ),
                ),
                child: child!,
              ),
            );
          },
          home: const AnimatedSplashScreen(),
        );
      },
    );
  }
}
