import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

void main() => runApp(const HamdyApp());

class HamdyApp extends StatelessWidget {
  const HamdyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hamdy ai',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorSchemeSeed: const Color(0xFF7C4DFF),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const HomePage(),
    );
  }
}

class VoiceStyle {
  final String name;
  final IconData icon;
  final double pitch;
  final double rate;
  final List<Color> colors;
  const VoiceStyle(this.name, this.icon, this.pitch, this.rate, this.colors);
}

const styles = <VoiceStyle>[
  VoiceStyle('عادي', Icons.record_voice_over, 1.0, 0.5,
      [Color(0xFF7C4DFF), Color(0xFF536DFE)]),
  VoiceStyle('معلق حماسي', Icons.sports_soccer, 1.15, 0.72,
      [Color(0xFFFF6D00), Color(0xFFFF1744)]),
  VoiceStyle('إعلان ترويجي', Icons.campaign, 0.9, 0.58,
      [Color(0xFF00BFA5), Color(0xFF00B0FF)]),
  VoiceStyle('صوت عميق', Icons.graphic_eq, 0.6, 0.45,
      [Color(0xFF6A1B9A), Color(0xFF283593)]),
  VoiceStyle('صوت رفيع', Icons.child_care, 1.7, 0.55,
      [Color(0xFFFF4081), Color(0xFFFFAB40)]),
  VoiceStyle('حكايات هادئة', Icons.nightlight_round, 0.95, 0.36,
      [Color(0xFF1DE9B6), Color(0xFF3D5AFE)]),
];

