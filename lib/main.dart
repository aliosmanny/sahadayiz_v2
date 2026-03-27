import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'animation_screen.dart';
import 'firebase_options.dart';
import 'invitation_screen.dart';
import 'theme/app_theme.dart';
import 'package:provider/provider.dart';
import 'theme/theme_notifier.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  String? lobbyId;
  if (kIsWeb) {
    final uri = Uri.base;
    if (uri.queryParameters.containsKey('lobbyId')) {
      lobbyId = uri.queryParameters['lobbyId'];
    }
  }

  await initializeDateFormatting('tr_TR', null);

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeNotifier(),
      child: SahadayizApp(lobbyId: lobbyId),
    ),
  );
}

class SahadayizApp extends StatefulWidget {
  final String? lobbyId;

  const SahadayizApp({super.key, this.lobbyId});

  @override
  State<SahadayizApp> createState() => _SahadayizAppState();
}

class _SahadayizAppState extends State<SahadayizApp> with WidgetsBindingObserver {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _updateUserStatus(true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _updateUserStatus(false);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _updateUserStatus(true);
    } else {
      _updateUserStatus(false);
    }
  }

  Future<void> _updateUserStatus(bool isOnline) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _firestore.collection('users').doc(user.uid).update({
        'lastSeen': FieldValue.serverTimestamp(),
        'isOnline': isOnline,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeNotifier>(
      builder: (context, themeNotifier, child) {
        return MaterialApp(
          title: 'Sahadayız',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: themeNotifier.themeMode,
          home: widget.lobbyId != null
              ? InvitationScreen(lobbyId: widget.lobbyId!)
              : const AnimationScreen(),
        );
      },
    );
  }
}
