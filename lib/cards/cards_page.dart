import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../app_settings.dart';
import '../l10n.dart';

const _texts = [
  'صباح الخير، جعل الله يومكم مباركاً',
  'سبحان الله وبحمده',
  'سبحان الله\nالحمد لله\nالله أكبر\nأستغفر الله\nلا إله إلا الله\nلا حول ولا قوة إلا بالله',
  'اللهم اغفر للمؤمنين والمؤمنات\nوالمسلمين والمسلمات\nالأحياء منهم والأموات',
  'مساء الخير، أسعد الله مساءكم',
  'رمضان مبارك',
  'اللهم إنك عفو تحب العفو فاعفُ عني',
  'اللهم إني فوضت أمري إليك',
  'اللهم إني أسألك فواتح الخير، وخواتمه،\nوجوامعه، وأوله، وظاهره، وباطنه',
  'لا إله إلا الله محمد رسول الله\nاللهم صلِّ على محمد وآل محمد',
  'وَلَذِكْرُ اللَّهِ أَكْبَرُ',
  'الحمد لله',
  'الحمد لله',
  'الله\nالرحمن الرحيم',
  'اللهم استجب لنا ما نعجز عن قوله\nما يصعب علينا صياغته وأنت تعلمه\nاللهم وتقبل كل دعوة ساكنة في صدورنا',
];

String _asset(int i) => 'assets/cards/${'${i + 1}'.padLeft(2, '0')}.jpg';

class CardsPage extends StatelessWidget {
  const CardsPage({super.key});

  void _edit(BuildContext context, ImageProvider image, double ratio,
          String text, bool dark) =>
      Navigator.of(context).push(MaterialPageRoute<void>(
          builder: (_) => _Editor(image, ratio, text, dark)));

  Future<void> _pick(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final bytes =
          await nativeChannel.invokeMethod<Uint8List>('pickImage');
      if (bytes == null) return;
      final codec = await ui.instantiateImageCodec(bytes);
      final frame = await codec.getNextFrame();
      final ratio = frame.image.width / frame.image.height;
      frame.image.dispose();
      codec.dispose();
      if (!context.mounted) return;
      _edit(context, ResizeImage(MemoryImage(bytes), width: 1080), ratio, '',
          false);
    } catch (_) {
      messenger.showSnackBar(
          SnackBar(content: Text(tr('تعذّر تنفيذ العملية'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(tr('بطاقات الأدعية'))),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _pick(context),
        icon: const Icon(Icons.add_photo_alternate),
        label: Text(tr('صورة من الهاتف')),
      ),
      body: GridView.builder(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 96),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            childAspectRatio: .5,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8),
        itemCount: _texts.length,
        itemBuilder: (context, i) => InkWell(
          onTap: () => _edit(context, AssetImage(_asset(i)), 1080 / 2340,
              _texts[i], i == 10 || i == 11),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.asset(_asset(i), fit: BoxFit.cover, cacheWidth: 360),
          ),
        ),
      ),
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor(this.image, this.ratio, this.text, this.dark);
  final ImageProvider image;
  final double ratio;
  final String text;
  final bool dark;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  static const _colors = [
    Colors.white,
    Color(0xff1d1d1d),
    Color(0xffe8c15a),
    Color(0xff8fe0c0),
  ];
  final _card = GlobalKey();
  late final _input = TextEditingController(text: widget.text);
  late Color _color = _colors[widget.dark ? 1 : 0];
  Alignment _place = Alignment.center;
  double _size = .065;
  bool _frame = false, _divider = true, _sharing = false;

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _share() async {
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _sharing = true);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image =
          await boundary.toImage(pixelRatio: 1080 / boundary.size.width);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await nativeChannel.invokeMethod<void>(
          'shareImage', {'png': data!.buffer.asUint8List()});
    } catch (_) {
      messenger.showSnackBar(
          SnackBar(content: Text(tr('تعذّر تنفيذ العملية'))));
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Widget _preview(double width) => GestureDetector(
        onPanUpdate: (d) => setState(() {
          final height = width / widget.ratio;
          _place = Alignment(
            (_place.x + d.delta.dx * 2 / width).clamp(-1.0, 1.0),
            (_place.y + d.delta.dy * 2 / height).clamp(-1.0, 1.0),
          );
        }),
        child: RepaintBoundary(
          key: _card,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image(image: widget.image, fit: BoxFit.cover),
              if (_frame) CustomPaint(painter: _FramePainter(_color)),
              Align(
                alignment: _place,
                child: Padding(
                  padding: EdgeInsets.all(width * .07),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        _input.text,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                        textScaler: TextScaler.noScaling,
                        style: TextStyle(
                          color: _color,
                          fontSize: width * _size,
                          height: 1.8,
                          fontWeight: FontWeight.bold,
                          shadows: [
                            Shadow(
                                color: _color.computeLuminance() > .3
                                    ? Colors.black87
                                    : Colors.white70,
                                blurRadius: 8),
                          ],
                        ),
                      ),
                      if (_divider && _input.text.isNotEmpty)
                        Text('۞ ━━━ ۞ ━━━ ۞',
                            textScaler: TextScaler.noScaling,
                            style: TextStyle(
                                color: _color, fontSize: width * .04)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('بطاقات الأدعية')),
        actions: [
          IconButton(
            tooltip: tr('مشاركة'),
            onPressed: _sharing ? null : _share,
            icon: const Icon(Icons.share),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: Center(
              child: AspectRatio(
                aspectRatio: widget.ratio,
                child: LayoutBuilder(
                    builder: (_, box) => _preview(box.maxWidth)),
              ),
            ),
          ),
          Flexible(
            flex: 2,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  TextField(
                    controller: _input,
                    maxLines: 3,
                    minLines: 1,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(labelText: tr('نص البطاقة')),
                  ),
                  Slider(
                    value: _size,
                    min: .035,
                    max: .14,
                    onChanged: (v) => setState(() => _size = v),
                  ),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      for (final c in _colors)
                        InkWell(
                          onTap: () => setState(() => _color = c),
                          child: CircleAvatar(
                            backgroundColor: c,
                            radius: 16,
                            child: c == _color
                                ? const Icon(Icons.check,
                                    size: 18, color: Colors.grey)
                                : null,
                          ),
                        ),
                      FilterChip(
                        label: Text(tr('إطار')),
                        selected: _frame,
                        onSelected: (v) => setState(() => _frame = v),
                      ),
                      FilterChip(
                        label: Text(tr('فاصل')),
                        selected: _divider,
                        onSelected: (v) => setState(() => _divider = v),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// إطار مزدوج بنجوم ثمانية في الزوايا.
class _FramePainter extends CustomPainter {
  const _FramePainter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width * .04;
    final line = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = unit * .12;
    final outer = (Offset.zero & size).deflate(unit);
    canvas.drawRect(outer, line);
    canvas.drawRect(outer.deflate(unit * .4), line);
    for (final corner in [
      outer.topLeft,
      outer.topRight,
      outer.bottomLeft,
      outer.bottomRight,
    ]) {
      final star = Path();
      for (var i = 0; i < 16; i++) {
        final r = unit * (i.isEven ? .9 : .65);
        final p = corner + Offset.fromDirection(i * math.pi / 8, r);
        i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(star..close(), Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(_FramePainter old) => old.color != color;
}
