import 'strings.dart';
import 'dart:typed_data' show BytesBuilder;
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'provider.dart';

const vault = FlutterSecureStorage();
const presets = [
  ('OpenAI', 'https://api.openai.com/v1', 'gpt-6.3-astra'),
  ('Meta', 'https://api.meta.ai/v1', 'muse-spark-1.3'),
  ('Gemini', 'https://generativelanguage.googleapis.com/v1beta/openai', ''),
  ('OpenRouter', 'https://openrouter.ai/api/v1', ''),
  ('Groq', 'https://api.groq.com/openai/v1', ''),
  ('Ollama', '', ''),
  ('Custom', '', ''),
];
Future<List<ProviderConfig>> savedConnections() async {
  final raw = await vault.read(key: 'providers');
  return [
    for (final e in jsonDecode(raw ?? '[]'))
      ProviderConfig(Uri.parse(e['base']), e['model'], e['key']),
  ];
}

Future<void> writeConnections(List<ProviderConfig> values) => vault.write(
  key: 'providers',
  value: jsonEncode([
    for (final p in values)
      {'base': p.endpoint.toString(), 'key': p.key, 'model': p.model},
  ]),
);
Future<List<String>> modelsFor(
  ProviderConfig config, {
  http.Client? mock,
}) async {
  final client = mock ?? http.Client();
  try {
    final uri = config.url.replace(
      path: config.url.path.replaceFirst(
        RegExp(r'/chat/completions$'),
        '/models',
      ),
    );
    final request = http.Request('GET', uri)..followRedirects = false;
    if (config.key.isNotEmpty)
      request.headers['Authorization'] = 'Bearer ${config.key}';
    final response = await client
        .send(request)
        .timeout(const Duration(seconds: 15));
    if (response.statusCode != 200)
      throw 'Model discovery returned HTTP ${response.statusCode}. Check your access or type the model ID.';
    final b = BytesBuilder();
    await for (final part in response.stream.timeout(
      const Duration(seconds: 10),
    )) {
      b.add(part);
      if (b.length > 6000000) throw 'Model list too large.';
    }
    return [
      for (final m in jsonDecode(utf8.decode(b.takeBytes()))['data'])
        if (m['id'] is String) m['id'] as String,
    ]..sort();
  } finally {
    if (mock == null) client.close();
  }
}

class Connections extends StatefulWidget {
  final ProviderConfig? initial;
  const Connections(this.initial, {super.key});
  @override
  State<Connections> createState() => _ConnectionsState();
}

class _ConnectionsState extends State<Connections> {
  final url = TextEditingController(),
      model = TextEditingController(),
      token = TextEditingController();
  List<ProviderConfig> saved = [];
  List<String> ids = [];
  String info = '';
  bool remember = false, waiting = false;
  @override
  void initState() {
    super.initState();
    final p = widget.initial;
    url.text = p?.endpoint.toString() ?? presets.first.$2;
    model.text = p?.model ?? presets.first.$3;
    token.text = p?.key ?? '';
    savedConnections()
        .then((s) {
          if (mounted) setState(() => saved = s);
        })
        .catchError((_) {
          if (mounted) setState(() => info = 'Device key storage unavailable.');
        });
    deviceProtect(true);
  }

  void deviceProtect(bool active) async {
    try {
      await const MethodChannel(
        'foodlens/device',
      ).invokeMethod('protect', active);
    } catch (_) {}
  }

  @override
  void dispose() {
    token.clear();
    token.dispose();
    url.dispose();
    model.dispose();
    super.dispose();
  }

  ProviderConfig config({bool checking = false}) => ProviderConfig(
    Uri.parse(url.text.trim()),
    checking ? 'discovery' : model.text.trim(),
    token.text.trim(),
  );
  Future<void> act(Future<void> Function() work) async {
    setState(() {
      info = '';
      waiting = true;
    });
    try {
      await work();
    } catch (e) {
      info = e is String
          ? e
          : 'Unable to connect. Check the URL, device security and network.';
    } finally {
      if (mounted) setState(() => waiting = false);
    }
  }

  void choose(String endpoint, String id, String secret) {
    setState(() {
      url.text = endpoint;
      model.text = id;
      token.text = secret;
      ids = [];
      info = '';
      remember = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Connect your AI')),
    body: SafeArea(
      child: AbsorbPointer(
        absorbing: waiting,
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            Text(
              tr('Choose a provider'),
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            Text(
              tr('Use a restricted key. The selected host receives your key and can retain requests or charge for usage.'),
            ),
            for (final p in saved)
              ListTile(
                leading: const Icon(Icons.lock_outline),
                title: Text(p.model),
                subtitle: Text(p.endpoint.authority),
                onTap: () => choose(p.endpoint.toString(), p.model, p.key),
                trailing: IconButton(
                  tooltip: 'Forget key',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => act(() async {
                    final next = [...saved]..remove(p);
                    await writeConnections(next);
                    saved = next;
                    token.clear();
                    info =
                        'Saved key removed. Disconnect to close an active session.';
                  }),
                ),
              ),
            Wrap(
              spacing: 6,
              children: [
                for (final p in presets)
                  ActionChip(
                    label: Text(p.$1),
                    onPressed: () => choose(p.$2, p.$3, ''),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            TextField(
              controller: url,
              autocorrect: false,
              enableSuggestions: false,
              onChanged: (_) => setState(() {
                token.clear();
                ids = [];
              }),
              decoration: const InputDecoration(
                labelText: 'HTTPS base URL',
                helperText:
                    'For Ollama use your trusted HTTPS proxy ending in /v1',
                helperMaxLines: 2,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: token,
              obscureText: true,
              autocorrect: false,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              decoration: InputDecoration(
                labelText: tr('API key if required'),
              ),
            ),
            OutlinedButton.icon(
              icon: const Icon(Icons.wifi_find),
              onPressed: () => act(() async {
                ids = await modelsFor(config(checking: true));
                info =
                    'Connected to the models endpoint. ${ids.length} IDs found. Vision support is separate.';
              }),
              label: Text(tr('Test connection & find models')),
            ),
            if (waiting) const LinearProgressIndicator(),
            if (info.isNotEmpty) Text(info),
            const SizedBox(height: 10),
            TextField(
              controller: model,
              decoration: InputDecoration(
                labelText: 'Model ID',
                suffixIcon: ids.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.expand_more),
                        onPressed: () async {
                          final id = await showModalBottomSheet<String>(
                            context: context,
                            builder: (c) => ListView(
                              children: [
                                for (final id in ids)
                                  ListTile(
                                    title: Text(id),
                                    onTap: () => Navigator.pop(c, id),
                                  ),
                              ],
                            ),
                          );
                          if (id != null && mounted) model.text = id;
                        },
                      ),
              ),
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              value: remember,
              onChanged: (v) => setState(() => remember = v == true),
              title: Text(tr('Save on this device')),
              subtitle: const Text(
                'Encrypted using Android Keystore. Otherwise session only.',
              ),
            ),
            FilledButton(
              onPressed: () => act(() async {
                final p = config();
                if (remember) {
                  final next = [
                    p,
                    ...saved.where(
                      (v) => v.endpoint != p.endpoint || v.model != p.model,
                    ),
                  ];
                  await writeConnections(next);
                }
                if (context.mounted) Navigator.pop(context, p);
              }),
              child: Text(remember ? tr('Save and use') : tr('Use for session')),
            ),
            if (widget.initial != null)
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: Text(tr('Disconnect')),
              ),
            const Text(
              'Choose a model that accepts images and JSON responses. Testing only checks the model list.',
            ),
          ],
        ),
      ),
    ),
  );
}
