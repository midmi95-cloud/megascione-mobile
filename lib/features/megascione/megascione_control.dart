import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:http/http.dart' as http;

const _host = 'megascione.online';
const _origin = 'https://megascione.online';
const _mint = Color(0xFF26C6A7);

bool _ru(BuildContext context) =>
    Localizations.localeOf(context).languageCode == 'ru';

String _t(BuildContext context, String ru, String en) =>
    _ru(context) ? ru : en;

/// The first-frame entrance runs once; no animation ticks while typing.
class MegascioneEntrance extends StatelessWidget {
  const MegascioneEntrance({super.key, required this.child, this.delay = 0});
  final Widget child;
  final int delay;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + delay),
      curve: Curves.easeOutCubic,
      child: child,
      builder: (context, value, child) => Opacity(
        opacity: value.clamp(0.0, 1.0).toDouble(),
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - value)),
          child: child,
        ),
      ),
    );
  }
}

class MegascioneMark extends StatelessWidget {
  const MegascioneMark({super.key, this.size = 76});
  final double size;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: RepaintBoundary(
      child: CustomPaint(painter: _OrbitPainter()),
    ),
  );
}

class _OrbitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final unit = size.shortestSide / 100;
    canvas.translate(center.dx, center.dy);
    final orbit = Rect.fromCenter(
      center: Offset.zero, width: 28 * unit, height: 70 * unit,
    );
    final pen = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3 * unit
      ..shader = const LinearGradient(
        colors: [Color(0xFFB5FFF0), _mint, Color(0xFF137F82)],
      ).createShader(orbit);
    for (final rotation in [0.0, math.pi / 3, -math.pi / 3]) {
      canvas.save();
      canvas.rotate(rotation);
      canvas.drawOval(orbit, pen);
      canvas.restore();
    }
    canvas.drawCircle(
      Offset.zero, 8 * unit,
      Paint()..shader = const RadialGradient(
        colors: [Color(0xFFE3FFF8), _mint, Color(0xFF087B72)],
      ).createShader(Rect.fromCircle(center: Offset.zero, radius: 8 * unit)),
    );
  }

  @override
  bool shouldRepaint(covariant _OrbitPainter oldDelegate) => false;
}

void openMegascioneControl(BuildContext context) {
  Navigator.of(context).push<void>(
    MaterialPageRoute(builder: (_) => const MegascioneControlPage()),
  );
}

class MegascioneWelcome extends StatelessWidget {
  const MegascioneWelcome({super.key});

  @override
  Widget build(BuildContext context) => MegascioneEntrance(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(30),
            gradient: const LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight,
              colors: [Color(0xFF163C42), Color(0xFF0B1720)],
            ),
            border: Border.all(color: _mint.withValues(alpha: .35)),
            boxShadow: [
              BoxShadow(color: _mint.withValues(alpha: .15), blurRadius: 30),
            ],
          ),
          child: const MegascioneMark(size: 104),
        ),
        const SizedBox(height: 12),
        Text('MEGASCIONE', style: Theme.of(context).textTheme.labelMedium?.copyWith(
          letterSpacing: 3, fontWeight: FontWeight.w700,
        )),
        const SizedBox(height: 6),
        Text(
          _t(context, 'Интеллектуальная рабочая среда', 'Intelligent workspace'),
          style: Theme.of(context).textTheme.bodySmall,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
      ],
    ),
  );
}

class MegascioneControlShortcut extends StatelessWidget {
  const MegascioneControlShortcut({super.key});
  @override
  Widget build(BuildContext context) => MegascioneEntrance(
    delay: 100,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => openMegascioneControl(context),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(children: [
              const Icon(Icons.tune_rounded, color: _mint),
              const SizedBox(width: 12),
              Expanded(child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_t(context, 'Центр управления', 'Control center'),
                    style: Theme.of(context).textTheme.titleMedium),
                  Text(_host, style: Theme.of(context).textTheme.bodySmall),
                ],
              )),
              const Icon(Icons.chevron_right_rounded),
            ]),
          ),
        ),
      ),
    ),
  );
}

