import 'dart:async';
import 'dart:core';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:test1/page-1/bottomNav_artist.dart';
import 'package:test1/page-1/bottom_nav.dart';
import 'api/firebase_api.dart';
import 'firebase_options.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:flutter/services.dart';
import '../config.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:test1/page-1/page0.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
// Add these imports for localization
import 'package:flutter_localizations/flutter_localizations.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
final FlutterSecureStorage secureStorage = FlutterSecureStorage();
bool authorised = false;
String? selectedValue = '';
// Updated the type to match the new connectivity_plus API
StreamSubscription<List<ConnectivityResult>>? connectivitySubscription;


Future<void> initializeApp() async {
  String? isInitialized = await secureStorage.read(key: 'isInitialized');

  if (isInitialized == null) {
    await secureStorage.deleteAll();
    await secureStorage.write(key: 'isInitialized', value: 'true');
  }
}

//mohit here
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeApp();

  try {
    firstinstall();
    // Initialize Firebase and notifications
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseApi().initNotification();
  } catch (e) {
    print("Error initializing Firebase: $e");
  }

  String? authStatus;
  try {
    authStatus = await secureStorage.read(key: 'authorised');
  } catch (e) {
    print("Error reading from secure storage: $e");
  }

  authorised = authStatus != null && authStatus == 'true'; // Check if user is authorised
  if (authorised) {
    selectedValue = await secureStorage.read(key: 'selected_value') ?? ''; // Read selectedValue
  }

  runApp(const MyAppWrapper());
}

void firstinstall() async{
  // Check if this is the first run after installation
  final prefs = await SharedPreferences.getInstance();
  bool isFirstRun = prefs.getBool('first_run') ?? true;

  if (isFirstRun) {
    // Clear secure storage as this indicates a fresh install
    final storage = FlutterSecureStorage();
    await storage.deleteAll();

    String? isSignedUp=await storage.read(key: 'user_signup');
    print('mohit is cool $isSignedUp');
    // Set first_run to false
    await prefs.setBool('first_run', false);
  }
}

class AppUpdateService {
  // Make this a singleton for easy access
  static final AppUpdateService _instance = AppUpdateService._internal();
  factory AppUpdateService() => _instance;
  AppUpdateService._internal();

  // Store the package info
  PackageInfo? _packageInfo;

  // Method to get the package info (cached)
  Future<PackageInfo> getPackageInfo() async {
    if (_packageInfo == null) {
      _packageInfo = await PackageInfo.fromPlatform();
    }
    return _packageInfo!;
  }

  Future<void> checkAppVersion(BuildContext context) async {
    try {
      // Get current app version
      PackageInfo packageInfo = await PackageInfo.fromPlatform();
      String currentVersion = packageInfo.version;
      String platform = Theme.of(context).platform == TargetPlatform.iOS ? 'ios' : 'android';
      print('checking veesion');
      // Fetch latest version from your backend
      final response = await http.get(
          Uri.parse('${Config().apiDomain}/app-version?platform=$platform'),
          headers: {
            'Content-Type': 'application/json',
          }
      );

      if (response.statusCode == 200) {
        print(response.body);
        final versionData = json.decode(response.body);
        String latestVersion = versionData['latest_version'];
        bool isForceUpdate = versionData['force_update'] ?? false;
        String storeUrl = versionData['update_url']; // Get store URL from backend

        // Compare versions
        if (isUpdateRequired(currentVersion, latestVersion)) {
          _showUpdateDialog(context, latestVersion, isForceUpdate, storeUrl);
        }
      }
    } catch (e) {
      print('Version check error: $e');
    }
  }

  bool isUpdateRequired(String currentVersion, String latestVersion) {
    List<String> currentParts = currentVersion.split('.');
    List<String> latestParts = latestVersion.split('.');

    for (int i = 0; i < currentParts.length; i++) {
      int current = int.parse(currentParts[i]);
      int latest = int.parse(latestParts[i]);

      if (latest > current) return true;
      if (current > latest) return false;
    }

    return false;
  }

