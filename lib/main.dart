import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ui.dart';

const _accent = Color(0xFFEF4444);

void main() => runApp(const TadribApp());

class TadribApp extends StatelessWidget {
  const TadribApp({super.key});
  @override
  Widget build(BuildContext context) =>
      MaterialApp(debugShowCheckedModeBanner: false, theme: appTheme(_accent), home: const Home());
}

class Rec {
  Rec(this.date, this.ex, this.sets, this.reps, this.kg);
  String date;
  String ex;
  int sets;
  int reps;
  double kg;
  Map<String, dynamic> toJson() => {'d': date, 'e': ex, 's': sets, 'r': reps, 'k': kg};
  static Rec from(Map<String, dynamic> j) => Rec(j['d'] as String, j['e'] as String, j['s'] as int,
      j['r'] as int, (j['k'] as num).toDouble());
}

class Home extends StatefulWidget {
  const Home({super.key});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  bool ar = false;
  List<Rec> log = [];
  S get s => S(ar);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('tadrib.log');
    setState(() {
      ar = p.getBool('tadrib.ar') ?? false;
      log = raw == null
          ? <Rec>[]
          : (jsonDecode(raw) as List).map((e) => Rec.from(e as Map<String, dynamic>)).toList();
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString('tadrib.log', jsonEncode(log.map((x) => x.toJson()).toList()));
  }

  Future<void> _add() async {
    final ex = TextEditingController();
    final sets = TextEditingController(text: '3');
    final reps = TextEditingController(text: '10');
    final kg = TextEditingController(text: '20');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => Directionality(
        textDirection: ar ? TextDirection.rtl : TextDirection.ltr,
        child: AlertDialog(
          backgroundColor: const Color(0xFF11141F),
          title: Text(s.t('Log an exercise', 'سجّل تمرين')),
          content: SingleChildScrollView(
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextField(
                  controller: ex, decoration: InputDecoration(labelText: s.t('Exercise', 'التمرين'))),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                    child: TextField(
                        controller: sets,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.t('Sets', 'مجموعات')))),
                const SizedBox(width: 8),
                Expanded(
                    child: TextField(
                        controller: reps,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(labelText: s.t('Reps', 'تكرار')))),
              ]),
              const SizedBox(height: 10),
              TextField(
                  controller: kg,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(labelText: s.t('Weight', 'الوزن'), suffixText: 'kg')),
            ]),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(s.t('Cancel', 'إلغاء'))),
            TextButton(onPressed: () => Navigator.pop(ctx, true), child: Text(s.t('Save', 'حفظ'))),
          ],
        ),
      ),
    );
    if (ok != true || ex.text.trim().isEmpty) return;
    setState(() => log.insert(
        0,
        Rec(
            iso(DateTime.now()),
            ex.text.trim(),
            int.tryParse(sets.text.trim()) ?? 1,
            int.tryParse(reps.text.trim()) ?? 1,
            double.tryParse(kg.text.trim().replaceAll(',', '.')) ?? 0)));
    _save();
  }

  @override
  Widget build(BuildContext context) {
    final volume = log.fold<double>(0, (p, x) => p + x.sets * x.reps * x.kg);
    final today = iso(DateTime.now());
    final todayCount = log.where((x) => x.date == today).length;
    final dates = <String>[];
    for (final x in log) {
      if (!dates.contains(x.date)) dates.add(x.date);
    }
    return Screen(
      title: 'TADRIB',
      accent: _accent,
      ar: ar,
      onLang: () {
        setState(() => ar = !ar);
        SharedPreferences.getInstance().then((p) => p.setBool('tadrib.ar', ar));
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
        children: [
          Text(s.t('What you lifted, written down.', 'اللي شلته، مكتوب.'),
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900, height: 1.15)),
          const SizedBox(height: 6),
          Text(
              s.t('One line per exercise: sets, reps and weight. Next week you know what to beat.',
                  'سطر لكل تمرين: مجموعات وتكرار ووزن. الأسبوع الجاي تعرف تكسر إيه.'),
              style: const TextStyle(color: Color(0xFF9AA3B8), height: 1.5)),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: _stat(s.t('Today', 'النهاردة'), '$todayCount', Colors.white)),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Entries', 'السجلات'), '${log.length}', _accent)),
            const SizedBox(width: 10),
            Expanded(child: _stat(s.t('Volume', 'الحجم'), '${volume.round()}', const Color(0xFF4ADE80))),
          ]),
          const SizedBox(height: 16),
          Solid(
              label: s.t('Log an exercise', 'سجّل تمرين'),
              accent: _accent,
              icon: Icons.fitness_center,
              onTap: _add),
          const SizedBox(height: 20),
          if (log.isEmpty)
            Panel(
                child: Text(s.t('Nothing logged yet.', 'مفيش حاجة متسجلة.'),
                    style: const TextStyle(color: Color(0xFF9AA3B8)))),
          ...dates.map((d) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8, right: 4, left: 4),
                    child: Text(d == today ? s.t('Today', 'النهاردة') : d,
                        style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: d == today ? _accent : const Color(0xFFB9C2D6))),
                  ),
                  ...log.where((x) => x.date == d).map((x) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Panel(
                          pad: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          child: Row(children: [
                            Expanded(
                              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(x.ex, style: const TextStyle(fontWeight: FontWeight.w700)),
                                const SizedBox(height: 3),
                                Text('${x.sets} × ${x.reps} · ${x.kg.toStringAsFixed(1)} kg',
                                    style: const TextStyle(fontSize: 12, color: Color(0xFF8C96AE))),
                              ]),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18, color: Color(0xFF6E778C)),
                              onPressed: () {
                                setState(() => log.remove(x));
                                _save();
                              },
                            ),
                          ]),
                        ),
                      )),
                ]),
              )),
        ],
      ),
    );
  }

  Widget _stat(String label, String value, Color color) => Panel(
        pad: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Color(0xFF8C96AE))),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: color)),
        ]),
      );
}
