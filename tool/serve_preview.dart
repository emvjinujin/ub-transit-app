import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'transit_api.dart';

const _port = 8766;
const _contentTypes = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.svg': 'image/svg+xml',
  '.png': 'image/png',
  '.wasm': 'application/wasm',
  '.otf': 'font/otf',
  '.ttf': 'font/ttf',
  '.woff2': 'font/woff2',
};

Future<void> main(List<String> arguments) async {
  final preview = arguments.length == 1 && arguments.single == '--preview';
  if (arguments.isNotEmpty && !preview) {
    stderr.writeln('Usage: dart tool/serve_preview.dart [--preview]');
    exitCode = 64;
    return;
  }

  final webRoot = Platform.script.resolve('../.preview/source/build/web/');
  if (preview && !await File.fromUri(webRoot.resolve('index.html')).exists()) {
    stderr.writeln('The app has not been built. Open start-preview.cmd first.');
    exitCode = 1;
    return;
  }

  final random = Random.secure();
  final token = base64UrlEncode(List.generate(24, (_) => random.nextInt(256)));
  final HttpServer server;
  try {
    server = await HttpServer.bind(
      preview ? InternetAddress.anyIPv4 : InternetAddress.loopbackIPv4,
      _port,
    );
  } on SocketException catch (error) {
    stderr.writeln(
      'Could not start UB Transit on port $_port. ${error.message}',
    );
    exitCode = 1;
    return;
  }

  server.listen((request) async {
    try {
      final path = request.uri.path;
      if (path == '/api' || path.startsWith('/api/')) {
        await handleTransitApi(request, token);
      } else if (preview) {
        await _serveAsset(request, webRoot);
      } else {
        await _closeWithStatus(request.response, HttpStatus.notFound);
      }
    } on SocketException {
      // A browser can disconnect while downloading an asset.
    } on HttpException {
      // The connection can also be closed before the response is sent.
    }
  });

  stdout.writeln('UB Transit API: http://127.0.0.1:$_port/api/stops');
  stdout.writeln('Temporary demo token: $token');
  if (preview) {
    stdout.writeln('Computer preview: http://127.0.0.1:$_port/');
    for (final interface in await NetworkInterface.list(
      type: InternetAddressType.IPv4,
    )) {
      for (final address in interface.addresses) {
        stdout.writeln('Wi-Fi preview: http://${address.address}:$_port/');
      }
    }
  }
  stdout.writeln('Keep this window open. Press Ctrl+C to stop.');
}

Future<void> _serveAsset(HttpRequest request, Uri webRoot) async {
  final response = request.response;
  if (request.method != 'GET' && request.method != 'HEAD') {
    response.headers.set(HttpHeaders.allowHeader, 'GET, HEAD');
    await _closeWithStatus(response, HttpStatus.methodNotAllowed);
    return;
  }

  final List<String> segments;
  try {
    segments = request.uri.pathSegments
        .where((segment) => segment.isNotEmpty)
        .toList();
  } on FormatException {
    await _closeWithStatus(response, HttpStatus.badRequest);
    return;
  }
  // Reject encoded separators and Windows path aliases before resolving files.
  if (segments.any(
    (segment) =>
        segment.endsWith('.') ||
        segment.endsWith(' ') ||
        segment.contains(RegExp(r'[/\\:\x00]')),
  )) {
    await _closeWithStatus(response, HttpStatus.forbidden);
    return;
  }

  final fileUri = segments.isEmpty
      ? webRoot.resolve('index.html')
      : webRoot.resolveUri(Uri(pathSegments: segments));
  final file = File.fromUri(fileUri);
  if (!await file.exists()) {
    await _closeWithStatus(response, HttpStatus.notFound);
    return;
  }

  final extension = RegExp(r'\.[^.]+$').stringMatch(fileUri.pathSegments.last);
  response.headers.set(
    HttpHeaders.contentTypeHeader,
    _contentTypes[extension] ?? 'application/octet-stream',
  );
  response.headers.set(HttpHeaders.cacheControlHeader, 'no-store');
  if (request.method == 'GET') await response.addStream(file.openRead());
  await response.close();
}

Future<void> _closeWithStatus(HttpResponse response, int status) async {
  response.statusCode = status;
  await response.close();
}
