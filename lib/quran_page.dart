import 'l10n.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class QuranPage extends StatelessWidget {
  const QuranPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('القرآن الكريم - 60 حزباً'))),
        body: FutureBuilder(
          future: rootBundle.loadString('assets/data/quran.json'),
          builder: (context, snap) {
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = jsonDecode(snap.data!) as Map<String, dynamic>;
            final starts = List<int>.from(data['starts'] as List);
            final verses = data['v'] as List;
            return ListView.builder(
              itemCount: 60,
              itemBuilder: (context, i) {
                final first = verses[starts[i]] as List;
                final end = i == 59 ? verses.length : starts[i + 1];
                return ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(tr('الحزب {}', i + 1)),
                  subtitle: Text('${first[0]} - ${tr('الآية {}', first[1])}'),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => HizbPage(
                          i + 1, verses.sublist(starts[i], end)),
                    ),
                  ),
                );
              },
            );
          },
        ),
      );
}

class HizbPage extends StatelessWidget {
  const HizbPage(this.number, this.verses, {super.key});
  final int number;
  final List<dynamic> verses;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(tr('الحزب {}', number))),
        body: ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: verses.length,
          itemBuilder: (context, i) {
            final v = verses[i] as List;
            return Column(children: [
              if (v[1] == 1 || i == 0)
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('سورة ${v[0]}',
                      textDirection: TextDirection.rtl,
                      style: const TextStyle(fontWeight: FontWeight.bold)),
                ),
              Text('${v[2]} ﴿${v[1]}﴾',
                  textAlign: TextAlign.center,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(fontSize: 24, height: 2)),
            ]);
          },
        ),
      );
}
