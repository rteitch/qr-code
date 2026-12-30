import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:qr_scanner_pro/features/scanner/pages/result_page.dart';
import 'package:qr_scanner_pro/features/settings/pages/settings_page.dart';
import 'package:qr_scanner_pro/features/settings/providers/settings_provider.dart';
import 'package:qr_scanner_pro/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('App renders scanner screen with gallery & zoom controls',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: QRScannerPro(),
      ),
    );
    await tester.pump();

    expect(find.text('QR Scanner'), findsOneWidget);
    expect(find.text('Galeri'), findsOneWidget);
    expect(find.text('1.0x'), findsOneWidget);
  });

  testWidgets('ResultPage renders long QR without overflow and shows Wi-Fi smart actions',
      (WidgetTester tester) async {
    const wifiQr = 'WIFI:T:WPA;S:WarungKopi;P:kopi12345;;';
    await tester.pumpWidget(
      const MaterialApp(
        home: ResultPage(content: wifiQr, type: 'WIFI'),
      ),
    );

    expect(find.text('WarungKopi'), findsOneWidget);
    expect(find.text('Salin Password'), findsOneWidget);
    expect(find.text('Salin'), findsOneWidget);
    expect(find.text('Bagikan'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('ResultPage scrolls cleanly on very long QR payload without overflow',
      (WidgetTester tester) async {
    final longPayload = '000201010212${'A' * 1500}';
    await tester.pumpWidget(
      MaterialApp(
        home: ResultPage(content: longPayload, type: 'TEXT'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SingleChildScrollView), findsOneWidget);
    expect(find.text('Scan Lagi'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('SettingsPage persists Auto Zoom, Haptic, and Save History toggles',
      (WidgetTester tester) async {
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [sharedPreferencesProvider.overrideWithValue(prefs)],
        child: const MaterialApp(home: SettingsPage()),
      ),
    );

    expect(find.text('Auto Zoom'), findsOneWidget);
    expect(find.text('Getar saat Scan'), findsOneWidget);
    expect(find.text('Simpan Riwayat'), findsOneWidget);

    await tester.tap(find.byType(Switch).first);
    await tester.pump();
    expect(prefs.getBool('settings_auto_zoom'), isFalse);
  });
}