  void _showUpdateDialog(BuildContext context, String latestVersion, bool isForceUpdate, String storeUrl) {
    showDialog(
      context: context,
      barrierDismissible: !isForceUpdate,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
        ),
        elevation: 0,
        backgroundColor: Colors.transparent,
        child: Container(
          padding: EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.rectangle,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black26,
                blurRadius: 10.0,
                offset: Offset(0.0, 10.0),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Color(0xffe5195e).withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.system_update,
                  color: Color(0xffe5195e),
                  size: 42,
                ),
              ),
              SizedBox(height: 16),
              Text(
                'Update Available',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'A new version ($latestVersion) of the app is available.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w400,
                ),
              ),
              SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (!isForceUpdate)
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: ElevatedButton.styleFrom(
                          foregroundColor: Colors.grey[800],
                          backgroundColor: Colors.grey[200],
                          padding: EdgeInsets.symmetric(vertical: 12),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: Text(
                          'Later',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                    ),
                  if (!isForceUpdate) SizedBox(width: 16),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        launchUrl(
                          Uri.parse(storeUrl),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        foregroundColor: Colors.white,
                        backgroundColor: Color(0xffe5195e),
                        padding: EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Update Now',
                        style: TextStyle(fontSize: 16),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// New wrapper class to provide MaterialApp with proper localization
class MyAppWrapper extends StatelessWidget {
  const MyAppWrapper({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PrimeStage',
      navigatorKey: navigatorKey,
      theme: ThemeData(
        scaffoldBackgroundColor: Colors.white,
        useMaterial3: true,
        progressIndicatorTheme: const ProgressIndicatorThemeData(
          color: Color(0xffe5195e),
          circularTrackColor: Color(0xffe5195e),
        ),
        cardTheme: CardTheme(
          color: Color(0xFFFEFEFE),
          shadowColor: Color(0xFFE9E8E6).withOpacity(0.4),
          surfaceTintColor: Colors.transparent,
          elevation: 3,
          margin: EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          clipBehavior: Clip.antiAlias,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFFEFEFE),
          foregroundColor: Color(0xFFFEFEFE),
          elevation: 0,
          scrolledUnderElevation: 0,
          shadowColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          systemOverlayStyle: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Brightness.dark,
            statusBarBrightness: Brightness.light,
          ),
          iconTheme: IconThemeData(color: Colors.white),
          actionsIconTheme: IconThemeData(color: Colors.white),
          centerTitle: true,
          titleSpacing: NavigationToolbar.kMiddleSpacing,
          toolbarHeight: kToolbarHeight,
          toolbarTextStyle: TextStyle(color: Colors.white),
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 20),
        ),
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.white)
            .copyWith(background: Colors.white),
      ),
      // Add these properties for localization
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en'), // English
        // Add other locales your app supports
      ],
      home: const MyApp(),
    );
  }
}

// Modified MyApp to no longer create another MaterialApp
class MyApp extends StatefulWidget {
  const MyApp({Key? key}) : super(key: key);

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  late Connectivity _connectivity;
  ConnectivityResult _connectivityStatus = ConnectivityResult.none;
  bool _isDialogShowing = false;

  @override
  void initState() {
    super.initState();
    FlutterNativeSplash.remove();
    _connectivity = Connectivity();
    _initConnectivity();

    // Add version check after connectivity initialization
    WidgetsBinding.instance.addPostFrameCallback((_) {
      print('version check');
      AppUpdateService().checkAppVersion(context);
    });

    // Subscribe to connectivity changes
    connectivitySubscription = _connectivity.onConnectivityChanged.listen(
          (List<ConnectivityResult> results) {
        if (results.isNotEmpty) {
          setState(() {
            _connectivityStatus = results.first;
          });
          _showConnectivitySnackbar(results.first);
        }
      },
    );
  }

  void _handleConnectivityChange(ConnectivityResult result) {
    if (result == ConnectivityResult.none) {
      _showNoInternetDialog();
    } else {
      _dismissNoInternetDialog();
    }
  }

  void _showNoInternetDialog() {
    if (!_isDialogShowing && navigatorKey.currentContext != null) {
      _isDialogShowing = true;
      showDialog(
        context: navigatorKey.currentContext!,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return WillPopScope(
            onWillPop: () async => false,  // Prevents back button dismissal
            child: AlertDialog(
              // ... dialog content ...
            ),
          );
        },
      );
    }
  }

  void _dismissNoInternetDialog() {
    if (_isDialogShowing && navigatorKey.currentContext != null) {
      Navigator.of(navigatorKey.currentContext!).pop();
      _isDialogShowing = false;
    }
  }

  Future<void> _initConnectivity() async {
    try {
      final List<ConnectivityResult> results = await _connectivity.checkConnectivity();
      setState(() {
        _connectivityStatus = results.isNotEmpty ? results.first : ConnectivityResult.none;
      });
      // _showConnectivitySnackbar(result);
    } catch (e) {
      print('Failed to get connectivity status: $e');
    }
  }

  void _showConnectivitySnackbar(ConnectivityResult result) {
    String message;
    Color color;

    switch (result) {
      case ConnectivityResult.mobile:
        message = 'Connected to Mobile Network';
        color = Colors.green;
        break;
      case ConnectivityResult.wifi:
        message = 'Connected to Wi-Fi';
        color = Colors.green;
        break;
      case ConnectivityResult.none:
        message = 'No internet connection';
        color = Colors.red;
        break;
      default:
        message = 'Connectivity status unknown';
        color = Colors.grey;
    }

    if (navigatorKey.currentContext != null) {
      ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: color,
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  @override
  void dispose() {
    connectivitySubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Return the home page directly, not wrapped in another MaterialApp
    return _getHomePage();
  }

  Widget _getHomePage() {
    if (!authorised) {
      return Scene(); // Load login scene if not authorised
    }
    if (selectedValue == 'hire') {
      return BottomNav();
    } else if (selectedValue == 'solo_artist' || selectedValue == 'team') {
      return BottomNavart(data: {});
    } else {
      return Scene();
    }
  }
}