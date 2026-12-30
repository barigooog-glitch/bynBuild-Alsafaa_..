import 'l10n.dart';
import 'extras.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AdhkarPage extends StatelessWidget {
  const AdhkarPage({super.key});

  static const tasbih = {
    'category': 'التسبيح',
    'array': [
      {'text': 'سبحان الله', 'count': 33},
      {'text': 'الحمد لله', 'count': 33},
      {'text': 'الله أكبر', 'count': 34},
      {'text': 'أستغفر الله', 'count': 100},
      {'text': 'سبحان الله وبحمده', 'count': 100},
    ],
  };

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('الأذكار'))),
        body: FutureBuilder(
          future: rootBundle.loadString('assets/data/adhkar.json'),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final all = [tasbih, ...jsonDecode(snap.data!) as List];
            return ListView.builder(
              itemCount: all.length,
              itemBuilder: (context, i) {
                final c = all[i] as Map;
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: const BorderSide(color: Color(0xffd4af37), width: 1.5),
                  ),
                  child: ListTile(
                    // الصورة رقمها هو ترتيب العنوان (0 للتسبيح).
                    leading: Image.asset('${Look.folder('adhkar')}/$i.png',
                        width: 52, height: 52, cacheWidth: 160),
                    title: Text(tr('${c['category']}')),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(builder: (_) => DhikrPage(c)),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
}

class DhikrPage extends StatefulWidget {
  const DhikrPage(this.category, {super.key});
  final Map<dynamic, dynamic> category;

  @override
  State<DhikrPage> createState() => _DhikrPageState();
}

class _DhikrPageState extends State<DhikrPage> {
  final done = <int, int>{};

  @override
  Widget build(BuildContext context) {
    final items = widget.category['array'] as List;
    return Scaffold(
      appBar: AppBar(title: Text(tr('${widget.category['category']}'))),
      body: ListView.builder(
        padding: const EdgeInsets.all(12),
        itemCount: items.length,
        itemBuilder: (context, i) {
          final item = items[i] as Map;
          final total = item['count'] as int? ?? 1;
          final n = done[i] ?? 0;
          return Card(
            color: n >= total
                ? Theme.of(context).colorScheme.primaryContainer
                : null,
            child: InkWell(
              onTap: n < total ? () => setState(() => done[i] = n + 1) : null,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text('${item['text']}\n\n$n / $total',
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                    style: const TextStyle(fontSize: 20, height: 1.8)),
              ),
            ),
          );
        },
      ),
    );
  }
}
