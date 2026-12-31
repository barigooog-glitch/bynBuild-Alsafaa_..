import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;

import '../app_settings.dart' show nativeChannel;
import '../l10n.dart';
import 'world_model.dart';

const _gold = Color(0xffd4a62a);

class WorldPage extends StatefulWidget {
  const WorldPage({super.key});

  @override
  State<WorldPage> createState() => _WorldPageState();
}

class _WorldPageState extends State<WorldPage> {
  List<City> cities = [];
  bool loading = true;
  late final Timer timer;

  @override
  void initState() {
    super.initState();
    timer = Timer.periodic(const Duration(seconds: 1), (_) => setState(() {}));
    loadCities().then((list) {
      if (mounted) {
        setState(() {
          cities = list;
          loading = false;
        });
      }
    });
  }

  @override
  void dispose() {
    timer.cancel();
    super.dispose();
  }

  Future<void> _change(VoidCallback change) async {
    setState(change);
    await saveCities(cities);
  }

  Future<void> _add() async {
    final city = await showModalBottomSheet<City>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => const _Search(),
    );
    if (city != null && !cities.any((c) => c.id == city.id)) {
      await _change(() => cities.add(city));
    }
  }

  void _move(int from, int to) =>
      _change(() => cities.insert(to, cities.removeAt(from)));

  String _span(Duration d) => [d.inHours, d.inMinutes % 60, d.inSeconds % 60]
      .map((n) => '$n'.padLeft(2, '0'))
      .join(':');

  Widget _card(int i) {
    final city = cities[i];
    final now = DateTime.now();
    final times = city.around(now);
    final next = times.indexWhere((e) => e.value.isAfter(now));
    final previous = times[next - 1], coming = times[next];
    final local = city.local(now);
    final text = Theme.of(context).textTheme;
    final hm = DateFormat('HH:mm', 'en');

    Widget line(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Row(children: [
            Icon(icon, color: _gold, size: 20),
            const SizedBox(width: 8),
            Expanded(child: Text(label)),
            Text(value,
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontFeatures: [FontFeature.tabularFigures()])),
          ]),
        );

    return Card(
      key: ValueKey(city.id),
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(children: [
          Row(children: [
            Expanded(
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(city.name, style: text.titleLarge),
                    Text(city.country, style: text.bodySmall),
                  ]),
            ),
            Text(hm.format(local),
                textDirection: TextDirection.ltr, style: text.headlineSmall),
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'delete') _change(() => cities.removeAt(i));
                if (v == 'up') _move(i, i - 1);
                if (v == 'down') _move(i, i + 1);
              },
              itemBuilder: (_) => [
                if (i > 0)
                  PopupMenuItem(
                      value: 'up', child: Text(w('نقل للأعلى', 'Move up', 'Monter'))),
                if (i < cities.length - 1)
                  PopupMenuItem(
                      value: 'down',
                      child: Text(w('نقل للأسفل', 'Move down', 'Descendre'))),
                PopupMenuItem(
                    value: 'delete',
                    child: Text(w('حذف', 'Delete', 'Supprimer'))),
              ],
            ),
          ]),
          line(
              Icons.history,
              '${w('السابقة', 'Previous', 'Précédente')}: ${tr(previous.key)} (${hm.format(city.local(previous.value))})',
              '+${_span(now.difference(previous.value))}'),
          line(
              Icons.access_time_filled,
              '${w('القادمة', 'Next', 'Prochaine')}: ${tr(coming.key)} (${hm.format(city.local(coming.value))})',
              '-${_span(coming.value.difference(now))}'),
          if (city.lat.abs() > 48)
            Text(
                w('خط عرض مرتفع: قد لا تكون المواقيت دقيقة',
                    'High latitude: times may be inaccurate',
                    'Haute latitude : horaires peu fiables'),
                style: text.bodySmall),
          DropdownButton<String>(
            isExpanded: true,
            value: city.method,
            items: [
              for (final m in methods.entries)
                DropdownMenuItem(value: m.key, child: Text(m.value)),
            ],
            onChanged: (v) => _change(() => city.method = v!),
          ),
          Wrap(spacing: 8, children: [
            FilterChip(
              label: Text(w('إشعار', 'Notification', 'Notification')),
              selected: city.notify,
              onSelected: (v) async {
                if (v) {
                  await nativeChannel.invokeMethod('requestNotifications');
                }
                await _change(() => city.notify = v);
              },
            ),
            FilterChip(
              label: Text(w('الأذان', 'Adhan', 'Adhan')),
              selected: city.notify && city.adhan,
              onSelected: city.notify
                  ? (v) => _change(() => city.adhan = v)
                  : null,
            ),
          ]),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(w('مواقيت الصلاة حول العالم', 'World prayer times',
                'Prières dans le monde'))),
        floatingActionButton: loading
            ? null
            : FloatingActionButton(
                onPressed: _add,
                backgroundColor: _gold,
                child: const Icon(Icons.add)),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: loading
              ? const Center(child: CircularProgressIndicator())
              : cities.isEmpty
                  ? Center(
                      child: Text(w('أضف مدينة بالضغط على +',
                          'Tap + to add a city', 'Touchez + pour ajouter')))
                  : ReorderableListView.builder(
                      padding: const EdgeInsets.only(bottom: 88),
                      itemCount: cities.length,
                      onReorder: (a, b) => _move(a, b > a ? b - 1 : b),
                      itemBuilder: (_, i) => _card(i),
                    ),
        ),
      );
}

class _Search extends StatefulWidget {
  const _Search();

  @override
  State<_Search> createState() => _SearchState();
}

class _SearchState extends State<_Search> {
  Future<List<City>>? results;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.fromLTRB(
            16, 16, 16, MediaQuery.viewInsetsOf(context).bottom),
        child: Column(children: [
          TextField(
            autofocus: true,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, color: _gold),
                hintText: w('اسم المدينة ثم زر البحث', 'City name, then search',
                    'Ville, puis rechercher')),
            onSubmitted: (q) {
              if (q.trim().length > 1) {
                setState(() {
                  results = searchCities(q.trim());
                });
              }
            },
          ),
          Expanded(
            child: FutureBuilder<List<City>>(
              future: results,
              builder: (context, s) {
                if (s.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (s.hasError) {
                  return Center(
                      child: Text(w('تعذّر البحث، تحقق من الإنترنت',
                          'Search failed, check your connection',
                          'Échec, vérifiez la connexion')));
                }
                if (s.data?.isEmpty ?? false) {
                  return Center(
                      child: Text(w('لا نتائج', 'No results', 'Aucun résultat')));
                }
                return ListView(children: [
                  for (final city in s.data ?? const <City>[])
                    ListTile(
                      title: Text(city.name),
                      subtitle: Text('${city.country} • ${city.zoneName}'),
                      onTap: () => Navigator.pop(context, city),
                    ),
                ]);
              },
            ),
          ),
        ]),
      );
}
