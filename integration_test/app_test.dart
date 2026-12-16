import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:mavora/main.dart' as app;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  group('MAVORA Integration Test', () {
    testWidgets(
      'Aplikasi membuka halaman login dan memvalidasi form kosong',
      (WidgetTester tester) async {
        // Membuka aplikasi melalui entry point yang sama dengan aplikasi.
        app.main();

        // Menunggu splash screen selesai.
        await tester.pumpAndSettle(
          const Duration(seconds: 1),
        );

        await tester.pump(
          const Duration(seconds: 3),
        );

        await tester.pumpAndSettle();

        // Memastikan halaman login tampil.
        expect(find.text('Selamat datang'), findsOneWidget);
        expect(find.text('Masuk'), findsWidgets);
        expect(find.text('Lupa password?'), findsOneWidget);

        // Menekan tombol Masuk tanpa mengisi form.
        await tester.tap(find.text('Masuk').last);
        await tester.pumpAndSettle();

        // Memastikan aplikasi tetap berada di halaman login.
        expect(find.text('Selamat datang'), findsOneWidget);
      },
    );
  });
}
