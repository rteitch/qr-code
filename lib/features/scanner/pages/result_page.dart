import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/services/url_service.dart';
import '../../../core/utils/constants.dart';
import '../../../core/utils/qr_parser.dart';

class ResultPage extends StatefulWidget {
  final String content;
  final String type;

  const ResultPage({
    super.key,
    required this.content,
    required this.type,
  });

  @override
  State<ResultPage> createState() => _ResultPageState();
}

class _ResultPageState extends State<ResultPage> {
  bool _obscureWifiPassword = true;

  void _copyText(String text, {String message = AppStrings.copied}) {
    Clipboard.setData(ClipboardData(text: text));
    _showFeedback(message, isSuccess: true);
  }

  void _showFeedback(String message, {bool isSuccess = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              isSuccess ? AppConstants.successColor : AppConstants.cardDark,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
  }

  Future<void> _launchUri(Uri uri, {Uri? fallbackUri}) async {
    var launched = await UrlService.launchExternalUri(uri);
    if (!launched && fallbackUri != null) {
      launched = await UrlService.launchExternalUri(fallbackUri);
    }
    if (!launched) {
      _showFeedback(AppStrings.cannotOpenAction);
    }
  }

  @override
  Widget build(BuildContext context) {
    final content = widget.content;
    final detectedType =
        widget.type.isEmpty ? QrParser.detectType(content) : widget.type;
    final typeColor = _getTypeColor(detectedType);

    final webUrl = QrParser.parseWebUrl(content);
    final wifi = detectedType == 'WIFI' ? QrParser.parseWifi(content) : null;
    final phone = detectedType == 'PHONE' ? QrParser.parsePhone(content) : null;
    final email = detectedType == 'EMAIL' ? QrParser.parseEmail(content) : null;
    final sms = detectedType == 'SMS' ? QrParser.parseSms(content) : null;
    final location =
        detectedType == 'LOCATION' ? QrParser.parseLocation(content) : null;
    final contact =
        detectedType == 'CONTACT' ? QrParser.parseContact(content) : null;

    final smartActions = _buildSmartActions(
      webUrl: webUrl,
      wifi: wifi,
      phone: phone,
      email: email,
      sms: sms,
      location: location,
      contact: contact,
    );

    return Scaffold(
      backgroundColor: AppConstants.darkBg,
      appBar: AppBar(
        backgroundColor: AppConstants.darkBg,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => context.pop(),
        ),
        title: const Text(
          AppStrings.qrResult,
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.18),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: typeColor),
                    ),
                    child: Text(
                      detectedType,
                      style: TextStyle(
                        color: typeColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  if (webUrl != null) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        webUrl.host,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              if (wifi != null) ...[
                _buildWifiCard(wifi),
                const SizedBox(height: 14),
              ] else if (contact != null) ...[
                _buildInfoCard([
                  if (contact.name != null) ('Nama', contact.name!),
                  if (contact.organization != null)
                    ('Organisasi', contact.organization!),
                  if (contact.phone != null) ('Telepon', contact.phone!),
                  if (contact.email != null) ('Email', contact.email!),
                ]),
                const SizedBox(height: 14),
              ] else if (email != null) ...[
                _buildInfoCard([
                  ('Tujuan', email.address),
                  if (email.subject != null && email.subject!.isNotEmpty)
                    ('Subjek', email.subject!),
                  if (email.body != null && email.body!.isNotEmpty)
                    ('Pesan', email.body!),
                ]),
                const SizedBox(height: 14),
              ] else if (sms != null) ...[
                _buildInfoCard([
                  ('Nomor', sms.number),
                  if (sms.body != null && sms.body!.isNotEmpty)
                    ('Pesan', sms.body!),
                ]),
                const SizedBox(height: 14),
              ] else if (location != null) ...[
                _buildInfoCard([
                  ('Koordinat', '${location.latitude}, ${location.longitude}'),
                  if (location.query != null && location.query!.isNotEmpty)
                    ('Lokasi', location.query!),
                ]),
                const SizedBox(height: 14),
              ],
              // Raw content box
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppConstants.cardDark,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white12),
                ),
                child: SelectableText(
                  content,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    height: 1.5,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              // Smart primary actions
              for (final action in smartActions) ...[
                action,
                const SizedBox(height: 12),
              ],
              // Copy + Share row
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: () => _copyText(content),
                        icon: const Icon(
                          Icons.copy,
                          size: 18,
                          color: AppConstants.primaryColor,
                        ),
                        label: const Text(
                          AppStrings.copy,
                          style: TextStyle(
                            color: AppConstants.primaryColor,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppConstants.primaryColor,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: OutlinedButton.icon(
                        onPressed: content.isEmpty
                            ? null
                            : () => Share.share(content),
                        icon: const Icon(
                          Icons.share,
                          size: 18,
                          color: AppConstants.accentCyan,
                        ),
                        label: const Text(
                          AppStrings.share,
                          style: TextStyle(
                            color: AppConstants.accentCyan,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppConstants.accentCyan,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Scan Again CTA
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => context.pop(),
                  icon: const Icon(Icons.qr_code_scanner, color: Colors.black),
                  label: const Text(
                    AppStrings.scanAgain,
                    style: TextStyle(
                      color: Colors.black,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppConstants.accentCyan,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildSmartActions({
    required Uri? webUrl,
    required WifiData? wifi,
    required String? phone,
    required EmailData? email,
    required SmsData? sms,
    required LocationData? location,
    required ContactData? contact,
  }) {
    final actions = <Widget>[];

    if (webUrl != null) {
      actions.add(
        _primaryActionButton(
          icon: Icons.open_in_browser,
          label: AppStrings.openUrl,
          onPressed: () => _launchUri(webUrl),
        ),
      );
    }

    if (wifi != null && wifi.password.isNotEmpty) {
      actions.add(
        _primaryActionButton(
          icon: Icons.password,
          label: AppStrings.copyPassword,
          onPressed: () => _copyText(
            wifi.password,
            message: 'Password Wi-Fi disalin ke clipboard',
          ),
        ),
      );
    }

    if (phone != null) {
      actions.add(
        _primaryActionButton(
          icon: Icons.phone,
          label: '${AppStrings.callNumber} $phone',
          onPressed: () => _launchUri(Uri(scheme: 'tel', path: phone)),
        ),
      );
    }

    if (email != null) {
      actions.add(
        _primaryActionButton(
          icon: Icons.email,
          label: AppStrings.sendEmail,
          onPressed: () => _launchUri(email.toUri()),
        ),
      );
    }

    if (sms != null) {
      actions.add(
        _primaryActionButton(
          icon: Icons.sms,
          label: AppStrings.sendSms,
          onPressed: () => _launchUri(sms.toUri()),
        ),
      );
    }

    if (location != null) {
      actions.add(
        _primaryActionButton(
          icon: Icons.map,
          label: AppStrings.openMaps,
          onPressed: () => _launchUri(
            location.toGeoUri(),
            fallbackUri: location.toMapsWebUri(),
          ),
        ),
      );
    }

    if (contact != null) {
      if (contact.phone != null && contact.phone!.isNotEmpty) {
        actions.add(
          _primaryActionButton(
            icon: Icons.phone,
            label: '${AppStrings.callNumber} ${contact.phone}',
            onPressed: () =>
                _launchUri(Uri(scheme: 'tel', path: contact.phone)),
          ),
        );
      }
      if (contact.email != null && contact.email!.isNotEmpty) {
        actions.add(
          _primaryActionButton(
            icon: Icons.email,
            label: '${AppStrings.sendEmail} (${contact.email})',
            onPressed: () =>
                _launchUri(Uri(scheme: 'mailto', path: contact.email)),
          ),
        );
      }
    }

    return actions;
  }

  Widget _primaryActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, color: Colors.white),
        label: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppConstants.primaryColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _buildWifiCard(WifiData wifi) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF66BB6A).withValues(alpha: 0.4),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildInfoRow('Nama Wi-Fi (SSID)', wifi.ssid.isEmpty ? '-' : wifi.ssid),
          const Divider(color: Colors.white12, height: 20),
          _buildInfoRow('Keamanan', wifi.security),
          if (wifi.password.isNotEmpty) ...[
            const Divider(color: Colors.white12, height: 20),
            Row(
              children: [
                Expanded(
                  child: _buildInfoRow(
                    'Password',
                    _obscureWifiPassword
                        ? '•' * wifi.password.length.clamp(6, 16)
                        : wifi.password,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(
                    () => _obscureWifiPassword = !_obscureWifiPassword,
                  ),
                  icon: Icon(
                    _obscureWifiPassword
                        ? Icons.visibility_outlined
                        : Icons.visibility_off_outlined,
                    color: Colors.white70,
                    size: 20,
                  ),
                  tooltip: _obscureWifiPassword
                      ? 'Tampilkan password'
                      : 'Sembunyikan password',
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoCard(List<(String, String)> rows) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppConstants.cardDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0) const Divider(color: Colors.white12, height: 20),
            _buildInfoRow(rows[i].$1, rows[i].$2),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        SelectableText(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Color _getTypeColor(String type) {
    switch (type) {
      case 'URL':
        return const Color(0xFF42A5F5);
      case 'WIFI':
        return const Color(0xFF66BB6A);
      case 'EMAIL':
        return const Color(0xFFEF5350);
      case 'PHONE':
        return const Color(0xFFAB47BC);
      case 'SMS':
        return const Color(0xFFFFA726);
      case 'CONTACT':
        return const Color(0xFF26C6DA);
      case 'LOCATION':
        return const Color(0xFF9CCC65);
      default:
        return const Color(0xFF78909C);
    }
  }
}
