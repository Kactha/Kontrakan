import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'config/supabase_config.dart';
import 'data/mock_data.dart';
import 'models/auth_session.dart';
import 'screens/chat_list_screen.dart';
import 'screens/community_screen.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/map_screen.dart';
import 'screens/my_bookings_screen.dart';
import 'screens/owner_dashboard_screen.dart';
import 'services/supabase_service.dart';
import 'theme/app_theme.dart';

/// Named route definitions & role-based access guard for protected routes.
class AppRoutes {
  static const String login = '/login';
  static const String buyer = '/buyer';
  static const String buyerChat = '/buyer/chat';
  static const String owner = '/owner';
  static const String ownerChat = '/owner/chat';
  static const String ownerProfile = '/owner/profile';
  static const String ownerSettings = '/owner/settings';

  static String homeForRole(UserRole role) =>
      role == UserRole.owner ? owner : buyer;

  /// Resolves the allowed route for the given [session].
  /// Unauthenticated users attempting protected routes are redirected to `/login`.
  /// Cross-role access (buyer -> `/owner*` or owner -> `/buyer*`) is redirected to the user's home route.
  static String resolveAuthorizedRoute(String? requested, UserSession? session) {
    final target = (requested == null || requested.isEmpty || requested == '/')
        ? login
        : requested;

    if (session == null) {
      return login;
    }

    if (target == login) {
      return homeForRole(session.role);
    }

    final isOwnerRoute = target.startsWith(owner);
    final isBuyerRoute = target.startsWith(buyer);

    if (isOwnerRoute && session.role != UserRole.owner) {
      return buyer;
    }
    if (isBuyerRoute && session.role != UserRole.buyer) {
      return owner;
    }

    return target;
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  SupabaseConfig.load();
  MockData.loadFromStorage();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const KontrakInApp());
}

class KontrakInApp extends StatefulWidget {
  const KontrakInApp({super.key});

  @override
  State<KontrakInApp> createState() => _KontrakInAppState();
}

class _KontrakInAppState extends State<KontrakInApp> {
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  UserSession? _activeSession;
  bool _isCheckingSession = false;

  @override
  void initState() {
    super.initState();
    _activeSession = MockData.currentSession;
    _bootstrapAuth();
  }

  Future<void> _bootstrapAuth() async {
    MockData.syncKontrakanFromSupabase();
    if (!SupabaseConfig.isConfigured || SupabaseConfig.accessToken == null) {
      return;
    }
    setState(() => _isCheckingSession = true);
    final verified = await SupabaseService.verifyOrRefreshSession();
    if (!mounted) return;
    setState(() {
      _activeSession = verified;
      _isCheckingSession = false;
    });
    if (verified == null) {
      MockData.saveSession(null);
      _navKey.currentState?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
    } else {
      MockData.saveSession(verified);
      MockData.syncChatsFromSupabase(verified);
      _navKey.currentState?.pushNamedAndRemoveUntil(
        AppRoutes.homeForRole(verified.role),
        (_) => false,
      );
    }
  }

  void _handleLoginSuccess(UserSession session) {
    MockData.saveSession(session);
    MockData.syncKontrakanFromSupabase();
    MockData.syncChatsFromSupabase(session);
    setState(() => _activeSession = session);
    _navKey.currentState?.pushNamedAndRemoveUntil(
      AppRoutes.homeForRole(session.role),
      (_) => false,
    );
  }

  void _handleLogout() {
    SupabaseService.signOut();
    MockData.saveSession(null);
    setState(() => _activeSession = null);
    _navKey.currentState?.pushNamedAndRemoveUntil(AppRoutes.login, (_) => false);
  }

