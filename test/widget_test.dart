import 'package:flutter_test/flutter_test.dart';
import 'package:mavora/main.dart';

void main() {
  testWidgets('MAVORA splash screen test', (WidgetTester tester) async {
    // Buka aplikasi
    await tester.pumpWidget(const MavoraApp());

    // Pastikan splash screen muncul
    expect(find.byType(SplashScreen), findsOneWidget);

    // Lewati timer splash screen 2 detik
    await tester.pump(const Duration(seconds: 2));

    // Selesaikan animasi perpindahan halaman
    await tester.pumpAndSettle();

    // Pastikan halaman login muncul
    expect(find.byType(AuthPage), findsOneWidget);
  });
}
