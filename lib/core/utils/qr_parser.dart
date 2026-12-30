class WifiData {
  final String ssid;
  final String password;
  final String security;
  final bool hidden;

  const WifiData({
    required this.ssid,
    required this.password,
    required this.security,
    this.hidden = false,
  });
}

class EmailData {
  final String address;
  final String? subject;
  final String? body;

  const EmailData({
    required this.address,
    this.subject,
    this.body,
  });

  Uri toUri() {
    final params = <String, String>{};
    if (subject != null && subject!.isNotEmpty) params['subject'] = subject!;
    if (body != null && body!.isNotEmpty) params['body'] = body!;
    return Uri(
      scheme: 'mailto',
      path: address,
      queryParameters: params.isEmpty ? null : params,
    );
  }
}

class SmsData {
  final String number;
  final String? body;

  const SmsData({
    required this.number,
    this.body,
  });

  Uri toUri() {
    return Uri(
      scheme: 'sms',
      path: number,
      queryParameters: (body != null && body!.isNotEmpty) ? {'body': body!} : null,
    );
  }
}

class LocationData {
  final double latitude;
  final double longitude;
  final String? query;

  const LocationData({
    required this.latitude,
    required this.longitude,
    this.query,
  });

  Uri toGeoUri() {
    final coords = '$latitude,$longitude';
    return Uri(
      scheme: 'geo',
      path: coords,
      queryParameters: (query != null && query!.isNotEmpty) ? {'q': query!} : {'q': coords},
    );
  }

  Uri toMapsWebUri() {
    final q = (query != null && query!.isNotEmpty) ? query! : '$latitude,$longitude';
    return Uri.https('www.google.com', '/maps/search/', {'api': '1', 'query': q});
  }
}

class ContactData {
  final String? name;
  final String? phone;
  final String? email;
  final String? organization;

  const ContactData({
    this.name,
    this.phone,
    this.email,
    this.organization,
  });

  bool get hasAnyField =>
      (name?.isNotEmpty ?? false) ||
      (phone?.isNotEmpty ?? false) ||
      (email?.isNotEmpty ?? false) ||
      (organization?.isNotEmpty ?? false);
}

class QrParser {
  static final RegExp _wwwRegex = RegExp(
    r'^www\.[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+([/?#].*)?$',
    caseSensitive: false,
  );

  static String detectType(String rawContent) {
    final content = rawContent.trim();
    final lower = content.toLowerCase();

    if (isWebUrl(content)) return 'URL';
    if (lower.startsWith('wifi:')) return 'WIFI';
    if (lower.startsWith('mailto:') || lower.startsWith('matmsg:')) return 'EMAIL';
    if (lower.startsWith('tel:')) return 'PHONE';
    if (lower.startsWith('sms:') || lower.startsWith('smsto:')) return 'SMS';
    if (lower.startsWith('begin:vcard') || lower.startsWith('mecard:')) return 'CONTACT';
    if (lower.startsWith('geo:')) return 'LOCATION';
    return 'TEXT';
  }

