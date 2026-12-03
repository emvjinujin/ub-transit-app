import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'transit_data.dart';
import 'travel_ui.dart';

class TransitApiPage extends StatefulWidget {
  const TransitApiPage({super.key, required this.english});

  final bool english;

  @override
  State<TransitApiPage> createState() => _TransitApiPageState();
}

class _TransitApiPageState extends State<TransitApiPage> {
  static const _nativeApiUrl = String.fromEnvironment('UB_TRANSIT_API_URL');

  final _client = http.Client();
  final _token = TextEditingController();
  String _from = demoStops.first.id;
  String _to = demoStops.last.id;
  bool _loading = false;

  String _t(String mn, String en) => travelText(widget.english, mn, en);

  Uri? get _apiBase {
    final uri = kIsWeb ? Uri.base : Uri.tryParse(_nativeApiUrl);
    if (uri == null ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return uri;
  }

  @override
  void dispose() {
    _client.close();
    _token.dispose();
    super.dispose();
  }

  Future<void> _send(
    String path, {
    Map<String, String>? query,
    bool requiresToken = false,
  }) async {
    final base = _apiBase;
    if (base == null || _loading) return;

    final uri = base.resolve(path).replace(queryParameters: query);
    final request = http.Request('GET', uri)..followRedirects = false;
    request.headers['Accept'] = 'application/json';
    final token = _token.text.trim();
    if (requiresToken && token.isNotEmpty) {
      request.headers['Authorization'] = 'Bearer $token';
    }
    FocusScope.of(context).unfocus();
    setState(() => _loading = true);

    String result;
    try {
      final response = await _client
          .send(request)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
      result = 'HTTP ${response.statusCode}\n\n${_responseBody(response)}';
    } on TimeoutException {
      result = _t(
        'API сервер хариу өгөх хугацаа дууслаа.',
        'The API timed out.',
      );
    } on http.ClientException {
      result = _t(
        'API сервертэй холбогдож чадсангүй.',
        'Could not connect to the API server.',
      );
    } on ArgumentError {
      result = _t(
        'Хүсэлт илгээх боломжгүй байна.',
        'Could not send the request.',
      );
    }

    if (!mounted) return;
    setState(() => _loading = false);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('GET ${uri.path}${uri.hasQuery ? '?${uri.query}' : ''}'),
        content: SelectableText(result),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(_t('Хаах', 'Close')),
          ),
        ],
      ),
    );
  }

  String _responseBody(http.Response response) {
    try {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      return const JsonEncoder.withIndent('  ').convert(data);
    } on FormatException {
      return _t(
        'JSON хариу ирсэнгүй. API серверийн хаягийг шалгаарай.',
        'The response was not JSON. Check the API server address.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final configured = _apiBase != null;
    final ready = configured && !_loading;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('Тээврийн API', 'Transit API')),
        bottom: _loading
            ? const PreferredSize(
                preferredSize: Size.fromHeight(4),
                child: LinearProgressIndicator(),
              )
            : null,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              children: [
                _ApiIntro(english: widget.english),
                if (!configured) ...[
                  const SizedBox(height: 12),
                  _ApiSurface(
                    child: Text(
                      _t(
                        'Туршилтын серверийн хаягийг UB_TRANSIT_API_URL тохиргоогоор өгнө үү.',
                        'Set UB_TRANSIT_API_URL to your demo server address.',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                _ApiHeading(title: _t('Нээлттэй', 'Public'), count: 2),
                const SizedBox(height: 8),
                _ApiSurface(
                  child: Column(
                    children: [
                      _ApiRequestRow(
                        icon: Icons.signpost_outlined,
                        title: _t('Буудлууд', 'Stops'),
                        path: '/api/stops',
                        onTap: ready ? () => _send('/api/stops') : null,
                      ),
                      const Divider(height: 1),
                      _ApiRequestRow(
                        icon: Icons.route_outlined,
                        title: _t('Чиглэлүүд', 'Routes'),
                        path: '/api/routes',
                        onTap: ready ? () => _send('/api/routes') : null,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                _ApiHeading(
                  title: _t('Хамгаалалттай', 'Protected'),
                  count: 3,
                  icon: Icons.lock_outline_rounded,
                ),
                const SizedBox(height: 8),
                _ApiSurface(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextField(
                        controller: _token,
                        enabled: !_loading,
                        obscureText: true,
                        autocorrect: false,
                        enableSuggestions: false,
                        decoration: InputDecoration(
                          labelText: _t('Демо токен', 'Demo token'),
                          prefixIcon: const Icon(Icons.key_outlined),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _t(
                          'Сервер асаахад гарсан түр токеныг оруулна уу.',
                          'Use the temporary token shown when the server starts.',
                        ),
                        style: const TextStyle(
                          color: travelMuted,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 12),
                      const Divider(height: 1),
                      _ApiRequestRow(
                        icon: Icons.person_outline_rounded,
                        title: _t('Демо профайл', 'Demo profile'),
                        path: '/api/profile',
                        onTap: ready
                            ? () => _send('/api/profile', requiresToken: true)
                            : null,
                      ),
                      const Divider(height: 1),
                      _ApiRequestRow(
                        icon: Icons.account_balance_wallet_outlined,
                        title: _t('Демо хэтэвч', 'Demo wallet'),
                        path: '/api/wallet',
                        onTap: ready
                            ? () => _send('/api/wallet', requiresToken: true)
                            : null,
                      ),
                      const Divider(height: 1),
                      const SizedBox(height: 14),
                      _stopPicker(
                        _t('Хаанаас', 'From'),
                        _from,
                        _to,
                        (id) => setState(() => _from = id),
                      ),
                      const SizedBox(height: 10),
                      _stopPicker(
                        _t('Хаашаа', 'To'),
                        _to,
                        _from,
                        (id) => setState(() => _to = id),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        icon: const Icon(Icons.route_rounded),
                        label: Text(_t('Зам хайх', 'Find journeys')),
                        onPressed: ready
                            ? () => _send(
                                '/api/journeys',
                                query: {'from': _from, 'to': _to},
                                requiresToken: true,
                              )
                            : null,
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'GET /api/journeys',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: travelMuted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stopPicker(
    String label,
    String selected,
    String other,
    ValueChanged<String> onChanged,
  ) => DropdownButtonFormField<String>(
    initialValue: selected,
    isExpanded: true,
    decoration: InputDecoration(labelText: label),
    items: [
      for (final stop in demoStops)
        DropdownMenuItem(
          value: stop.id,
          enabled: stop.id != other,
          child: Text(stop.name),
        ),
    ],
    onChanged: _loading
        ? null
        : (id) {
            if (id != null) onChanged(id);
          },
  );
}

class _ApiIntro extends StatelessWidget {
  const _ApiIntro({required this.english});
  final bool english;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: travelInk,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          const Icon(
            Icons.alt_route_rounded,
            size: 32,
            color: Color(0xFFB8D2FF),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  travelText(english, 'Улаанбаатар', 'Ulaanbaatar'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  travelText(
                    english,
                    '5 хүсэлт · Жишээ өгөгдөл',
                    '5 requests · Sample data',
                  ),
                  style: const TextStyle(
                    color: Color(0xFFDDDDDD),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _ApiHeading extends StatelessWidget {
  const _ApiHeading({required this.title, required this.count, this.icon});
  final String title;
  final int count;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    child: Row(
      children: [
        if (icon != null) ...[
          Icon(icon, color: travelInk, size: 19),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Text(
            title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
          ),
        ),
        Text('$count', style: const TextStyle(color: travelMuted)),
      ],
    ),
  );
}

class _ApiSurface extends StatelessWidget {
  const _ApiSurface({required this.child, this.padding = EdgeInsets.zero});
  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: const BorderSide(color: travelBorder),
    ),
    child: Padding(padding: padding, child: child),
  );
}

class _ApiRequestRow extends StatelessWidget {
  const _ApiRequestRow({
    required this.icon,
    required this.title,
    required this.path,
    required this.onTap,
  });
  final IconData icon;
  final String title, path;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    enabled: onTap != null,
    onTap: onTap,
    leading: Icon(icon, color: onTap == null ? travelMuted : travelBlue),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text('GET $path', style: const TextStyle(fontSize: 12)),
    trailing: const Icon(Icons.chevron_right_rounded),
  );
}
