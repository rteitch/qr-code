import 'package:flutter_test/flutter_test.dart';
import 'package:qr_scanner_pro/core/utils/qr_parser.dart';
import 'package:qr_scanner_pro/features/scanner/widgets/zoom_slider.dart';

void main() {
  group('QrParser.detectType & URL', () {
    test('detects http, https, and www URLs while rejecting unsafe/empty URLs', () {
      expect(QrParser.detectType('https://example.com/path?a=1'), 'URL');
      expect(QrParser.detectType('  http://openai.com  '), 'URL');
      expect(QrParser.detectType('www.google.com'), 'URL');
      expect(QrParser.parseWebUrl('www.google.com')?.toString(), 'https://www.google.com');

      expect(QrParser.detectType('https://'), 'TEXT');
      expect(QrParser.detectType('javascript:alert(1)'), 'TEXT');
      expect(QrParser.parseWebUrl('javascript:alert(1)'), isNull);
    });

    test('parses Wi-Fi QR including escaped delimiters', () {
      const raw = r'WIFI:T:WPA;S:Kantor\;Utama;P:Pass\:123\\ok;H:true;;';
      expect(QrParser.detectType(raw), 'WIFI');
      final wifi = QrParser.parseWifi(raw);
      expect(wifi, isNotNull);
      expect(wifi!.ssid, 'Kantor;Utama');
      expect(wifi.password, r'Pass:123\ok');
      expect(wifi.security, 'WPA');
      expect(wifi.hidden, isTrue);
    });

    test('parses phone, email, sms, location, and contacts', () {
      expect(QrParser.detectType('tel:+628123456789'), 'PHONE');
      expect(QrParser.parsePhone('tel:+628123456789'), '+628123456789');

      final email = QrParser.parseEmail('mailto:hi@example.com?subject=Halo&body=Tes');
      expect(email?.address, 'hi@example.com');
      expect(email?.subject, 'Halo');
      expect(email?.body, 'Tes');

      final matmsg = QrParser.parseEmail('MATMSG:TO:a@b.com;SUB:Info;BODY:Isi;;');
      expect(matmsg?.address, 'a@b.com');
      expect(matmsg?.subject, 'Info');
      expect(matmsg?.body, 'Isi');

      final sms = QrParser.parseSms('SMSTO:+628111:Halo dunia');
      expect(sms?.number, '+628111');
      expect(sms?.body, 'Halo dunia');

      final loc = QrParser.parseLocation('geo:-6.2088,106.8456?q=Jakarta');
      expect(loc?.latitude, -6.2088);
      expect(loc?.longitude, 106.8456);
      expect(loc?.query, 'Jakarta');

      const vcard = 'BEGIN:VCARD\nFN:Budi Santoso\nORG:PT Maju\nTEL:+62812\nEMAIL:budi@maju.id\nEND:VCARD';
      expect(QrParser.detectType(vcard), 'CONTACT');
      final contact = QrParser.parseContact(vcard);
      expect(contact?.name, 'Budi Santoso');
      expect(contact?.organization, 'PT Maju');
      expect(contact?.phone, '+62812');
      expect(contact?.email, 'budi@maju.id');
    });
  });

  group('ZoomSlider normalization', () {
    test('maps minZoom to 0.0 and maxZoom to 1.0 accurately', () {
      expect(ZoomSlider.toNormalizedScale(1.0, 1.0, 10.0), 0.0);
      expect(ZoomSlider.toNormalizedScale(5.5, 1.0, 10.0), 0.5);
      expect(ZoomSlider.toNormalizedScale(10.0, 1.0, 10.0), 1.0);
      expect(ZoomSlider.toNormalizedScale(0.5, 1.0, 10.0), 0.0);
      expect(ZoomSlider.toNormalizedScale(15.0, 1.0, 10.0), 1.0);
    });
  });
}
