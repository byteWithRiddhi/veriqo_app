import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:veriqo_app/main.dart';
import 'package:veriqo_app/services/auth_service.dart';
import 'package:veriqo_app/services/secure_storage_service.dart';
import 'package:veriqo_app/widgets/product_card.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'Full navigation smoke test: Splash -> Offline Demo -> Home -> Search -> Details',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        VeriqoApp(
          splashDuration: const Duration(milliseconds: 100),
          initialOfflineDemoMode: true,
          authService: AuthService(
            secureStorage: SecureStorageService(store: InMemorySecureStore()),
          ),
        ),
      );

      // Verify splash screen elements
      expect(find.text('Veriqo'), findsOneWidget);
      expect(
        find.text('See beyond the stars. Shop with intelligence.'),
        findsOneWidget,
      );

      // Advance clock past splash timer
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump();
      await tester.pumpAndSettle();

      // Verify main bottom navigation destinations
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Search'), findsOneWidget);
      expect(find.text('Compare'), findsOneWidget);
      expect(find.text('Saved'), findsOneWidget);
      expect(find.text('Profile'), findsOneWidget);

      // Verify Home screen key components visible initially
      expect(find.text('Featured Intelligence Picks'), findsOneWidget);
      expect(find.text('Explore Catalogue'), findsOneWidget);

      // Switch to Search tab
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();
      expect(find.text('All Categories'), findsOneWidget);
      expect(find.text('Showing 20 products'), findsOneWidget);

      // Switch to Compare tab
      await tester.tap(find.text('Compare'));
      await tester.pumpAndSettle();
      expect(find.text('Compare Products Side-by-Side'), findsOneWidget);

      // Switch to Saved tab
      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(find.text('No Saved Products Yet'), findsOneWidget);

      // Switch to Profile tab
      await tester.tap(find.text('Profile'));
      await tester.pumpAndSettle();
      expect(find.text('Aspect Importance Priorities'), findsOneWidget);

      // Return to Search tab
      await tester.tap(find.text('Search'));
      await tester.pumpAndSettle();

      // Tap on the top part of the first visible product card to avoid the bottom navigation bar
      final firstCard = find.byType(ProductCard).first;
      expect(firstCard, findsOneWidget);
      final tapTarget = tester.getTopLeft(firstCard) + const Offset(30, 40);
      await tester.tapAt(tapTarget);
      await tester.pumpAndSettle();

      // Verify Product Details page elements
      expect(find.text('Personalised Suitability Score'), findsOneWidget);

      // Scroll down to see aspect breakdown
      await tester.drag(find.byType(ListView), const Offset(0, -350));
      await tester.pumpAndSettle();
      expect(find.text('Aspect-Based Sentiment Breakdown'), findsOneWidget);
    },
  );
}
