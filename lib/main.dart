// ចំណុចចាប់ផ្តើមនៃ App
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:task_assignment/firebase_options.dart';
import 'data/db.dart';
import 'screens/notification_inbox_screen.dart';
import 'screens/sign_in_screen.dart';
import 'services/notification_service.dart';
import 'state/app_state.dart';
import 'screens/home_screen.dart';

final GlobalKey<NavigatorState> appNavigatorKey = GlobalKey<NavigatorState>();

ThemeData _authTheme(Color themeSeed) => ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: themeSeed),
      useMaterial3: true,
      fontFamily: 'NotoSansKhmer',
    );

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseFirestore.instance.settings =
      const Settings(persistenceEnabled: true);

  await NotificationService.instance.initialize(
    onNotificationTap: () {
      appNavigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (_) => const NotificationInboxScreen(),
        ),
      );
    },
  );

  final themeSeed = await AppState.loadThemeSeed();
  runApp(FirebaseAuthGate(themeSeed: themeSeed));
}

class FirebaseAuthGate extends StatelessWidget {
  const FirebaseAuthGate({required this.themeSeed, super.key});
  final Color themeSeed;

  @override
  Widget build(BuildContext context) {
    final theme = _authTheme(themeSeed);

    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            theme: theme,
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body:
                  Center(child: Text('Firebase Auth error: ${snapshot.error}')),
            ),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting) {
          return MaterialApp(
            theme: theme,
            debugShowCheckedModeBanner: false,
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        final user = snapshot.data;
        return FutureBuilder<Color>(
          future: AppState.loadThemeSeed(),
          builder: (context, themeSnapshot) {
            if (themeSnapshot.hasError) {
              return MaterialApp(
                theme: theme,
                debugShowCheckedModeBanner: false,
                home: Scaffold(
                  body: Center(
                    child: Text(
                      'មិនអាចអានពណ៌ Theme បានទេ៖ ${themeSnapshot.error}',
                    ),
                  ),
                ),
              );
            }
            if (!themeSnapshot.hasData) {
              return MaterialApp(
                theme: theme,
                debugShowCheckedModeBanner: false,
                home: const Scaffold(
                  backgroundColor: Colors.white,
                  body: Center(
                    child: CircularProgressIndicator(color: Colors.grey),
                  ),
                ),
              );
            }

            final currentThemeSeed = themeSnapshot.data!;
            if (user == null) {
              return MaterialApp(
                theme: _authTheme(currentThemeSeed),
                debugShowCheckedModeBanner: false,
                home: const SignInScreen(),
              );
            }
            return _AuthenticatedApp(
              user: user,
              themeSeed: currentThemeSeed,
            );
          },
        );
      },
    );
  }
}

class _AuthenticatedApp extends StatefulWidget {
  const _AuthenticatedApp({required this.user, required this.themeSeed});

  final User user;
  final Color themeSeed;

  @override
  State<_AuthenticatedApp> createState() => _AuthenticatedAppState();
}

class _AuthenticatedAppState extends State<_AuthenticatedApp> {
  late Future<void> _initialization;

  @override
  void initState() {
    super.initState();
    _initialization = _initialize();
  }

  Future<void> _initialize() async {
    await Db.initializeForUser(widget.user.uid);
    await NotificationService.instance.rescheduleAll();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _initialization,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return MaterialApp(
            theme: _authTheme(widget.themeSeed),
            debugShowCheckedModeBanner: false,
            home: Scaffold(
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                          'មិនអាចរៀបចំទិន្នន័យ Firebase បានទេ៖\n${snapshot.error}'),
                      const SizedBox(height: 16),
                      FilledButton(
                        onPressed: () => setState(
                          () => _initialization = _initialize(),
                        ),
                        child: const Text('ព្យាយាមម្ដងទៀត'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return MaterialApp(
            theme: _authTheme(widget.themeSeed),
            debugShowCheckedModeBanner: false,
            home: Scaffold(body: Center(child: CircularProgressIndicator())),
          );
        }
        return ChangeNotifierProvider<AppState>(
          create: (_) {
            final state = AppState(initialThemeSeed: widget.themeSeed);
            state.load();
            return state;
          },
          child: const TaskApp(),
        );
      },
    );
  }
}

class TaskApp extends StatefulWidget {
  const TaskApp({super.key});

  @override
  State<TaskApp> createState() => _TaskAppState();
}

class _TaskAppState extends State<TaskApp> {
  StreamSubscription<Object>? _writeErrorSubscription;
  final GlobalKey<ScaffoldMessengerState> _messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    _writeErrorSubscription = Db.writeErrors.listen((error) {
      _messengerKey.currentState?.showSnackBar(
        SnackBar(content: Text('Firebase write error: $error')),
      );
    });
  }

  @override
  void dispose() {
    _writeErrorSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    final colorScheme = ColorScheme.fromSeed(seedColor: appState.themeSeed);
    return MaterialApp(
      scaffoldMessengerKey: _messengerKey,
      navigatorKey: appNavigatorKey,
      title: 'កម្មវិធីចាត់ព្រះសង្ឃទៅបុណ្យ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: colorScheme,
        useMaterial3: true,
        fontFamily: 'NotoSansKhmer',
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          labelStyle: TextStyle(
            color: Color(0xFF9696A0),
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
          ),
          floatingLabelStyle: TextStyle(
            color: colorScheme.primary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
            letterSpacing: 0.1,
          ),
          hintStyle: TextStyle(
            color: Color(0xFF787885),
            fontSize: 20,
            fontWeight: FontWeight.w400,
            letterSpacing: 0.44,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            borderSide: BorderSide(color: Color(0xFFB4B4BB)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            borderSide: BorderSide(color: Color(0xFFB4B4BB)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            borderSide: BorderSide(color: colorScheme.primary, width: 2),
          ),
          disabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            borderSide: BorderSide(color: Color(0xFFB4B4BB)),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            borderSide: BorderSide(color: Colors.red),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(10)),
            borderSide: BorderSide(color: Colors.red, width: 2),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