  static bool isWebUrl(String rawContent) {
    final content = rawContent.trim();
    final lower = content.toLowerCase();
    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      final uri = Uri.tryParse(content);
      return uri != null && uri.hasAuthority && uri.host.isNotEmpty;
    }
    return _wwwRegex.hasMatch(content);
  }

  static Uri? parseWebUrl(String rawContent) {
    final content = rawContent.trim();
    if (!isWebUrl(content)) return null;
    final normalized = content.toLowerCase().startsWith('www.')
        ? 'https://$content'
        : content;
    final uri = Uri.tryParse(normalized);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return uri;
  }

  static WifiData? parseWifi(String rawContent) {
    final trimmed = rawContent.trim();
    if (!trimmed.toLowerCase().startsWith('wifi:')) return null;

    final body = trimmed.substring(5);
    final fields = _parseEscapedKeyValues(body);
    final ssid = fields['S'] ?? '';
    final password = fields['P'] ?? '';
    final rawSecurity = (fields['T'] ?? 'nopass').toUpperCase();
    final security = rawSecurity == 'NOPASS' || rawSecurity.isEmpty
        ? 'Terbuka (Tanpa Password)'
        : rawSecurity;
    final hidden = (fields['H'] ?? '').toLowerCase() == 'true';

    if (ssid.isEmpty && password.isEmpty) return null;
    return WifiData(
      ssid: ssid,
      password: password,
      security: security,
      hidden: hidden,
    );
  }

  static String? parsePhone(String rawContent) {
    final trimmed = rawContent.trim();
    if (!trimmed.toLowerCase().startsWith('tel:')) return null;
    final number = trimmed.substring(4).trim();
    return number.isEmpty ? null : number;
  }

  static EmailData? parseEmail(String rawContent) {
    final trimmed = rawContent.trim();
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('mailto:')) {
      final uri = Uri.tryParse(trimmed);
      if (uri == null || uri.path.isEmpty) return null;
      return EmailData(
        address: uri.path,
        subject: uri.queryParameters['subject'],
        body: uri.queryParameters['body'],
      );
    }
    if (lower.startsWith('matmsg:')) {
      final fields = _parseEscapedKeyValues(trimmed.substring(7));
      final to = fields['TO'] ?? '';
      if (to.isEmpty) return null;
      return EmailData(
        address: to,
        subject: fields['SUB'],
        body: fields['BODY'],
      );
    }
    return null;
  }

  static SmsData? parseSms(String rawContent) {
    final trimmed = rawContent.trim();
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('smsto:')) {
      final rest = trimmed.substring(6);
      final colonIdx = rest.indexOf(':');
      if (colonIdx == -1) {
        return rest.trim().isEmpty ? null : SmsData(number: rest.trim());
      }
      final number = rest.substring(0, colonIdx).trim();
      final body = rest.substring(colonIdx + 1);
      return number.isEmpty ? null : SmsData(number: number, body: body);
    }
    if (lower.startsWith('sms:')) {
      final uri = Uri.tryParse(trimmed);
      if (uri != null && uri.path.isNotEmpty) {
        return SmsData(
          number: uri.path,
          body: uri.queryParameters['body'],
        );
      }
      final rest = trimmed.substring(4);
      final colonIdx = rest.indexOf(':');
      if (colonIdx == -1) {
        return rest.trim().isEmpty ? null : SmsData(number: rest.trim());
      }
      final number = rest.substring(0, colonIdx).trim();
      final body = rest.substring(colonIdx + 1);
      return number.isEmpty ? null : SmsData(number: number, body: body);
    }
    return null;
  }

  static LocationData? parseLocation(String rawContent) {
    final trimmed = rawContent.trim();
    if (!trimmed.toLowerCase().startsWith('geo:')) return null;
    final uri = Uri.tryParse(trimmed);
    if (uri == null) return null;
    final coordsPart = uri.path.split(';').first;
    final parts = coordsPart.split(',');
    if (parts.length < 2) return null;
    final lat = double.tryParse(parts[0].trim());
    final lng = double.tryParse(parts[1].trim());
    if (lat == null || lng == null) return null;
    return LocationData(
      latitude: lat,
      longitude: lng,
      query: uri.queryParameters['q'],
    );
  }

  static ContactData? parseContact(String rawContent) {
    final trimmed = rawContent.trim();
    final lower = trimmed.toLowerCase();

    if (lower.startsWith('mecard:')) {
      final fields = _parseEscapedKeyValues(trimmed.substring(7));
      final contact = ContactData(
        name: fields['N']?.replaceAll(',', ' ').trim(),
        phone: fields['TEL']?.trim(),
        email: fields['EMAIL']?.trim(),
        organization: fields['ORG']?.trim(),
      );
      return contact.hasAnyField ? contact : null;
    }

    if (lower.startsWith('begin:vcard')) {
      String? name;
      String? phone;
      String? email;
      String? org;

      for (final rawLine in trimmed.split(RegExp(r'\r?\n'))) {
        final line = rawLine.trim();
        final colonIdx = line.indexOf(':');
        if (colonIdx <= 0) continue;
        final key = line.substring(0, colonIdx).toUpperCase().split(';').first;
        final value = line.substring(colonIdx + 1).trim();
        if (value.isEmpty) continue;

        if (key == 'FN' && name == null) {
          name = value;
        } else if (key == 'N' && name == null) {
          name = value
              .split(';')
              .where((p) => p.isNotEmpty)
              .toList()
              .reversed
              .join(' ');
        } else if (key == 'TEL' && phone == null) {
          phone = value;
        } else if (key == 'EMAIL' && email == null) {
          email = value;
        } else if (key == 'ORG' && org == null) {
          org = value.replaceAll(';', ' ').trim();
        }
      }

      final contact = ContactData(
        name: name,
        phone: phone,
        email: email,
        organization: org,
      );
      return contact.hasAnyField ? contact : null;
    }

    return null;
  }

  /// Parses semicolon-delimited `KEY:VALUE;` formats (WIFI:, MECARD:, MATMSG:)
  /// while respecting backslash escapes (`\;`, `\:`, `\\`, `\"`).
  static Map<String, String> _parseEscapedKeyValues(String input) {
    final result = <String, String>{};
    final token = StringBuffer();
    bool escaped = false;

    void flush() {
      final item = token.toString();
      token.clear();
      if (item.isEmpty) return;
      final idx = item.indexOf(':');
      if (idx <= 0) return;
      final key = item.substring(0, idx).trim().toUpperCase();
      final val = item.substring(idx + 1);
      if (key.isNotEmpty && !result.containsKey(key)) {
        result[key] = val;
      }
    }

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (escaped) {
        token.write(ch);
        escaped = false;
      } else if (ch == r'\') {
        escaped = true;
      } else if (ch == ';') {
        flush();
      } else {
        token.write(ch);
      }
    }
    flush();
    return result;
  }
}
