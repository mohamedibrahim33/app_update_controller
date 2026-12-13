import 'dart:convert';

import 'package:app_update_controller/app_update_controller.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final info = await PackageInfo.fromPlatform();
  runApp(
    Playground(version: info.version, build: int.tryParse(info.buildNumber)),
  );
}

const _arabic = UpdateStrings(
  requiredTitle: 'تحديث إجباري',
  optionalTitle: 'تحديث متاح',
  maintenanceTitle: 'صيانة',
  errorTitle: 'تعذّر التحقق من التحديثات',
  requiredBody: 'ثبّت أحدث إصدار للمتابعة.',
  optionalBody: 'هل تريد تثبيت الإصدار الجديد؟',
  service: 'الخدمة غير متاحة مؤقتًا.',
  errorBody: 'تحقّق من الاتصال وحاول مرة أخرى.',
  update: 'تحديث الآن',
  later: 'لاحقًا',
  retry: 'إعادة المحاولة',
);

enum _Case {
  optional,
  required,
  maintenance,
  current,
  asset,
  remote,
  offline,
  invalid,
  rest,
}

class Playground extends StatefulWidget {
  const Playground({super.key, required this.version, required this.build});
  final String version;
  final int? build;
  @override
  State<Playground> createState() => _PlaygroundState();
}

class _PlaygroundState extends State<Playground> {
  static const _endpoint = String.fromEnvironment('CONFIG_URL');
  static const _store = String.fromEnvironment('STORE_URL');
  var _platform = defaultTargetPlatform == TargetPlatform.iOS
      ? UpdatePlatform.ios
      : UpdatePlatform.android;
  bool _ar = false;
  bool _strict = false;
  bool _busy = false;
  UpdateResult? _result;
  _Case? _last;
  String _t(String en, String ar) => _ar ? ar : en;

  UpdateSource _source(_Case scenario) {
    String rules(Map<String, Object> fields) =>
        jsonEncode({_platform.name: fields});
    return switch (scenario) {
      _Case.optional => () => rules({'latest_version': '99.0.0'}),
      _Case.required => () => rules({'exact_blocked_version': widget.version}),
      _Case.maintenance => () => rules({'maintenance_mode': true}),
      _Case.current => () => rules({}),
      _Case.asset => assetSource('assets/json/update_info.json'),
      _Case.remote => remoteConfigSource(
        key: 'policy',
        getString: (_) => rules({'min_supported_build': 100}),
      ),
      _Case.offline => () => throw Exception('Offline simulation'),
      _Case.invalid => () => 'invalid JSON',
      _Case.rest => restSource(Uri.parse(_endpoint)),
    };
  }