class MegascioneControlPage extends StatefulWidget {
  const MegascioneControlPage({super.key});
  @override
  State<MegascioneControlPage> createState() => _MegascioneControlPageState();
}

class _MegascioneControlPageState extends State<MegascioneControlPage> {
  bool _checking = true;
  bool? _healthy;
  int? _latency;
  String? _version;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<http.Response> _get(http.Client client, String path) async {
    final request = http.Request('GET', Uri.parse('$_origin$path'))
      ..followRedirects = false;
    return client.send(request).then(http.Response.fromStream)
        .timeout(const Duration(seconds: 8));
  }

  Future<void> _refresh() async {
    if (!_checking) setState(() => _checking = true);
    final client = http.Client();
    final timer = Stopwatch()..start();
    bool? healthy;
    int? latency;
    String? version;
    try {
      final response = await _get(client, '/health');
      latency = timer.elapsedMilliseconds;
      if (response.statusCode == 200) {
        final value = jsonDecode(response.body);
        healthy = value is Map && value['status'] == true;
      } else {
        healthy = false;
      }
      try {
        final v = await _get(client, '/api/version');
        if (v.statusCode == 200) {
          final value = jsonDecode(v.body);
          if (value is Map && value['version'] is String) {
            version = value['version'] as String;
          }
        }
      } catch (_) { /* Version is optional. */ }
    } catch (_) {
      healthy = false;
    } finally {
      client.close();
    }
    if (!mounted) return;
    setState(() {
      _checking = false;
      _healthy = healthy;
      _latency = latency;
      _version = version;
    });
  }

  void _admin(String path, String title) {
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => _AdminPage(path: path, title: title),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final status = _checking
      ? _t(context, 'Проверка…', 'Checking…')
      : _healthy == true
        ? _t(context, 'Сервер отвечает', 'Server healthy')
        : _t(context, 'Проверка не пройдена', 'Health check failed');
    return Scaffold(
      appBar: AppBar(
        title: Text(_t(context, 'Центр управления', 'Control center')),
        actions: [
          IconButton(onPressed: _checking ? null : _refresh,
            tooltip: _t(context, 'Обновить', 'Refresh'),
            icon: const Icon(Icons.refresh_rounded)),
        ],
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async { if (!_checking) await _refresh(); },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 28),
            children: [
              MegascioneEntrance(child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    colors: [Color(0xFF0E3B36), Color(0xFF111C35)],
                  ),
                  border: Border.all(color: _mint.withValues(alpha: .35)),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(children: [
                      MegascioneMark(size: 52),
                      SizedBox(width: 12),
                      Expanded(child: Text('MEGASCIONE',
                        style: TextStyle(color: Colors.white,
                          fontSize: 17, letterSpacing: 1.5,
                          fontWeight: FontWeight.w700))),
                    ]),
                    const SizedBox(height: 14),
                    const Text(_host, style: TextStyle(color: Color(0xFFE0F3F3))),
                    const SizedBox(height: 16),
                    AnimatedSwitcher(
                      duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero : const Duration(milliseconds: 320),
                      child: Row(key: ValueKey(status), children: [
                        Icon(_checking ? Icons.sync : _healthy == true
                          ? Icons.check_circle_outline : Icons.error_outline,
                          color: _healthy == true ? _mint : Colors.white70),
                        const SizedBox(width: 8),
                        Expanded(child: Text(status,
                          style: const TextStyle(color: Colors.white))),
                      ]),
                    ),
                    if (_checking) ...[
                      const SizedBox(height: 12),
                      const LinearProgressIndicator(color: _mint),
                    ],
                    if (_latency != null) ...[
                      const SizedBox(height: 12),
                      Text('${_latency} ms · HTTPS /health',
                        style: const TextStyle(color: Color(0xFFD1E8E5))),
                    ],
                    if (_version != null) Text('Open WebUI $_version',
                      style: const TextStyle(color: Color(0xFFD1E8E5))),
                  ],
                ),
              )),
              const SizedBox(height: 24),
              Text(_t(context, 'Администрирование сервера', 'Server administration'),
                style: theme.textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(_t(context,
                'Оригинальная панель сервера внутри приложения. Может потребоваться отдельный вход администратора.',
                'The original server console inside the app. A separate administrator sign-in may be required.')),
              const SizedBox(height: 12),
              for (final (index, item) in [
                (Icons.settings_rounded, 'Общие настройки', 'General settings', '/admin/settings'),
                (Icons.group_outlined, 'Пользователи и доступ', 'Users & access', '/admin/users'),
                (Icons.extension_outlined, 'Функции и инструменты', 'Functions & tools', '/admin/functions'),
                (Icons.admin_panel_settings_outlined, 'Вся панель администратора', 'Full admin console', '/admin'),
              ].indexed)
                MegascioneEntrance(delay: 80 * index, child: Card(
                  elevation: 0,
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: Icon(item.$1),
                    title: Text(_t(context, item.$2, item.$3)),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _admin(item.$4, _t(context, item.$2, item.$3)),
                  ),
                )),
              const SizedBox(height: 12),
              Text(_t(context,
                'Настройки Caddy, Docker и VPS здесь недоступны. Доступ определяется правами аккаунта на сервере.',
                'Caddy, Docker and VPS settings are not available here. Access is enforced by your server account.'),
                style: theme.textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}

