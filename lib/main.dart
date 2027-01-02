import 'strings.dart';
import 'dart:typed_data' show BytesBuilder;
import 'dart:isolate';
import 'package:cryptography/cryptography.dart' show Sha256;
import 'package:local_auth/local_auth.dart';
import 'package:flutter/services.dart';
import 'connections.dart';
import 'tools.dart';
import 'provider.dart';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'feedback.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:printing/printing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'meal.dart';

String get notice => tr('Estimates only, not medical advice.');
const green = Color(0xff155542);
const base = String.fromEnvironment('API_URL');
const policy = 'https://itspsr.github.io/foodlens/privacy.html';
final shield = ValueNotifier<bool>(false);
final appearance = ValueNotifier<int>(0);
String makeThumbnail(Uint8List bytes) => base64Encode(
  img.encodeJpg(img.copyResize(img.decodeJpg(bytes)!, width: 180), quality: 68),
);
void main() => runApp(const FoodLens());

class FoodLens extends StatelessWidget {
  const FoodLens({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: appearance,
    builder: (context, theme, _) => ValueListenableBuilder<int>(
      valueListenable: language,
      builder: (context, lang, _) => MaterialApp(
      locale: Locale(['en','hi','en','bn'][lang]),
      supportedLocales: const [Locale('en'),Locale('hi'),Locale('bn')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      themeMode: theme == 0 ? ThemeMode.light : ThemeMode.dark,
      darkTheme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: theme == 2
            ? Colors.black
            : const Color(0xff10201c),
        colorScheme: ColorScheme.fromSeed(
          seedColor: green,
          brightness: Brightness.dark,
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      debugShowCheckedModeBanner: false,
      title: 'FoodLens',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: green, primary: green),
        scaffoldBackgroundColor: const Color(0xfffaf9ef),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      builder: (context,child)=>ValueListenableBuilder<bool>(
        valueListenable:shield,
        builder:(_,active,_)=>Stack(fit:StackFit.expand,children:[
          Offstage(offstage:active,child:child!),
          if(active) Scaffold(body:Center(child:FilledButton.icon(
           icon:const Icon(Icons.lock),
           onPressed:()async{
             try{
               if(await LocalAuthentication().authenticate(localizedReason:tr('Unlock FoodLens'),persistAcrossBackgrounding:true))shield.value=false;
             }catch(_){}
           },label:Text(tr('Unlock FoodLens'))))),
        ])),
      home: const Journal(),)
    ),
  );
}

Uint8List compress(Uint8List data) {
  final image = img.bakeOrientation(img.decodeImage(data)!);
  final clean = img.Image(width: image.width, height: image.height);
  img.compositeImage(clean, image);
  return img.encodeJpg(clean, quality: 80);
}

class Journal extends StatefulWidget {
  const Journal({super.key});
  @override
  State<Journal> createState() => _JournalState();
}

class _JournalState extends State<Journal> with WidgetsBindingObserver {
  ProviderConfig? provider;
  String get destination => provider?.endpoint.authority ?? 'FoodLens';
  Json profile = {};
  int tab = 0, span = 7;
  bool locked = true, starting = true, intro = false;
  String? photo;
  List<Json> catalog = [];
  String t(String en, String hi, String hing, String bn) =>
      [en, hi, hing, bn][profile['language'] ?? 0];
  Future<void> connect() async {
    final result = await Navigator.push<Object>(
      context,
      MaterialPageRoute(builder: (_) => Connections(provider)),
    );
    if (!mounted) return;
    await protect();
    if (mounted && result != null)
      setState(() {
        provider = result is ProviderConfig ? result : null;
        error = '';
      });
  }

  Future<void> protect() async {
    try {
      await device.invokeMethod('protect', profile['lock'] == true);
    } catch (_) {}
  }

  Future<bool> authenticate() async {
    try {
      return await LocalAuthentication().authenticate(
        localizedReason: 'Unlock your FoodLens journal',
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      message('Set up device security first.');
      return false;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && profile['lock'] == true && mounted)
      shield.value = true;
    if (state == AppLifecycleState.resumed && mounted) {
      setState(() {});
      refreshWidget();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  Future<void> refreshWidget() async {
    final saved = periodItems(history, 1);
    try {
      await device.invokeMethod(
        'widget',
        profile['widget'] == true && profile['lock'] != true
            ? '${total(saved, "calories").round()} kcal  •  ${total(saved, "protein").round()} g protein'
            : '',
      );
    } catch (_) {}
  }

  Future<void> saveProfile() async {
    if (!await (await prefs).setString('profile', jsonEncode(profile)))
      throw 'Could not store preferences.';
    language.value = profile['language'] ?? 0;
    appearance.value = profile['theme'] ?? 0;
    await refreshWidget();
    if (mounted) setState(() {});
  }

  Future<String?> ask(
    String label, {
    String initial = '',
    bool secret = false,
  }) async {
    String value = initial;
    return showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(label),
        content: TextFormField(
          initialValue: initial,
          obscureText: secret,
          autocorrect: false,
          enableSuggestions: false,
          onChanged: (v) => value = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(t('Cancel','रद्द करें','Cancel','বাতিল')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, value.trim()),
            child: Text(t('Continue','आगे बढ़ें','Aage badhein','এগিয়ে যান')),
          ),
        ],
      ),
    );
  }

  Future<void> number(String field, String label, {double max = 100000}) async {
    final v = await ask(label, initial: profile[field]?.toString() ?? '');
    if (v == null) return;
    final n = double.tryParse(v);
    if (n == null || !n.isFinite || n <= 0 || n > max)
      throw 'Check the number and try again.';
    profile[field] = n;
    if (field == 'kg')
      profile['weights'] = {...?profile['weights'] as Json?, today: n};
    await saveProfile();
  }

  Future<void> backup(bool restore) async {
    final pass = await ask('Backup passphrase • 12+ characters', secret: true);
    if (pass == null) return;
    if (pass.length < 12)
      throw 'Use at least 12 characters and keep the passphrase safe.';
    if (!restore) {
      final values = Map.of(profile)
        ..remove('lock')
        ..remove('reminder')
        ..remove('widget');
      final data = utf8.encode(
        jsonEncode({'version': 2, 'meals': history, 'profile': values}),
      );
      if (data.length > 15999900)
        throw 'Backup exceeds 16 MB. Remove large photos first.';
      final encrypted = await Isolate.run(() => backupBytes(pass, data));
      if (await device.invokeMethod('save', encrypted) == true)
        message('Encrypted backup written.');
    } else {
      final raw = await device.invokeMethod<Uint8List>('restore');
      if (raw == null) return;
      late Json d;
      try {
        final plain = await Isolate.run(
          () => backupBytes(pass, raw, restore: true),
        );
        d = parseBackup(utf8.decode(plain));
      } catch (_) {
        throw 'Could not verify backup. Check the file and passphrase.';
      }
      if (!mounted ||
          !await confirm(
            'Replace your journal?',
            'Restore ${d["meals"].length} meals and personal targets. Back up current data first.',
            'Restore',
          ))
        return;
      await persist(List<Json>.from(d['meals']));
      profile = {
        ...d['profile'],
        'lock': profile['lock'],
        'reminder': profile['reminder'],
        'widget': profile['widget'],
      };
      items = [];
      report = '';
      photo = null;
      revision++;
      await saveProfile();
    }
  }

  Future<void> installModel() async {
    final link = await ask('Trusted HTTPS TFLite model URL');
    if (link == null) return;
    final uri = Uri.parse(link);
    if (uri.scheme != 'https' || uri.host.isEmpty || uri.userInfo.isNotEmpty)
      throw 'Use an HTTPS URL.';
    final digest = await ask('SHA-256 from the model publisher');
    if (digest == null) return;
    if (!RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(digest))
      throw 'Expected a SHA-256 checksum.';
    final c = http.Client();
    try {
      final response = await c
          .send(http.Request('GET', uri)..followRedirects = false)
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) throw 'Use the direct download URL.';
      final bytes = BytesBuilder();
      await for (final chunk in response.stream.timeout(
        const Duration(seconds: 20),
      )) {
        bytes.add(chunk);
        if (bytes.length > 32000000) throw 'Maximum size is 32 MB.';
      }
      final model = bytes.takeBytes();
      final hash = await Sha256().hash(model);
      if (hash.bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join() !=
          digest.toLowerCase())
        throw 'Checksum mismatch.';
      await device.invokeMethod('model', model);
      message('Model installed. Try an offline scan to check compatibility.');
    } finally {
      c.close();
    }
  }

  Future<void> foods([String initial = '', int? replace]) async {
    if (replace == null && items.length >= 20)
      throw 'Limit of 20 items per meal.';
    if (catalog.isEmpty)
      catalog = await compute(
        unpack,
        (await rootBundle.load('assets/foods.json.gz')).buffer.asUint8List(),
      );
    if (!mounted) return;
    String q = initial;
    final chosen = await showModalBottomSheet<Json>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) {
          final results = searchFoods(catalog, q);
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              16,
              16,
              MediaQuery.viewInsetsOf(c).bottom,
            ),
            child: Column(
              children: [
                Text(
                  'Offline foods • ${catalog.length}',
                  style: Theme.of(c).textTheme.titleLarge,
                ),
                const Text('Estimates per 100 g • adjust grams after adding'),
                TextFormField(
                  initialValue: q,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    labelText: 'Search dish or ingredient',
                  ),
                  onChanged: (v) => refresh(() => q = v),
                ),
                if (results.isEmpty)
                  const Text('No match. Try a shorter name or enter manually.'),
                Expanded(
                  child: ListView.builder(
                    itemCount: results.length,
                    itemBuilder: (_, index) {
                      final row = results[index];
                      return ListTile(
                        title: Text(row['name']),
                        subtitle: Text(
                          '${row["calories"]} kcal • ${row["protein"]} g protein • ${row["source"] == 0 ? "Recipe estimate" : "USDA ${row["source"]}"}',
                        ),
                        trailing: const Icon(Icons.add_circle_outline),
                        onTap: () => Navigator.pop(c, row),
                      );
                    },
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
    if (chosen != null && mounted)
      setState(() {
        if (replace == null) {
          items.add(portion(chosen, 100));
        } else {
          items[replace] = portion(chosen, items[replace]['grams']);
        }
        revision++;
        report = '';
      });
  }

  Future<void> localScan(String kind) async {
    if (kind == 'voice') {
      if (!await confirm(
        'Voice search',
        'The Android speech service may process your voice online.',
        'Speak',
      ))
        return;
      final words = await device.invokeMethod<String>('voice');
      if (words != null) await foods(words);
      return;
    }
    final src = await showDialog<ImageSource>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(tr('Choose an image')),
        children: [
          for (final s in ImageSource.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, s),
              child: Text(s.name),
            ),
        ],
      ),
    );
    if (src == null) return;
    final file = await ImagePicker().pickImage(
      source: src,
      maxWidth: 1440,
      maxHeight: 1440,
      requestFullMetadata: false,
    );
    if (file == null) return;
    final bytes = await compute(compress, await file.readAsBytes());
    final value = await device.invokeMethod(
      kind == 'menu' ? 'ocr' : kind,
      bytes,
    );
    if (!mounted) return;
    if (kind == 'barcode') {
      final code = value.toString();
      if (!RegExp(r'^[0-9]{8,14}$').hasMatch(code))
        throw 'No product barcode found.';
      if (!await confirm(
        'Look up $code?',
        'Send the barcode only to Open Food Facts. Check values against the package.',
        'Look up',
      ))
        return;
      final response = await http
          .get(
            Uri.https('world.openfoodfacts.org', '/api/v2/product/$code.json', {
              'fields': 'product_name,nutriments',
            }),
            headers: {
              'User-Agent': 'FoodLens/2.0 (https://github.com/itspsr/foodlens)',
            },
          )
          .timeout(const Duration(seconds: 18));
      if (response.statusCode != 200)
        throw 'Product unavailable. Try reading the label.';
      final product = jsonDecode(utf8.decode(response.bodyBytes))['product'];
      if (product == null) throw 'Unknown barcode.';
      final n = product['nutriments'];
      if (mounted)
        edit(null, {
          'name': product['product_name'] ?? '',
          'grams': 100,
          'calories': n['energy-kcal_100g'],
          'protein': n['proteins_100g'],
          'carbs': n['carbohydrates_100g'],
          'fat': n['fat_100g'],
        });
      return;
    }
    if (kind == 'ocr') {
      final raw = value.toString();
      if (raw.trim().isEmpty) throw 'No label text detected.';
      if (!await confirm(
        'Check serving units',
        'Only use values per 100 g. Verify every field before saving.\n\n${raw.length > 350 ? raw.substring(0, 350) : raw}',
        'Review',
      ))
        return;
      num? read(String pattern) => num.tryParse(
        RegExp(pattern, caseSensitive: false).firstMatch(raw)?.group(1) ?? '',
      );
      if (mounted)
        edit(null, {
          'grams': 100,
          'calories': read(r'(?:energy|calories)\s*:?\s*([\d.]+)'),
          'protein': read(r'protein\s*:?\s*([\d.]+)'),
          'carbs': read(r'carbohydrates?\s*:?\s*([\d.]+)'),
          'fat': read(r'(?:total )?fat\s*:?\s*([\d.]+)'),
        });
      return;
    }
    final choices = kind == 'menu'
        ? value
              .toString()
              .split('\n')
              .where((s) => s.trim().isNotEmpty)
              .take(100)
              .toList()
        : List<String>.from(value);
    final selected = await showDialog<String>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(
          kind == 'menu'
              ? 'Find a menu item'
              : 'Possible labels • verify before adding',
        ),
        children: [
          for (final label in choices)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, label),
              child: Text(label),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, ''),
            child: Text(t('Search all foods','सभी भोजन खोजें','Saare foods','সব খাবার খুঁজুন')),
          ),
        ],
      ),
    );
    if (selected != null) {
      await foods(selected.replaceAll(RegExp(r'[₹0-9]+'), '').trim());
      if (kind == 'labels' && profile['photos'] == true)
        photo = await thumbnail(bytes);
    }
  }

  Future<String> thumbnail(Uint8List bytes) => compute(makeThumbnail, bytes);
  Widget metrics() {
    final meal = periodItems(history, span);
    final weights = Map<String, dynamic>.from(profile['weights'] ?? {});
    final dates = weights.keys.toList()..sort();
    final b = bmi(profile['kg'], profile['cm']);
    final water = profile['waterDay'] == today ? profile['water'] ?? 0 : 0;
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        heading(
          t('Your progress', 'आपकी प्रगति', 'Aapki progress', 'আপনার অগ্রগতি'),
        ),
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 1, label: Text(tr('Today'))),
            ButtonSegment(value: 7, label: Text(tr('7 days'))),
            ButtonSegment(value: 30, label: Text(tr('30 days'))),
          ],
          selected: {span},
          onSelectionChanged: (v) => setState(() => span = v.first),
        ),
        const SizedBox(height: 16),
        panel([
          Text(
            '${total(meal, "calories").round()} kcal',
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
          ),
          Text('Saved meals • ${span == 1 ? "today" : "last $span days"}'),
          const SizedBox(height: 12),
          for (final k in fields.skip(1))
            Text('$k    ${total(meal, k).toStringAsFixed(1)} g'),
          if(meal.isNotEmpty)...[
              const SizedBox(height:12),
              for(final field in fields.skip(1)) ...[
                Text(field),
                LinearProgressIndicator(
                  minHeight:7,
                  value:total(meal,field)/fields.skip(1).fold<double>(0,(v,k)=>v+total(meal,k)).clamp(1,double.infinity),
                ),
              ],
              Text(tr('Share by macro weight')),
            ],
            if (meal.isNotEmpty)
            TextButton(
              onPressed: () => sharePeriod(meal),
              child: Text(t('Share period PDF','रिपोर्ट साझा करें','Report share karein','রিপোর্ট শেয়ার করুন')),
            ),
        ]),
        heading(
          t('Daily targets', 'रोज़ का लक्ष्य', 'Daily goals', 'দৈনিক লক্ষ্য'),
        ),
        for (final k in ['calories', 'protein', 'waterTarget', 'cm', 'kg'])
          ListTile(
            title: Text(
              const {
                'calories': 'Energy • kcal',
                'protein': 'Protein • g',
                'waterTarget': 'Water • ml',
                'cm': 'Height • cm',
                'kg': 'Log weight • kg',
              }[k]!,
            ),
            trailing: Text(profile[k]?.toString() ?? tr('Set')),
            onTap: () => run(
              () => number(
                k,
                'Enter $k',
                max: k == 'kg' || k == 'cm' ? 500 : 20000,
              ),
            ),
          ),
        if (b != null)
          Text(
            'BMI   ${b.toStringAsFixed(1)} kg/m² • adult screening estimate',
          ),
        if (dates.isNotEmpty) ...[
          heading(t('Weight trend','वज़न','Weight trend','ওজন')),
          SizedBox(
            height: 156,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final d in dates.reversed.take(30).toList().reversed)
                  Padding(
                    padding: const EdgeInsets.all(5),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text('${weights[d]}'),
                        Container(
                          width: 24,
                          height:
                              72.0 *
                              (weights[d] as num) /
                              dates
                                  .map((s) => weights[s] as num)
                                  .reduce((a, b) => a > b ? a : b),
                          color: const Color(0xff48a786),
                        ),
                        Text(d.substring(5)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        heading(t('Water today','आज का पानी','Aaj ka paani','আজকের জল')),
        Wrap(
          spacing: 12,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('$water / ${profile["waterTarget"] ?? "—"} ml'),
            for (final delta in [-250, 250])
              OutlinedButton(
                onPressed: () => run(() async {
                  profile['waterDay'] = today;
                  profile['water'] = (water + delta).clamp(0, 100000);
                  await saveProfile();
                }),
                child: Text(delta < 0 ? '−250' : '+250'),
              ),
          ],
        ),
        ListTile(
          title: Text(tr('Health Connect • steps today')),
          subtitle: Text('Android 14+ • ${steps ?? "Tap to read"}'),
          onTap: () => run(() async {
            if (await confirm(
              'Read today’s steps?',
              'Read-only access for this screen. No steps sent to AI or saved in history.',
              'Continue',
            )) {
              steps = await device.invokeMethod<int>('steps');
              if (steps == null)
                throw 'No steps available. Check Health Connect and permissions.';
            }
          }),
        ),
        if (error.isNotEmpty) Text(error),
        Text(notice),
      ],
    );
  }

  int? steps;
  Widget heading(String title) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 14),
    child: Text(
      title,
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        letterSpacing: -.7,
      ),
    ),
  );
  Widget panel(List<Widget> children) => Container(
    padding: const EdgeInsets.all(18),
    decoration: BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainerHigh,
      borderRadius: BorderRadius.circular(24),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: children,
    ),
  );
  void sharePeriod(List<Json> values) => run(() async {
    await exportPdf([
      'FoodLens | $span ${t("days","दिन","din","দিন")} · $today',
      summary(values),
      for(final h in history)
        if(periodItems([h],span).isNotEmpty)
          '${h["date"]}  ${summary(List<Json>.from(h["items"]))}',
      notice,
    ],'FoodLens-$today.pdf');
  });
  Widget choices(String label, String field, List<String> options) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading(label),
      Wrap(
        spacing: 6,
        children: [
          for (final entry in options.asMap().entries)
            ChoiceChip(
              label: Text(entry.value),
              selected: (profile[field] ?? 0) == entry.key,
              onSelected: (_) => run(() async {
                profile[field] = entry.key;
                await saveProfile();
              }),
            ),
        ],
      ),
    ],
  );
  Widget settings() {
    final usage = profile['usage'] as Json? ?? <String, dynamic>{};
    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        heading(t('Preferences', 'सेटिंग्स', 'Settings', 'সেটিংস')),
        if (error.isNotEmpty) Text(error),
        choices(tr('Language • main controls'), 'language', [
          'English',
          'हिन्दी',
          'Hinglish',
          'বাংলা',
        ]),
        choices(tr('Appearance'), 'theme', [tr('Light'), tr('Dark'), 'AMOLED']),
        choices(tr('Goal'), 'goal', [tr('Maintain'), tr('Gain'), tr('Lose')]),
        ListTile(
          title: Text(t('Diet preferences','खानपान की पसंद','Diet preference','খাবারের পছন্দ')),
          subtitle: Text(profile['diet'] ?? tr('Add personal notes')),
          onTap: () => run(() async {
            final value = await ask(
              tr('Diet notes • kept on device'),
              initial: profile['diet'] ?? '',
            );
            if (value != null) {
              profile['diet'] = value;
              await saveProfile();
            }
          }),
        ),
        ListTile(
          title: Text(t('Daily meal reminder','भोजन का रिमाइंडर','Meal reminder','খাবারের রিমাইন্ডার')),
          subtitle: Text(profile['reminder'] ?? tr('Off • set again after reboot')),
          onTap: () => run(() async {
            final time = await showTimePicker(
              context: context,
              initialTime: const TimeOfDay(hour: 13, minute: 0),
            );
            if (time == null || !mounted) return;
            final label = time.format(context);
            if (await device.invokeMethod(
                  'remind',
                  time.hour * 60 + time.minute,
                ) ==
                true) {
              profile['reminder'] = label;
              await saveProfile();
            } else {
              throw 'Notification permission denied.';
            }
          }),
          trailing: profile['reminder'] == null
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => run(() async {
                    await device.invokeMethod('remind', -1);
                    profile.remove('reminder');
                    await saveProfile();
                  }),
                ),
        ),
        heading(t('Privacy & storage','गोपनीयता और स्टोरेज','Privacy aur storage','গোপনীয়তা ও স্টোরেজ')),
        for (final e in {
          'photos': tr('Save photo thumbnails with meals'),
          'widget': tr('Show totals on home widget'),
          'lock': tr('Require device unlock'),
        }.entries)
          SwitchListTile(
            title: Text(e.value),
            value: profile[e.key] == true,
            onChanged: (v) => run(() async {
              if (e.key == 'lock' && !await authenticate()) return;
              profile[e.key] = v;
              await protect();
              await saveProfile();
            }),
          ),
        Text(
          tr('Widget totals are hidden when lock is on. Turning photos off affects future meals only.'),
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final restore in [false, true])
              OutlinedButton(
                onPressed: () => run(() => backup(restore)),
                child: Text(restore ? tr('Restore backup') : tr('Encrypted backup')),
              ),
          ],
        ),
        const Text(
          'Backups include history and goals, excluding keys. Keep your passphrase safe.',
        ),
        heading(t('AI & usage','AI और उपयोग','AI aur usage','AI ব্যবহার')),
        ListTile(
          title: Text(t('Connect your AI','AI जोड़ें','AI connect karein','AI যুক্ত করুন')),
          subtitle: Text(
            provider?.model ?? 'OpenAI, Meta or compatible provider',
          ),
          onTap: connect,
        ),
        for (final entry in usage.entries)
          ListTile(
            title: Text(entry.key),
            subtitle: Text(
              '${entry.value["calls"]} metered calls • ${entry.value["input"]} in / ${entry.value["output"]} out • ${entry.value["cost"] == null ? "Rates unset" : "USD ${(entry.value["cost"] as num).toStringAsFixed(5)} since rates set"}',
            ),
          ),
        if (provider != null)
          OutlinedButton(
            onPressed: () => run(() async {
              final a = await ask('USD per million input tokens');
              if (a == null) return;
              final b = await ask('USD per million output tokens');
              if (b == null) return;
              final rates = [double.parse(a), double.parse(b)];
              if (rates.any((n) => n < 0 || !n.isFinite)) throw 'Invalid rate.';
              profile['rates'] = {
                ...?profile['rates'] as Json?,
                meterKey: rates,
              };
              await saveProfile();
            }),
            child: Text(tr('Set current model rates')),
          ),
        const Text(
          'Estimated cost uses your rates and reported token counts only. Check provider billing for actual charges.',
        ),
        ListTile(
          title: Text(tr('Download offline classifier')),
          subtitle: const Text(
            'Trusted ML Kit compatible TFLite • embedded labels • up to 32 MB',
          ),
          onTap: () => run(installModel),
        ),
        TextButton(
          onPressed: () => run(() async {
            await device.invokeMethod('model', Uint8List(0));
            message('Using bundled image labels.');
          }),
          child: Text(tr('Use bundled model')),
        ),
        ListTile(
          title: Text(t('Privacy policy','गोपनीयता नीति','Privacy policy','গোপনীয়তা নীতি')),
          onTap: () => launchUrl(Uri.parse(policy)),
        ),
        ListTile(
          title: Text(tr('Food sources & recipes')),
          subtitle: const Text(
            'USDA SR Legacy and FoodLens estimates • packaged foods by Open Food Facts (ODbL)',
          ),
          onTap: () => launchUrl(
            Uri.parse(
              'https://github.com/itspsr/foodlens/blob/main/assets/SOURCES.md',
            ),
          ),
        ),
        TextButton(
          onPressed: () => run(() async {
            if (await confirm(
              'Erase app data?',
              'Delete saved meals, device keys, model, goals, reminders and settings. Exported files remain.',
              'Erase',
            )) {
              await vault.deleteAll();
              await device.invokeMethod('model', Uint8List(0));
              await device.invokeMethod('remind', -1);
              await (await prefs).clear();
              profile = {};
              history = [];
              items = [];
              provider = null;
              report = '';
              photo = null;
              steps = null;
              tab = 0;
              intro = true;
              revision++;
              await protect();
              await saveProfile();
            }
          }),
          child: Text(t('Erase all FoodLens data','सारा डेटा मिटाएँ','Saara data hatayein','সব তথ্য মুছুন')),
        ),
        Text(notice),
      ],
    );
  }

  String get meterKey => '${provider?.endpoint.host} / ${provider?.model}';
  void meter(int input, int output) {
    final key = meterKey;
    final usage = profile['usage'] ??= <String, dynamic>{};
    final row = usage[key] ??= <String, dynamic>{
      'input': 0,
      'output': 0,
      'calls': 0,
    };
    row['input'] += input;
    row['output'] += output;
    row['calls']++;
    final rates = profile['rates']?[key];
    if (rates != null)
      row['cost'] =
          (row['cost'] ?? 0) + (input * rates[0] + output * rates[1]) / 1000000;
  }

  final prefs = SharedPreferences.getInstance();
  List<Json> items = [], history = [];
  String report = '', error = '';
  bool busy = false;
  int revision = 0;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    load();
  }

  Future<void> load() async {
    try {
      final store = await prefs;
      profile = Map<String, dynamic>.from(
        jsonDecode(store.getString('profile') ?? '{}'),
      );
      history = List<Json>.from(jsonDecode(store.getString('meals') ?? '[]'));
      intro = !store.containsKey('welcomed') && history.isEmpty;
      language.value = profile['language'] ?? 0;
    appearance.value = profile['theme'] ?? 0;
      locked = profile['lock'] == true;
      if (!mounted) return;
      setState(() => starting = false);
      await protect();
      await refreshWidget();
      try {
        if (await device.invokeMethod('privacy') == true)
          await launchUrl(Uri.parse(policy));
      } catch (_) {}
    } catch (_) {
      if (mounted)
        setState(() {
          starting = false;
          locked = true;
          error = 'Unable to read stored data.';
        });
    }
  }

  void message(String s) {
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(s)));
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = '';
    });
    try {
      await action();
    } catch (e) {
      if (mounted)
        setState(
          () => error = e is String
              ? e
              : 'Could not complete this action. Check connectivity, permissions or storage and retry.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<Json> post(String path, Object data) async {
    if (provider != null) {
      final result = await provider!.request(data, onUsage: meter);
      await saveProfile();
      return result;
    }
    if (!base.startsWith('https://'))
      throw 'Online analysis is not configured. Enter a meal manually.';
    final photo = data is Uint8List;
    final r = await http
        .post(
          Uri.parse('$base/$path'),
          headers: {'Content-Type': photo ? 'image/jpeg' : 'application/json'},
          body: photo ? data : jsonEncode(data),
        )
        .timeout(const Duration(seconds: 95));
    if (r.statusCode == 429) throw 'Too many requests. Try again in a minute.';
    if (r.statusCode != 200)
      throw 'Service unavailable or invalid input. Check the meal and retry.';
    return jsonDecode(utf8.decode(r.bodyBytes));
  }

  Future<bool> confirm(String title, String text, String button) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(t('Cancel','रद्द करें','Cancel','বাতিল')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(button),
            ),
          ],
        ),
      ) ??
      false;
  void scan(ImageSource source) => run(() async {
    if (provider == null && base.isEmpty) {
      await connect();
      if (!mounted || provider == null) return;
    }
    if (!await confirm(
      'Analyze a meal?',
      'The selected photo goes to ${provider == null ? 'FoodLens and OpenAI' : destination} for estimates. Provider charges may apply. Avoid people and private details. A successful scan replaces the current unsaved meal.',
      'Choose photo',
    ))
      return;
    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1440,
      maxHeight: 1440,
      requestFullMetadata: false,
    );
    if (file == null) return;
    final jpeg = await compute(compress, await file.readAsBytes());
    final result = await post('scan', jpeg);
    if (result['status'] == 'non_food')
      throw 'No food detected. Choose a meal photo.';
    if (result['status'] != 'food')
      throw 'Unclear photo. Try daylight and include the whole plate.';
    photo = profile['photos'] == true ? await thumbnail(jpeg) : null;
    items = List<Json>.from(result['items']);
    revision++;
    report = '';
  });
  Future<void> persist(List<Json> next) async {
    final store = await prefs;
    final ok = next.isEmpty
        ? await store.remove('meals')
        : await store.setString('meals', jsonEncode(next));
    if (!ok) throw "Storage unavailable.";
    history = next;
    await refreshWidget();
  }

  void edit([int? index, Json? preset]) async {
    if (index == null && items.length >= 20) {
      message("Limit of 20 items per meal.");
      return;
    }
    final old = index == null ? preset : items[index];
    final form = GlobalKey<FormState>();
    final draft = <String, dynamic>{...?old};
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(old == null ? tr('Add food') : tr('Edit food')),
        content: SingleChildScrollView(
          child: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final k in ['name', 'grams', ...fields])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: TextFormField(
                      initialValue: old?[k]?.toString(),
                      decoration: InputDecoration(
                        labelText: k == 'name'
                            ? tr('Food name')
                            : k == 'grams'
                            ? tr('Portion (g)')
                            : '$k / 100 g',
                      ),
                      keyboardType: k == 'name'
                          ? TextInputType.text
                          : const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                      validator: (s) {
                        final v = s?.trim() ?? '';
                        if (k == 'name')
                          return v.isEmpty || v.length > 70
                              ? tr('Use 1–70 characters')
                              : null;
                        final n = double.tryParse(v);
                        final max = k == 'grams'
                            ? 5000
                            : k == 'calories'
                            ? 900
                            : 100;
                        return n == null ||
                                !n.isFinite ||
                                n < 0 ||
                                n > max ||
                                (k == 'grams' && n == 0)
                            ? 'Check value (max $max)'
                            : null;
                      },
                      onSaved: (s) =>
                          draft[k] = k == 'name' ? s!.trim() : double.parse(s!),
                    ),
                  ),
                const Text(
                  'Values per 100 g. Exact recipe name changes update unchanged nutrients.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: Text(t('Cancel','रद्द करें','Cancel','বাতিল')),
          ),
          FilledButton(
            onPressed: () {
              if (form.currentState!.validate()) {
                form.currentState!.save();
                Navigator.pop(c, true);
              }
            },
            child: Text(t('Apply','लागू करें','Apply','প্রয়োগ করুন')),
          ),
        ],
      ),
    );
    if (ok == true &&
        mounted &&
        old != null &&
        draft['name'] != old['name'] &&
        fields.every((k) => draft[k] == old[k])) {
      if (catalog.isEmpty)
        catalog = await compute(
          unpack,
          (await rootBundle.load('assets/foods.json.gz')).buffer.asUint8List(),
        );
      final matches = catalog.where(
        (r) => r['name']
            .toString()
            .split(' · ')
            .first
            .toLowerCase()
            .split(' / ')
            .contains(draft['name'].toString().toLowerCase()),
      );
      if (matches.isNotEmpty) {
        for (final k in fields) {
          draft[k] = matches.first[k];
        }
      } else if (!mounted ||
          !await confirm(
            'Keep previous nutrients?',
            'No exact catalog match. Keep values only for a spelling change. Otherwise replace from the catalog.',
            'Keep values',
          ))
        return;
    }
    if (ok == true && mounted)
      setState(() {
        if (old == null ||
            draft['name'] != old['name'] ||
            fields.any((k) => draft[k] != old[k]))
          draft['confidence'] = null;
        if (index == null) {
          draft.putIfAbsent("confidence",()=>null);
          items.add(draft);
        } else {
          items[index] = draft;
        }
        report = '';
        revision++;
      });
  }

  void feedback() => run(() async {
    final reason = await showDialog<FeedbackReason>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(t('Report this AI result?', 'AI के जवाब की शिकायत करें?', 'AI result report karein?', 'AI ফলাফল রিপোর্ট করবেন?')),
        children: [
          Padding(padding:const EdgeInsets.symmetric(horizontal:24),child:Text(t(
            'Only the category is sent. We count reports without your name, photo, meal or API key.',
            'सिर्फ़ श्रेणी भेजी जाएगी। गिनती में नाम, फ़ोटो, भोजन या API कुंजी शामिल नहीं हैं।',
            'Sirf category bhejenge. Naam, photo, meal aur API key nahi.',
            'শুধু বিভাগ পাঠানো হবে। নাম, ছবি, খাবার বা API কী পাঠানো হবে না।'))),
          for (final r in FeedbackReason.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(c, r),
              child: Text(r==FeedbackReason.wrong ? t('Wrong','गलत','Galat','ভুল') : t('Offensive','आपत्तिजनक','Offensive','আপত্তিকর')),
            ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c),
            child: Text(t('Cancel','रद्द करें','Cancel','বাতিল')),
          ),
        ],
      ),
    );
    if (reason == null) return;
    if (!await sendFeedback(reason)) {
      throw t('Could not confirm delivery. Try again later.', 'पुष्टि नहीं हो सकी। बाद में कोशिश करें।','Confirmation nahi mila. Baad mein try karein.','নিশ্চিত করা যায়নি। পরে চেষ্টা করুন।');
    }
    message(t('Report received.','शिकायत मिली।','Report mil gayi.','রিপোর্ট পাওয়া গেছে।'));
  });
  Future<void> exportPdf(List<String> lines,String filename) async {
    final bytes = await device.invokeMethod<Uint8List>('pdf',lines);
    if(bytes==null || bytes.isEmpty) throw StateError('PDF');
    await Printing.sharePdf(bytes:bytes,filename:filename);
  }
  void share() => run(() => exportPdf([
      'FoodLens', summary(items),
      for(final i in items) '${i["name"]}  ${i["grams"]} g  |  ${summary([i])}',
      if(report.isNotEmpty) report, notice,
    ],'FoodLens.pdf'));
  @override
  Widget build(BuildContext context) {
    if (starting)
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (locked)
      return Scaffold(
        body: Center(
          child: FilledButton.icon(
            icon: const Icon(Icons.lock),
            onPressed: () async {
              if (await authenticate() && mounted)
                setState(() => locked = false);
            },
            label: Text(tr('Unlock FoodLens')),
          ),
        ),
      );
    if (intro)
      return Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(28),
            children: [
              const SizedBox(height: 48),
              Align(
                alignment: Alignment.centerLeft,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: Image.asset('play/icon.png', width: 96),
                ),
              ),
              const SizedBox(height: 40),
              TweenAnimationBuilder<double>(
                duration: const Duration(milliseconds: 560),
                tween: Tween(begin: 0.0, end: 1.0),
                builder: (_, v, child) => Opacity(opacity: v, child: child),
                child: const Text(
                  'Your plate,\nin focus.',
                  style: TextStyle(
                    fontSize: 46,
                    height: 1.05,
                    letterSpacing: -2,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Search foods offline or connect your own AI to review a photo. Choose what to save on this device.',
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 24),
              Text(notice),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () async {
                  await (await prefs).setBool('welcomed', true);
                  if (mounted) setState(() => intro = false);
                },
                child: const Text('Get started'),
              ),
              TextButton(
                onPressed: () => launchUrl(Uri.parse(policy)),
                child: Text(t('Privacy policy','गोपनीयता नीति','Privacy policy','গোপনীয়তা নীতি')),
              ),
            ],
          ),
        ),
      );
    final title = Theme.of(context).textTheme.titleLarge;
    final saved = periodItems(history, 1);
    final dark = Theme.of(context).brightness == Brightness.dark;
    final energy = [
      total(items, 'protein') * 4,
      total(items, 'carbs') * 4,
      total(items, 'fat') * 9,
    ];
    final sum = energy.reduce((a, b) => a + b);
    return Scaffold(
      appBar: AppBar(
        leading: Padding(
          padding: const EdgeInsets.all(10),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset('play/icon.png'),
          ),
        ),
        titleSpacing: 0,
        title: Text(
          'FoodLens',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: dark ? Colors.white : green,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => launchUrl(Uri.parse(policy)),
            child: Text(t('Privacy','गोपनीयता','Privacy','গোপনীয়তা')),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (v) {
          if (!busy) {
            HapticFeedback.selectionClick();
            setState(() {
              tab = v;
              error = '';
            });
          }
        },
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.restaurant_outlined),
            label: t('Journal', 'डायरी', 'Diary', 'ডায়েরি'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.insights),
            label: t('Progress', 'प्रगति', 'Progress', 'অগ্রগতি'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.tune),
            label: t('Settings', 'सेटिंग्स', 'Settings', 'সেটিংস'),
          ),
        ],
      ),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: KeyedSubtree(
              key: ValueKey(tab),
              child: tab == 1
                  ? metrics()
                  : tab == 2
                  ? settings()
                  : ListView(
                      padding: const EdgeInsets.all(18),
                      children: [
                        if (busy) const LinearProgressIndicator(),
                        Text(
                          t(
                            'What’s on your plate?',
                            'आज क्या खाया?',
                            'Aaj kya khaya?',
                            'আজ কী খেলেন?',
                          ),
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -1,
                          ),
                        ),
                        Text(notice),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: green,
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t(
                                  'TODAY  /  SAVED',
                                  'आज  /  सेव',
                                  'AAJ  /  SAVED',
                                  'আজ  /  সংরক্ষিত',
                                ),
                                style: const TextStyle(
                                  color: Color(0xffb6ebc2),
                                  letterSpacing: 2,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                '${total(saved, "calories").round()} kcal',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 32,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                '${total(saved, "protein").round()} g protein    ${total(saved, "carbs").round()} g carbs    ${total(saved, "fat").round()} g fat',
                                style: const TextStyle(color: Colors.white),
                              ),
                              for (final k in ['calories', 'protein'])
                                if (profile[k] != null) ...[
                                  Text(
                                    '$k / ${profile[k]}',
                                    style: const TextStyle(color: Colors.white),
                                  ),
                                  LinearProgressIndicator(
                                    value: (total(saved, k) / profile[k])
                                        .clamp(0, 1)
                                        .toDouble(),
                                    color: Colors.orange,
                                  ),
                                ],
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          children: [
                            FilledButton.icon(
                              onPressed: () => scan(ImageSource.camera),
                              icon: const Icon(Icons.camera_alt),
                              label: Text(t('Camera','कैमरा','Camera','ক্যামেরা')),
                            ),
                            OutlinedButton.icon(
                              onPressed: () => scan(ImageSource.gallery),
                              icon: const Icon(Icons.photo),
                              label: Text(t('Gallery','गैलरी','Gallery','গ্যালারি')),
                            ),
                            TextButton(
                              onPressed: items.length < 20
                                  ? () => edit()
                                  : null,
                              child: Text(t('Enter manually','खुद जोड़ें','Khud add karein','নিজে যোগ করুন')),
                            ),
                          ],
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.tune, color: green),
                          title: Text(
                            provider == null ? t('Connect your AI','AI जोड़ें','AI connect karein','AI যুক্ত করুন') : destination,
                          ),
                          subtitle: Text(
                            provider?.model ??
                                (base.isEmpty
                                    ? 'Use your own model or API key'
                                    : 'Optional provider override'),
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: connect,
                        ),
                        if (error.isNotEmpty)
                          Text(
                            error,
                            style: const TextStyle(color: Colors.red),
                          ),
                        if (items.isEmpty) ...[
                          FilledButton.tonalIcon(
                            onPressed: () => run(() => foods()),
                            icon: const Icon(Icons.search),
                            label: Text(
                              t(
                                'Search offline foods',
                                'भोजन खोजें',
                                'Food dhundhein',
                                'খাবার খুঁজুন',
                              ),
                            ),
                          ),
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final tool in [
                                (
                                  'labels',
                                  t('Offline scan','ऑफ़लाइन स्कैन','Offline scan','অফলাইন স্ক্যান'),
                                  Icons.center_focus_strong,
                                ),
                                ('ocr', t('Label','लेबल','Label','লেবেল'), Icons.article_outlined),
                                ('barcode', t('Barcode','बारकोड','Barcode','বারকোড'), Icons.qr_code_scanner),
                                ('menu', t('Menu','मेन्यू','Menu','মেনু'), Icons.menu_book),
                                ('voice', t('Voice','आवाज़','Awaaz','কণ্ঠ'), Icons.mic_none),
                              ])
                                ActionChip(
                                  avatar: Icon(tool.$3, size: 18),
                                  label: Text(tool.$2),
                                  onPressed: () =>
                                      run(() => localScan(tool.$1)),
                                ),
                            ],
                          ),
                        ],
                        if (items.isNotEmpty)
                          TextButton(
                            onPressed: () => run(() => foods()),
                            child: Text(t('Add from catalog','सूची से जोड़ें','List se jodein','তালিকা থেকে যোগ করুন')),
                          ),
                        if (items.isNotEmpty) ...[
                          Card(
                            color: green,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${total(items, "calories").round()} kcal',
                                    style: const TextStyle(
                                      fontSize: 34,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (sum > 0)
                                    Row(
                                      children: [
                                        for (int j = 0; j < 3; j++)
                                          if (energy[j] > 0)
                                            Expanded(
                                              flex:
                                                  1 +
                                                  (energy[j] / sum * 1000)
                                                      .round(),
                                              child: Container(
                                                height: 12,
                                                color: const [
                                                  Color(0xff9deac5),
                                                  Color(0xffffcc51),
                                                  Color(0xffff8c62),
                                                ][j],
                                              ),
                                            ),
                                      ],
                                    ),
                                  const SizedBox(height: 10),
                                  for (int j = 0; j < 3; j++)
                                    Text(
                                      '${fields[j + 1]}   ${total(items, fields[j + 1]).toStringAsFixed(1)} g   ${sum == 0 ? "" : "${(100 * energy[j] / sum).round()}% of macro energy"}',
                                      style: TextStyle(
                                        color: const [
                                          Color(0xff9deac5),
                                          Color(0xffffcc51),
                                          Color(0xffffaa88),
                                        ][j],
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          for (int j = 0; j < items.length; j++) food(j),
                          if (report.isNotEmpty) SelectableText(report),
                          Wrap(
                            spacing: 8,
                            children: [
                              FilledButton(
                                onPressed: () => run(() async {
                                  if (provider == null && base.isEmpty) {
                                    await connect();
                                    if (!mounted || provider == null) return;
                                  }
                                  if (await confirm(
                                    tr('Generate report?'),
                                    'Send the listed foods and nutrients to ${provider == null ? 'FoodLens and Meta' : destination} for a written summary. Provider charges may apply.',
                                    tr('Send'),
                                  ))
                                    report = (await post('report', {
                                      'language': reportLanguage,
                                      'items': items,
                                    }))['report'];
                                }),
                                child: Text(t('AI report','AI रिपोर्ट','AI report','AI রিপোর্ট')),
                              ),
                              OutlinedButton(
                                onPressed: share,
                                child: Text(t('Share PDF','PDF साझा करें','PDF share karein','PDF শেয়ার করুন')),
                              ),
                              OutlinedButton(
                                onPressed: () => run(() async {
                                  await persist([
                                    {
                                      if (photo != null) 'photo': photo,
                                      'date': DateTime.now()
                                          .toLocal()
                                          .toString()
                                          .split('.')
                                          .first,
                                      'items': jsonDecode(jsonEncode(items)),
                                      'report': report,
                                    },
                                    ...history,
                                  ]);
                                  message(tr('Saved on this device.'));
                                }),
                                child: Text(t('Save meal','भोजन सहेजें','Meal save karein','খাবার সংরক্ষণ করুন')),
                              ),
                              TextButton(
                                onPressed: feedback,
                                child: Text(
                                  tr('Report wrong or offensive AI result'),
                                ),
                              ),
                              TextButton(
                                onPressed: () => setState(() {
                                  items = [];
                                  photo = null;
                                  report = '';
                                  revision++;
                                }),
                                child: Text(t('Clear current meal','मौजूदा भोजन हटाएँ','Meal hatayein','বর্তমান খাবার সরান')),
                              ),
                            ],
                          ),
                        ],
                        const Divider(),
                        Text(t('Meal history','भोजन का इतिहास','Purane meals','খাবারের ইতিহাস'), style: title),
                        if (history.isEmpty)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              'Saved meals will appear here, even offline.',
                            ),
                          ),
                        if (history.isEmpty && items.isEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 24),
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHigh,
                              borderRadius: BorderRadius.circular(24),
                            ),
                            child: const Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.center_focus_strong,
                                  size: 36,
                                  color: green,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'For a clearer estimate',
                                  style: TextStyle(
                                    fontSize: 20,
                                    color: green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Photograph the whole plate from above in good light. Keep each dish visible.',
                                ),
                                SizedBox(height: 14),
                                Text(
                                  'Check portions in grams. A photo can miss ingredients like oil or ghee.',
                                ),
                              ],
                            ),
                          ),
                        for (final h in history)
                          ListTile(
                            leading: h['photo'] == null
                                ? null
                                : Image.memory(
                                    base64Decode(h['photo']),
                                    width: 48,
                                    height: 48,
                                    fit: BoxFit.cover,
                                  ),
                            title: Text(h['date']),
                            subtitle: Text(
                              summary(List<Json>.from(h['items'])),
                            ),
                            onTap: () => setState(() {
                              items = List<Json>.from(
                                jsonDecode(jsonEncode(h['items'])),
                              );
                              photo = h['photo'];
                              report = h['report'];
                              revision++;
                            }),
                            trailing: IconButton(
                              tooltip: tr('Delete meal'),
                              onPressed: () => run(() async {
                                if (await confirm(
                                  'Delete meal?',
                                  h['date'],
                                  'Delete',
                                ))
                                  await persist([...history]..remove(h));
                              }),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ),
                        if (history.isNotEmpty || items.isNotEmpty)
                          TextButton(
                            onPressed: () => run(() async {
                              if (await confirm(
                                'Delete local data?',
                                'Remove all meals and the current report. Shared copies and submitted feedback are separate.',
                                'Delete all',
                              )) {
                                await persist([]);
                                items = [];
                                photo = null;
                                report = '';
                                revision++;
                              }
                            }),
                            child: Text(t('Delete all local meals','सभी भोजन मिटाएँ','Saare meals hatayein','সব খাবার মুছুন')),
                          ),
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget food(int j) {
    final i = items[j];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    i['name'],
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: tr('Replace food'),
                  onPressed: () => run(() => foods('', j)),
                  icon: const Icon(Icons.swap_horiz),
                ),
                IconButton(
                  tooltip: tr('Edit food'),
                  onPressed: () => edit(j),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: tr('Remove'),
                  onPressed: () => setState(() {
                    items.removeAt(j);
                    report = '';
                    revision++;
                  }),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            Text(
              i['confidence'] == null
                  ? 'Manual entry'
                  : 'AI confidence ${(i["confidence"] * 100).round()}%',
            ),
            const SizedBox(height: 8),
            TextFormField(
              key: ValueKey('$revision-$j'),
              initialValue: i['grams'].toString(),
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(labelText: tr('Grams')),
              autovalidateMode: AutovalidateMode.onUserInteraction,
              validator: (s) => valid(s) == null
                  ? 'Use 0–5000 g, above zero. Last valid portion retained.'
                  : null,
              onChanged: (s) {
                final n = valid(s);
                if (n != null)
                  setState(() {
                    i['grams'] = n;
                    report = '';
                  });
              },
            ),
            Text(summary([i])),
          ],
        ),
      ),
    );
  }

  double? valid(String? s) {
    final n = double.tryParse(s ?? '');
    return n != null && n > 0 && n <= 5000 ? n : null;
  }
}