  Future<void> _check(
    BuildContext context,
    _Case scenario, {
    bool prompt = true,
  }) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _result = null;
      _last = scenario;
    });
    try {
      final controller = AppUpdateController(
        source: _source(scenario),
        policy: UpdatePolicy(blockOnFailure: _strict),
      );
      final result = await controller.check(
        platform: _platform,
        version: widget.version,
        build: widget.build,
      );
      if (!context.mounted) return;
      setState(() => _result = result);
      if (!prompt || result.status == UpdateStatus.current) return;
      final action = await showUpdateDialog(
        context,
        result,
        canUpdate: true,
        strings: _ar ? _arabic : const UpdateStrings(),
      );
      if (!context.mounted) return;
      if (action == UpdateAction.retry) {
        // Leave the result visible for inspection instead of trapping the demo in a loop.
        final next = await controller.check(
          platform: _platform,
          version: widget.version,
          build: widget.build,
        );
        if (mounted) setState(() => _result = next);
      } else if (action == UpdateAction.update) {
        await _openStore(context);
      }
    } on ArgumentError {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_t('Check CONFIG_URL.', 'راجع عنوان الإعدادات.')),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openStore(BuildContext context) async {
    // Only use a developer-supplied destination for this demo.
    final uri = Uri.tryParse(_store);
    final host = _platform == UpdatePlatform.android
        ? 'play.google.com'
        : 'apps.apple.com';
    var opened = false;
    if (uri != null &&
        uri.scheme == 'https' &&
        uri.host == host &&
        uri.userInfo.isEmpty) {
      try {
        opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
      } on Exception {
        opened = false;
      }
    }
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              'Store preview only. Configure STORE_URL for this platform.',
              'معاينة فقط. اضبط رابط المتجر لهذه المنصة.',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cases = <_Case, (IconData, String)>{
      _Case.optional: (
        Icons.system_update_alt,
        _t('Optional update', 'تحديث اختياري'),
      ),
      _Case.required: (Icons.lock_outline, _t('Force update', 'تحديث إجباري')),
      _Case.maintenance: (Icons.construction, _t('Maintenance', 'صيانة')),
      _Case.current: (
        Icons.check_circle_outline,
        _t('Up to date', 'أحدث إصدار'),
      ),
      _Case.asset: (Icons.description_outlined, _t('JSON asset', 'ملف محلي')),
      _Case.remote: (
        Icons.cloud_outlined,
        _t('Remote Config mock', 'محاكاة الإعدادات السحابية'),
      ),
      _Case.offline: (Icons.wifi_off, _t('Offline', 'بدون اتصال')),
      _Case.invalid: (Icons.error_outline, _t('Invalid JSON', 'ملف غير صالح')),
      if (_endpoint.isNotEmpty)
        _Case.rest: (Icons.public, _t('Live REST', 'اتصال مباشر')),
    };
    final result = _result;
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: Locale(_ar ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff006b60)),
      ),
      home: Builder(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(_t('Update playground', 'تجربة التحديثات')),
            actions: [
              TextButton(
                onPressed: _busy ? null : () => setState(() => _ar = !_ar),
                child: Text(_ar ? 'English' : 'العربية'),
              ),
            ],
          ),
          body: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Text(
                      _t('Installed version', 'الإصدار المثبّت'),
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    Text(
                      '${widget.version}  ·  ${widget.build ?? "—"}',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 16),
                    SegmentedButton<UpdatePlatform>(
                      segments: const [
                        ButtonSegment(
                          value: UpdatePlatform.android,
                          label: Text('Android'),
                        ),
                        ButtonSegment(
                          value: UpdatePlatform.ios,
                          label: Text('iOS'),
                        ),
                      ],
                      selected: {_platform},
                      onSelectionChanged: _busy
                          ? null
                          : (values) => setState(() {
                              _platform = values.single;
                              _result = null;
                            }),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        _t('Block on failure', 'منع الدخول عند الفشل'),
                      ),
                      value: _strict,
                      onChanged: _busy
                          ? null
                          : (value) => setState(() {
                              _strict = value;
                              _result = null;
                            }),
                    ),
                    if (_busy && result == null)
                      const LinearProgressIndicator(),
                    if (result != null)
                      Card.filled(
                        child: ListTile(
                          leading: Icon(
                            result.blocksAccess
                                ? Icons.lock_outline
                                : Icons.lock_open,
                          ),
                          title: Text(
                            result.blocksAccess
                                ? _t('Access blocked', 'الدخول ممنوع')
                                : _t('Access allowed', 'الدخول مسموح'),
                          ),
                          subtitle: Text(
                            result.failure?.name ?? result.status.name,
                          ),
                          trailing: IconButton(
                            tooltip: _t('Recheck', 'تحقق مجددًا'),
                            icon: const Icon(Icons.refresh),
                            onPressed: _busy
                                ? null
                                : () => _check(context, _last!, prompt: false),
                          ),
                        ),
                      ),
                    const SizedBox(height: 12),
                    Text(
                      _t('Choose a scenario', 'اختر حالة للتجربة'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    for (final entry in cases.entries)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Icon(entry.value.$1),
                        title: Text(entry.value.$2),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: _busy ? null : () => _check(context, entry.key),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