/// Never pass the native session token or bypass TLS. The web console signs in
/// using its own first-party cookie jar; off-origin main-frame navigation is blocked.
class _AdminPage extends StatefulWidget {
  const _AdminPage({required this.path, required this.title});
  final String path;
  final String title;
  @override
  State<_AdminPage> createState() => _AdminPageState();
}

class _AdminPageState extends State<_AdminPage> {
  InAppWebViewController? _controller;
  double _progress = 0;
  String? _error;

  bool _allowed(WebUri? uri) => uri != null &&
    uri.scheme == 'https' && uri.host == _host && uri.port == 443 &&
    uri.userInfo.isEmpty;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.title),
      actions: [IconButton(
        icon: const Icon(Icons.refresh_rounded),
        tooltip: _t(context, 'Перезагрузить', 'Reload'),
        onPressed: () { setState(() => _error = null); _controller?.reload(); },
      )],
    ),
    body: SafeArea(
      child: Column(children: [
        if (_progress < 1) LinearProgressIndicator(value: _progress),
        if (_error != null) Padding(
          padding: const EdgeInsets.all(12),
          child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ),
        Expanded(child: InAppWebView(
          initialUrlRequest: URLRequest(url: WebUri('$_origin${widget.path}')),
          initialSettings: InAppWebViewSettings(
            javaScriptEnabled: true,
            useShouldOverrideUrlLoading: true,
            allowFileAccess: false,
            allowContentAccess: false,
            mixedContentMode: MixedContentMode.MIXED_CONTENT_NEVER_ALLOW,
            supportMultipleWindows: false,
          ),
          onWebViewCreated: (controller) => _controller = controller,
          onProgressChanged: (_, progress) {
            if (mounted) setState(() => _progress = progress / 100);
          },
          shouldOverrideUrlLoading: (_, action) async {
            if (_allowed(action.request.url)) return NavigationActionPolicy.ALLOW;
            return NavigationActionPolicy.CANCEL;
          },
          onReceivedError: (_, request, error) {
            if (mounted && request.isForMainFrame == true) {
              setState(() => _error = _t(context,
                'Не удалось загрузить страницу. Проверьте подключение.',
                'Could not load the page. Check your connection.'));
            }
          },
        )),
      ]),
    ),
  );
}
