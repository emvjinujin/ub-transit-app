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
    final heading = Theme.of(context).textTheme.titleMedium;
    return Scaffold(
      appBar: AppBar(
        title: Text(_t('API туршилт', 'API demo')),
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
              padding: const EdgeInsets.all(24),
              children: [
                if (!configured)
                  Text(
                    _t(
                      'API серверийн хаягийг UB_TRANSIT_API_URL тохиргоогоор өгнө үү.',
                      'Set the API server address with UB_TRANSIT_API_URL.',
                    ),
                  ),
                Text(
                  _t('Нээлттэй хүсэлтүүд', 'Public requests'),
                  style: heading,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: ready ? () => _send('/api/stops') : null,
                      child: Text(_t('Буудлууд', 'Stops')),
                    ),
                    OutlinedButton(
                      onPressed: ready ? () => _send('/api/routes') : null,
                      child: Text(_t('Чиглэлүүд', 'Routes')),
                    ),
                  ],
                ),
                const Divider(height: 40),
                Text(
                  _t('Хамгаалалттай хүсэлтүүд', 'Private requests'),
                  style: heading,
                ),
                const SizedBox(height: 8),
                Text(
                  _t(
                    'Сервер асаахад гарсан түр токеныг оруулна уу.',
                    'Enter the temporary token printed when the server starts.',
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _token,
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    labelText: _t('Демо токен', 'Demo token'),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(
                      onPressed: ready
                          ? () => _send('/api/profile', requiresToken: true)
                          : null,
                      child: Text(_t('Демо профайл', 'Demo profile')),
                    ),
                    OutlinedButton(
                      onPressed: ready
                          ? () => _send('/api/wallet', requiresToken: true)
                          : null,
                      child: Text(_t('Демо хэтэвч', 'Demo wallet')),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                _stopPicker(
                  _t('Хаанаас', 'From'),
                  _from,
                  _to,
                  (id) => setState(() => _from = id),
                ),
                const SizedBox(height: 8),
                _stopPicker(
                  _t('Хаашаа', 'To'),
                  _to,
                  _from,
                  (id) => setState(() => _to = id),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: ready
                      ? () => _send(
                          '/api/journeys',
                          query: {'from': _from, 'to': _to},
                          requiresToken: true,
                        )
                      : null,
                  child: Text(_t('Зам хайх', 'Find journeys')),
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