const languages = <String, String>{
  'العربية': 'ar',
  'English': 'en-US',
  'Français': 'fr-FR',
  'Español': 'es-ES',
  'Deutsch': 'de-DE',
};

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _controller = TextEditingController();

  String _langName = 'العربية';
  int _styleIndex = 0;
  double _pitch = 1.0;
  double _rate = 0.5;
  double _volume = 1.0;
  bool _speaking = false;
  bool _saving = false;
  List<Map<String, String>> _voices = [];
  String? _voiceName;

  @override
  void initState() {
    super.initState();
    _tts.setStartHandler(() {
      if (mounted) setState(() => _speaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setCancelHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    _tts.setErrorHandler((msg) {
      if (mounted) {
        setState(() => _speaking = false);
        _toast('حدث خطأ في الصوت: $msg');
      }
    });
    _loadLanguage();
  }

  @override
  void dispose() {
    _tts.stop();
    _controller.dispose();
    super.dispose();
  }

  void _toast(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(m)));
  }

  Future<void> _loadLanguage() async {
    final code = languages[_langName]!;
    try {
      final ok = await _tts.isLanguageAvailable(code);
      if (ok != true) {
        _toast(
            'هذه اللغة غير مثبتة على جهازك. ثبّت بيانات الصوت من إعدادات الجهاز > تحويل النص إلى كلام.');
      }
      await _tts.setLanguage(code);
      final raw = await _tts.getVoices;
      final prefix = code.substring(0, 2).toLowerCase();
      final list = <Map<String, String>>[];
      final seen = <String>{};
      if (raw is List) {
        for (final v in raw) {
          if (v is Map) {
            final name = v['name']?.toString();
            final loc = v['locale']?.toString();
            if (name == null || loc == null) continue;
            if (!loc.toLowerCase().replaceAll('_', '-').startsWith(prefix)) {
              continue;
            }
            if (seen.add(name)) list.add({'name': name, 'locale': loc});
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _voices = list;
        _voiceName = list.isNotEmpty ? list.first['name'] : null;
      });
    } catch (e) {
      _toast('تعذر تحميل أصوات الجهاز. تأكد من وجود محرك تحويل النص إلى كلام.');
    }
  }

  Future<void> _apply() async {
    await _tts.setLanguage(languages[_langName]!);
    if (_voiceName != null) {
      final v = _voices.firstWhere((e) => e['name'] == _voiceName,
          orElse: () => <String, String>{});
      if (v.isNotEmpty) await _tts.setVoice(v);
    }
    await _tts.setPitch(_pitch);
    await _tts.setSpeechRate(_rate);
    await _tts.setVolume(_volume);
  }

  Future<void> _speak() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _toast('اكتب نصًا أولًا');
      return;
    }
    try {
      await _tts.stop();
      await _apply();
      final r = await _tts.speak(text);
      if (r != 1) _toast('تعذر تشغيل الصوت');
    } catch (e) {
      _toast('تعذر تشغيل الصوت: $e');
    }
  }

  Future<void> _stop() async {
    await _tts.stop();
    if (mounted) setState(() => _speaking = false);
  }

  Future<void> _save() async {
    final text = _controller.text.trim();
    if (text.isEmpty) {
      _toast('اكتب نصًا أولًا');
      return;
    }
    setState(() => _saving = true);
    try {
      await _tts.stop();
      await _apply();
      final name = 'hamdy_ai_${DateTime.now().millisecondsSinceEpoch}.wav';
      final r = await _tts.synthesizeToFile(text, name);
      if (r == 1) {
        _toast(
            'تم الحفظ: $name\nالمسار: Android/data/com.hamdy.hamdy_ai/files');
      } else {
        _toast('تعذر حفظ الملف الصوتي');
      }
    } catch (e) {
      _toast('تعذر حفظ الملف الصوتي: $e');
    }
    if (mounted) setState(() => _saving = false);
  }

  void _pickStyle(int i) {
    setState(() {
      _styleIndex = i;
      _pitch = styles[i].pitch;
      _rate = styles[i].rate;
    });
  }

  Widget _card({required Widget child}) => Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.07),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.12)),
        ),
        child: child,
      );

  Widget _title(String t, IconData i, Color c) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(children: [
          Icon(i, color: c, size: 20),
          const SizedBox(width: 8),
          Text(t, style: const TextStyle(fontWeight: FontWeight.bold)),
        ]),
      );

  Widget _slider(String label, double v, double min, double max,
      Color color, ValueChanged<double> onChanged) {
    return Row(children: [
      SizedBox(width: 62, child: Text(label)),
      Expanded(
        child: SliderTheme(
          data: SliderTheme.of(context)
              .copyWith(activeTrackColor: color, thumbColor: color),
          child: Slider(value: v, min: min, max: max, onChanged: onChanged),
        ),
      ),
      SizedBox(width: 38, child: Text(v.toStringAsFixed(2))),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final w = (MediaQuery.of(context).size.width - 32 - 28 - 10) / 2;
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF1A0B3B), Color(0xFF0D1B4D), Color(0xFF0B3B3B)],
          ),
        ),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(children: [
                Container(
                  width: 54,
                  height: 54,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(
                        colors: [Color(0xFF7C4DFF), Color(0xFFFF4081)]),
                  ),
                  child: const Text('H',
                      style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Hamdy ai',
                        style: TextStyle(
                            fontSize: 26, fontWeight: FontWeight.bold)),
                    Text('حوّل نصك إلى صوت إنسان',
                        style: TextStyle(color: Colors.white70)),
                  ],
                ),
              ]),
              const SizedBox(height: 18),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title('النص', Icons.edit_note, const Color(0xFFFFAB40)),
                    TextField(
                      controller: _controller,
                      maxLines: 6,
                      maxLength: 3900,
                      decoration: InputDecoration(
                        hintText: 'اكتب أو الصق النص هنا...',
                        filled: true,
                        fillColor: Colors.black.withOpacity(0.25),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () => setState(_controller.clear),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title('اللغة', Icons.language, const Color(0xFF40C4FF)),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: languages.keys
                          .map((k) => ChoiceChip(
                                label: Text(k),
                                selected: _langName == k,
                                selectedColor: const Color(0xFF7C4DFF),
                                onSelected: (_) {
                                  setState(() => _langName = k);
                                  _loadLanguage();
                                },
                              ))
                          .toList(),
                    ),
                  ],
                ),
              ),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title('أسلوب الصوت', Icons.palette,
                        const Color(0xFFFF4081)),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: List.generate(styles.length, (i) {
                        final s = styles[i];
                        final sel = i == _styleIndex;
                        return GestureDetector(
                          onTap: () => _pickStyle(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            width: w,
                            padding: const EdgeInsets.symmetric(
                                vertical: 14, horizontal: 8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: s.colors),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                  color: sel ? Colors.white : Colors.transparent,
                                  width: 2.5),
                            ),
                            child: Column(children: [
                              Icon(s.icon, size: 28, color: Colors.white),
                              const SizedBox(height: 6),
                              Text(s.name,
                                  style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white)),
                            ]),
                          ),
                        );
                      }),
                    ),
                  ],
                ),
              ),
              _card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _title('الصوت والتحكم', Icons.tune,
                        const Color(0xFF69F0AE)),
                    if (_voices.isEmpty)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: Text(
                            'سيتم استخدام الصوت الافتراضي للجهاز لهذه اللغة.',
                            style: TextStyle(color: Colors.white70)),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: DropdownButtonFormField<String>(
                          value: _voiceName,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: 'اختر صوتًا',
                            filled: true,
                            fillColor: Colors.black.withOpacity(0.25),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(16),
                              borderSide: BorderSide.none,
                            ),
                          ),
                          items: List.generate(
                            _voices.length,
                            (i) => DropdownMenuItem(
                              value: _voices[i]['name'],
                              child: Text(
                                  'صوت ${i + 1} • ${_voices[i]['locale']}',
                                  overflow: TextOverflow.ellipsis),
                            ),
                          ),
                          onChanged: (v) => setState(() => _voiceName = v),
                        ),
                      ),
                    _slider('الحدة', _pitch, 0.5, 2.0,
                        const Color(0xFFFF4081), (v) => setState(() => _pitch = v)),
                    _slider('السرعة', _rate, 0.2, 1.0,
                        const Color(0xFFFFAB40), (v) => setState(() => _rate = v)),
                    _slider('الصوت', _volume, 0.0, 1.0,
                        const Color(0xFF40C4FF), (v) => setState(() => _volume = v)),
                  ],
                ),
              ),
              SizedBox(
                height: 58,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(30),
                    gradient: LinearGradient(
                      colors: _speaking
                          ? const [Color(0xFFFF1744), Color(0xFFFF6D00)]
                          : const [Color(0xFF7C4DFF), Color(0xFFFF4081)],
                    ),
                  ),
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30)),
                    ),
                    onPressed: _speaking ? _stop : _speak,
                    icon: Icon(_speaking ? Icons.stop : Icons.play_arrow,
                        size: 30),
                    label: Text(_speaking ? 'إيقاف' : 'تشغيل الصوت',
                        style: const TextStyle(
                            fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF69F0AE),
                    side: const BorderSide(color: Color(0xFF69F0AE)),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: _saving ? null : _save,
                  icon: _saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.save_alt),
                  label: const Text('حفظ كملف صوتي'),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}
