import 'package:url_launcher/url_launcher.dart';
import '../utils/qr_parser.dart';

class UrlService {
  static bool isUrl(String text) => QrParser.isWebUrl(text);

  static Future<bool> openUrl(String url) async {
    final uri = QrParser.parseWebUrl(url);
    if (uri == null) return false;
    return launchExternalUri(uri);
  }

  static Future<bool> launchExternalUri(Uri uri) async {
    try {
      return await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      return false;
    }
  }
}