  Widget _wrapFrame(Widget child) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final bool isDesktop = constraints.maxWidth > 650;
        if (isDesktop) {
          return Scaffold(
            backgroundColor: const Color(0xFFF1F5F9),
            body: Center(
              child: Container(
                constraints: const BoxConstraints(maxWidth: 440, maxHeight: 900),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: AppTheme.border, width: 1.5),
                  color: AppTheme.surface,
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22),
                  child: child,
                ),
              ),
            ),
          );
        }
        return child;
      },
    );
  }

  Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    if (_isCheckingSession) {
      return MaterialPageRoute(
        settings: settings,
        builder: (_) => _wrapFrame(const _AuthLoadingScreen()),
      );
    }

    final resolved =
        AppRoutes.resolveAuthorizedRoute(settings.name, _activeSession);
    final session = _activeSession;

    if (resolved == AppRoutes.login || session == null) {
      return MaterialPageRoute(
        settings: const RouteSettings(name: AppRoutes.login),
        builder: (_) => _wrapFrame(
          LoginScreen(onLoginSuccess: _handleLoginSuccess),
        ),
      );
    }

    if (resolved == AppRoutes.buyerChat && session.role == UserRole.buyer) {
      return MaterialPageRoute(
        settings: const RouteSettings(name: AppRoutes.buyerChat),
        builder: (_) => _wrapFrame(ChatListScreen(session: session)),
      );
    }

    if (resolved.startsWith(AppRoutes.owner) && session.role == UserRole.owner) {
      final initialTab = switch (resolved) {
        AppRoutes.ownerChat => 1,
        AppRoutes.ownerProfile => 2,
        AppRoutes.ownerSettings => 3,
        _ => 0,
      };
      return MaterialPageRoute(
        settings: RouteSettings(name: resolved),
        builder: (_) => _wrapFrame(
          OwnerDashboardScreen(
            session: session,
            onLogout: _handleLogout,
            initialTab: initialTab,
          ),
        ),
      );
    }

    return MaterialPageRoute(
      settings: const RouteSettings(name: AppRoutes.buyer),
      builder: (_) => _wrapFrame(
        BuyerShellScreen(
          session: session,
          onLogout: _handleLogout,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final initialRoute = _activeSession == null
        ? AppRoutes.login
        : AppRoutes.homeForRole(_activeSession!.role);

    return MaterialApp(
      navigatorKey: _navKey,
      title: 'KontrakanKita - Manajemen & Sewa Kontrakan',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      initialRoute: initialRoute,
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

class _AuthLoadingScreen extends StatelessWidget {
  const _AuthLoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: AppTheme.background,
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: AppTheme.primary),
            SizedBox(height: 14),
            Text(
              'Memverifikasi sesi Supabase Auth...',
              style: TextStyle(fontSize: 13, color: AppTheme.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}

class BuyerShellScreen extends StatefulWidget {
  final UserSession session;
  final VoidCallback onLogout;

  const BuyerShellScreen({
    super.key,
    required this.session,
    required this.onLogout,
  });

  @override
  State<BuyerShellScreen> createState() => _BuyerShellScreenState();
}

class _BuyerShellScreenState extends State<BuyerShellScreen> {
  int _currentIndex = 0;

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    Widget currentScreen;
    switch (_currentIndex) {
      case 0:
        currentScreen = HomeScreen(
          session: widget.session,
          onNavigateTab: _onTabTapped,
          onLogout: widget.onLogout,
        );
        break;
      case 1:
        currentScreen = const MapScreen();
        break;
      case 2:
        currentScreen = const CommunityScreen();
        break;
      case 3:
        currentScreen = ChatListScreen(session: widget.session);
        break;
      case 4:
        currentScreen = const MyBookingsScreen();
        break;
      default:
        currentScreen = HomeScreen(
          session: widget.session,
          onNavigateTab: _onTabTapped,
          onLogout: widget.onLogout,
        );
    }

    return Scaffold(
      body: currentScreen,
      bottomNavigationBar: ValueListenableBuilder<int>(
        valueListenable: MockData.version,
        builder: (context, _, _) {
          final unreadChats = MockData.totalUnreadChatsFor(UserRole.buyer);
          return Container(
            decoration: const BoxDecoration(
              color: AppTheme.surface,
              border: Border(
                top: BorderSide(color: AppTheme.border, width: 1),
              ),
            ),
            child: SafeArea(
              child: BottomNavigationBar(
                currentIndex: _currentIndex,
                onTap: _onTabTapped,
                type: BottomNavigationBarType.fixed,
                backgroundColor: AppTheme.surface,
                selectedItemColor: AppTheme.primary,
                unselectedItemColor: AppTheme.textSecondary,
                selectedFontSize: 10,
                unselectedFontSize: 10,
                selectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
                unselectedLabelStyle:
                    const TextStyle(fontWeight: FontWeight.w400),
                elevation: 0,
                items: [
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.home_outlined),
                    activeIcon: Icon(Icons.home),
                    label: 'Eksplor',
                  ),
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.location_on_outlined),
                    activeIcon: Icon(Icons.location_on),
                    label: 'Lokasi',
                  ),
                  const BottomNavigationBarItem(
                    icon: Icon(Icons.groups_outlined),
                    activeIcon: Icon(Icons.groups),
                    label: 'Komunitas',
                  ),
                  BottomNavigationBarItem(
                    icon: unreadChats > 0
                        ? Badge(
                            label: Text('$unreadChats'),
                            backgroundColor: AppTheme.primary,
                            textColor: Colors.white,
                            child: const Icon(Icons.chat_outlined),
                          )
                        : const Icon(Icons.chat_outlined),
                    activeIcon: unreadChats > 0
                        ? Badge(
                            label: Text('$unreadChats'),
                            backgroundColor: AppTheme.primary,
                            textColor: Colors.white,
                            child: const Icon(Icons.chat),
                          )
                        : const Icon(Icons.chat),
                    label: 'Chat',
                  ),
                  BottomNavigationBarItem(
                    icon: Badge(
                      label: Text(
                        '${MockData.mySurveys.length + MockData.myHolds.length}',
                      ),
                      backgroundColor: AppTheme.primary,
                      textColor: Colors.white,
                      child: const Icon(Icons.bookmark_outline),
                    ),
                    activeIcon: Badge(
                      label: Text(
                        '${MockData.mySurveys.length + MockData.myHolds.length}',
                      ),
                      backgroundColor: AppTheme.primary,
                      textColor: Colors.white,
                      child: const Icon(Icons.bookmark),
                    ),
                    label: 'Jadwal Saya',
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
