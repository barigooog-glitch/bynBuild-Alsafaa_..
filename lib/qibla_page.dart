import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_settings.dart';
import 'extras.dart';
import 'l10n.dart';

const _compass = EventChannel('dz.alsafa.app/compass');

/// المسافة إلى الكعبة بالكيلومتر (هافرساين).
double kaabaDistance(double lat, double lon) {
  const rad = math.pi / 180;
  final dLat = (21.4225 - lat) * rad;
  final dLon = (39.8262 - lon) * rad;
  final h = math.pow(math.sin(dLat / 2), 2) +
      math.cos(lat * rad) *
          math.cos(21.4225 * rad) *
          math.pow(math.sin(dLon / 2), 2);
  return 12742 * math.asin(math.sqrt(h));
}

class QiblaPage extends StatefulWidget {
  const QiblaPage({super.key});

  @override
  State<QiblaPage> createState() => _QiblaPageState();
}

class _QiblaPageState extends State<QiblaPage> {
  final settings = AppSettings.instance;
  StreamSubscription<dynamic>? subscription;
  double? heading;
  double turn = 0; // زاوية تراكمية حتى لا يقفز القرص عند 360°.
  int accuracy = 3;
  bool tilted = false, aligned = false, vibrate = true, noSensor = false;
  bool locating = false;

  double get qibla => qiblaBearing(settings.latitude, settings.longitude);

  @override
  void initState() {
    super.initState();
    _listen();
  }

  void _listen() {
    subscription?.cancel();
    subscription = _compass.receiveBroadcastStream({
      'lat': settings.latitude,
      'lon': settings.longitude,
    }).listen(_update, onError: (_) => setState(() => noSensor = true));
  }

  void _update(dynamic event) {
    final data = event as Map;
    final value = data['heading'] as double;
    final diff = (value - turn + 540) % 360 - 180;
    final next = heading == null ? value : turn + diff * .25;
    final off = ((qibla - next + 540) % 360 - 180).abs();
    final flat = !(data['tilted'] as bool);
    final now = flat && off < (aligned ? 6 : 3);
    if (now && !aligned && vibrate) HapticFeedback.heavyImpact();
    setState(() {
      turn = next;
      heading = next % 360;
      accuracy = data['accuracy'] as int;
      tilted = !flat;
      aligned = now;
    });
  }

  Future<void> _locate() async {
    setState(() => locating = true);
    try {
      await settings.locate();
      _listen();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(tr('حدث خطأ: {}', e))));
      }
    }
    if (mounted) setState(() => locating = false);
  }

  @override
  void dispose() {
    subscription?.cancel();
    super.dispose();
  }

  String get _hint {
    if (noSensor) return tr('لا توجد بوصلة في هذا الهاتف');
    if (heading == null) return tr('جارٍ قراءة البوصلة…');
    if (tilted) return tr('ضع الهاتف بشكل أفقي');
    if (aligned) return tr('أنت باتجاه القبلة');
    final off = (qibla - heading! + 540) % 360 - 180;
    return tr(off > 0 ? 'استدر يميناً {}°' : 'استدر يساراً {}°',
        off.abs().round());
  }

  Widget _info(IconData icon, String label, String value) => Card(
        child: ListTile(
          leading: Icon(icon, color: Look.brown),
          title: Text(tr(label)),
          trailing: Text(value,
              style: const TextStyle(fontWeight: FontWeight.bold)),
        ),
      );

  Widget _dial(Look look) {
    const green = Color(0xff2e7d32);
    return Center(
      child: SizedBox.square(
        dimension: 280,
        // الاتجاهات الفعلية لا تنعكس مع اللغة العربية.
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Stack(alignment: Alignment.center, children: [
            Transform.rotate(
              angle: -turn * math.pi / 180,
              child: Container(
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: look.card,
                  border: Border.all(
                      color: aligned ? green : Look.brown, width: 6),
                ),
                child: Stack(children: [
                  for (final (i, name)
                      in ['شمال', 'شرق', 'جنوب', 'غرب'].indexed)
                    Transform.rotate(
                      angle: i * math.pi / 2,
                      child: Align(
                        alignment: const Alignment(0, -.92),
                        child: Text(tr(name),
                            style: TextStyle(
                                fontWeight: FontWeight.bold, color: look.ink)),
                      ),
                    ),
                  Transform.rotate(
                    angle: qibla * math.pi / 180,
                    child: const Align(
                      alignment: Alignment(0, -.62),
                      child: Text('🕋', style: TextStyle(fontSize: 34)),
                    ),
                  ),
                ]),
              ),
            ),
            Transform.rotate(
              angle: (qibla - turn) * math.pi / 180,
              child: Icon(Icons.navigation,
                  size: 90, color: aligned ? green : Look.brown),
            ),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final look = Look.of(context);
    return Scaffold(
      backgroundColor: look.background,
      appBar: AppBar(title: Text(tr('اتجاه القبلة')), actions: [
        IconButton(
          tooltip: tr('الاهتزاز عند الاتجاه الصحيح'),
          icon: Icon(vibrate ? Icons.vibration : Icons.mobile_off),
          onPressed: () => setState(() => vibrate = !vibrate),
        ),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Text(_hint,
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 22, fontWeight: FontWeight.bold, color: look.ink)),
        const SizedBox(height: 16),
        _dial(look),
        const SizedBox(height: 12),
        if (noSensor)
          Text(tr('الاتجاه محسوب من الشمال؛ استعن ببوصلة خارجية.'),
              textAlign: TextAlign.center)
        else if (accuracy < 2)
          Text(tr('دقة ضعيفة: حرّك الهاتف على شكل 8 للمعايرة وأبعده عن المعادن.'),
              textAlign: TextAlign.center,
              style: TextStyle(color: Theme.of(context).colorScheme.error)),
        _info(Icons.explore, 'زاوية القبلة', '${qibla.round()}°'),
        _info(
            Icons.straighten,
            'المسافة إلى الكعبة',
            tr('{} كم',
                kaabaDistance(settings.latitude, settings.longitude).round())),
        _info(Icons.location_on, 'المدينة', tr(settings.city)),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: locating ? null : _locate,
          icon: const Icon(Icons.my_location),
          label: Text(tr('تحديث موقعي')),
        ),
      ]),
    );
  }
}
