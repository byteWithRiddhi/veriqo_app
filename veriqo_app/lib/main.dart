import 'package:material_ui/material_ui.dart';
import 'package:veriqo_app/repositories/api_product_repository.dart';
import 'package:veriqo_app/repositories/mock_product_repository.dart';
import 'package:veriqo_app/repositories/product_repository.dart';
import 'package:veriqo_app/screens/splash_screen.dart';
import 'package:veriqo_app/services/app_state.dart';
import 'package:veriqo_app/services/auth_service.dart';
import 'package:veriqo_app/services/backend_sync_service.dart';
import 'package:veriqo_app/theme/app_theme.dart';

void main() {
  runApp(VeriqoApp());
}

/// Root widget for the Veriqo application.
///
/// Accepts optional [repository], [authService], and [initialOfflineDemoMode]
/// so tests and backend integration can inject dependencies cleanly.
class VeriqoApp extends StatefulWidget {
  VeriqoApp({
    super.key,
    ProductRepository? repository,
    this.authService,
    this.apiRepository,
    this.syncService,
    this.initialOfflineDemoMode = false,
    this.splashDuration = const Duration(milliseconds: 1800),
  }) : repository = repository ?? MockProductRepository();

  final ProductRepository repository;
  final AuthService? authService;
  final ApiProductRepository? apiRepository;
  final BackendSyncService? syncService;
  final bool initialOfflineDemoMode;
  final Duration splashDuration;

  @override
  State<VeriqoApp> createState() => _VeriqoAppState();
}

class _VeriqoAppState extends State<VeriqoApp> {
  late final AppState _appState;

  @override
  void initState() {
    super.initState();
    _appState = AppState(
      repository: widget.repository,
      authService: widget.authService,
      apiRepository: widget.apiRepository,
      syncService: widget.syncService,
      initialOfflineDemoMode: widget.initialOfflineDemoMode,
    );
    _appState.loadProducts();
  }

  @override
  void dispose() {
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return VeriqoScope(
      appState: _appState,
      child: MaterialApp(
        title: 'Veriqo',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        home: SplashScreen(autoNavigateDelay: widget.splashDuration),
      ),
    );
  }
}
