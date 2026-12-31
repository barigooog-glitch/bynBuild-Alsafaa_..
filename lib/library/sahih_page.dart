import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../quran/data.dart' show normalize;
import 'content.dart';
import 'library_page.dart';

const sahihBooks = {'bukhari': 'صحيح البخاري', 'muslim': 'صحيح مسلم'};

(List<Entry>, List<String>) _parse((String, String) a) {
  final entries = parseHadiths(a.$1, a.$2);
  return (entries, [for (final e in entries) normalize(e.body)]);
}

/// يُحمَّل الكتاب عند فتحه فقط لكبر حجمه، ويُقرأ خارج خيط الواجهة.
class SahihPage extends StatefulWidget {
  const SahihPage(this.id, {super.key});
  final String id;
  @override
  State<SahihPage> createState() => _SahihState();
}

class _SahihState extends State<SahihPage> {
  late final Future<(List<Entry>, List<String>)> book = rootBundle
      .loadString('assets/library/${widget.id}.json', cache: false)
      .then((s) => compute(_parse, (s, sahihBooks[widget.id]!)));
  String query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(sahihBooks[widget.id]!)),
        body: FutureBuilder(
          future: book,
          builder: (context, snap) {
            if (snap.hasError) {
              return const Center(child: Text('المحتوى غير متوفر في هذه النسخة'));
            }
            if (!snap.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final (entries, index) = snap.data!;
            final q = normalize(query.trim());
            // البحث في نص الحديث أو برقمه.
            final found = q.isEmpty
                ? entries
                : [
                    for (var i = 0; i < entries.length; i++)
                      if (index[i].contains(q) || entries[i].title.endsWith(' $q'))
                        entries[i],
                  ];
            return Column(children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: TextField(
                  textDirection: TextDirection.rtl,
                  decoration: const InputDecoration(
                    labelText: 'ابحث بالنص أو برقم الحديث',
                    prefixIcon: Icon(Icons.search),
                  ),
                  onChanged: (v) => setState(() => query = v),
                ),
              ),
              Expanded(child: EntryList(found)),
            ]);
          },
        ),
      );
}
