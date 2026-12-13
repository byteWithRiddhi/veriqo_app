import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veriqo_app/main.dart';
import 'package:veriqo_app/repositories/api_product_repository.dart';
import 'package:veriqo_app/services/api_client.dart';
import 'package:veriqo_app/services/auth_service.dart';
import 'package:veriqo_app/services/backend_sync_service.dart';
import 'package:veriqo_app/services/secure_storage_service.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  AuthService buildMockAuthService({
    required InMemorySecureStore store,
    required Future<http.Response> Function(http.Request) handler,
  }) {
    return AuthService(
      apiClient: ApiClient(httpClient: MockClient(handler)),
      secureStorage: SecureStorageService(store: store),
    );
  }

  testWidgets('Unauthenticated Splash routes to Sign In and validates inputs', (
    WidgetTester tester,
  ) async {
    final store = InMemorySecureStore();
    final authService = buildMockAuthService(
      store: store,
      handler: (req) async => http.Response('{}', 404),
    );

    final noopClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('{}', 404)),
    );

    await tester.pumpWidget(
      VeriqoApp(
        splashDuration: const Duration(milliseconds: 50),
        authService: authService,
        apiRepository: ApiProductRepository(apiClient: noopClient),
        syncService: BackendSyncService(apiClient: noopClient),
      ),
    );

    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Veriqo'), findsOneWidget);
    expect(find.text('Sign In'), findsWidgets);

    // Submit empty form -> validation messages
    await tester.tap(find.widgetWithText(FilledButton, 'Sign In'));
    await tester.pumpAndSettle();

    expect(find.text('Email is required.'), findsOneWidget);
    expect(find.text('Password is required.'), findsOneWidget);
  });

  testWidgets('Full Sign Up -> Sign In -> Home -> Logout flow with JWT', (
    WidgetTester tester,
  ) async {
    final store = InMemorySecureStore();
    final authService = buildMockAuthService(
      store: store,
      handler: (req) async {
        if (req.url.path.endsWith('/auth/register')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'user': {
                  'user_id': 1,
                  'name': 'Rohan Verma',
                  'email': 'rohan@veriqo.edu',
                  'mobile': '9876543210',
                  'address': 'Pune',
                },
              },
            }),
            201,
          );
        }
        if (req.url.path.endsWith('/auth/login')) {
          return http.Response(
            jsonEncode({
              'success': true,
              'data': {
                'access_token': 'jwt_test_token_123',
                'token_type': 'Bearer',
                'expires_in': 86400,
                'user': {
                  'user_id': 1,
                  'name': 'Rohan Verma',
                  'email': 'rohan@veriqo.edu',
                  'mobile': '9876543210',
                  'address': 'Pune',
                },
              },
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'success': false,
            'error': {'code': 'NOT_FOUND', 'message': 'Not found'},
          }),
          404,
        );
      },
    );

    final noopClient = ApiClient(
      httpClient: MockClient((_) async => http.Response('{}', 404)),
    );

    await tester.pumpWidget(
      VeriqoApp(
        splashDuration: const Duration(milliseconds: 50),
        authService: authService,
        apiRepository: ApiProductRepository(apiClient: noopClient),
        syncService: BackendSyncService(apiClient: noopClient),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    await tester.pumpAndSettle();

    // Navigate to Sign Up
    final createAccountLink = find.text('Create Account');
    await tester.ensureVisible(createAccountLink);
    await tester.tap(createAccountLink);
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Full Name *'),
      'Rohan Verma',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email Address *'),
      'rohan@veriqo.edu',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Mobile Number *'),
      '9876543210',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password *'),
      'Password1',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Confirm Password *'),
      'Password1',
    );

    final createBtn = find.widgetWithText(FilledButton, 'Create Account');
    await tester.ensureVisible(createBtn);
    await tester.tap(createBtn);
    await tester.pumpAndSettle();

    // Back on Sign In with prefilled email; wait for SnackBar to dismiss cleanly
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Welcome to Veriqo'), findsOneWidget);
    final pwdField = find.widgetWithText(TextFormField, 'Password');
    await tester.ensureVisible(pwdField);
    await tester.enterText(pwdField, 'Password1');
    final signInBtn = find.widgetWithText(FilledButton, 'Sign In');
    await tester.ensureVisible(signInBtn);
    await tester.tap(signInBtn);
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    // ignore: avoid_print
    print('Explore: ${find.text('Explore Catalogue').evaluate().length}, Welcome: ${find.text('Welcome to Veriqo').evaluate().length}, Spinners: ${find.byType(CircularProgressIndicator).evaluate().length}, BottomNav: ${find.byType(NavigationBar).evaluate().length}');

    // Should be on Home now and JWT saved in secure store (rememberMe defaults true)
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(
      await store.read('veriqo_jwt_access_token'),
      'jwt_test_token_123',
    );

    // Go to Profile and Logout
    await tester.tap(find.text('Profile'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Authenticated Session (JWT Active)'), findsOneWidget);
    expect(find.text('Rohan Verma'), findsOneWidget);

    final logoutBtn = find.text('Log Out');
    await tester.drag(find.byType(ListView).last, const Offset(0, -600));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    await tester.ensureVisible(logoutBtn);
    await tester.tap(logoutBtn);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.widgetWithText(FilledButton, 'Confirm'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Back on Sign In and token cleared
    expect(find.text('Welcome to Veriqo'), findsOneWidget);
    expect(await store.read('veriqo_jwt_access_token'), isNull);
  });
}
