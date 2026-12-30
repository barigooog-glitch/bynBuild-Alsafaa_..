import 'package:al_safa/tasbih/tasbih_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = DateTime(2026, 12, 30);

  test('counts rounds and keeps the ring full on completion', () {
    final s = TasbihState();
    for (var i = 0; i < 32; i++) {
      expect(s.tap(day), Tap.count);
    }
    expect(s.tap(day), Tap.complete);
    expect(s.rounds, 1);
    expect(s.progress, 33);
    s.tap(day);
    expect(s.progress, 1);
  });

  test('after-prayer sequence advances 33, 33, 34 then restarts', () {
    final s = TasbihState()..startSequence();
    final results = [for (var i = 0; i < 100; i++) s.tap(day)];
    expect(results.where((r) => r == Tap.step).length, 2);
    expect(results.last, Tap.complete);
    expect(s.sequenceDone, isTrue);
    s.tap(day);
    expect(s.step, 0);
    expect(s.count, 1);
  });

  test('saves and restores, and survives corrupt data', () {
    final s = TasbihState();
    expect(s.add('  يا الله ', 0), isTrue);
    expect(s.add('يا الله', 5), isFalse);
    s.tap(day);
    final r = TasbihState.decode(s.encode());
    expect(r.current.text, 'يا الله');
    expect(r.count, 1);
    expect(r.total, 1);
    expect(TasbihState.decode('{bad').total, 0);
  });

  test('reset and remove keep statistics', () {
    final s = TasbihState()..add('ذكر', 10);
    s.tap(day);
    s.reset();
    expect(s.count, 0);
    s.remove(s.current);
    expect(s.selected, 0);
    expect(s.total, 1);
  });

  test('streak and weekly totals', () {
    final s = TasbihState();
    s.tap(DateTime(2026, 12, 28));
    s.tap(DateTime(2026, 12, 29));
    expect(s.streak(day), 2);
    expect(s.lastDays(day), [0, 0, 0, 0, 1, 1, 0]);
    expect(s.streak(DateTime(2027, 1, 5)), 0);
  });

  test('next wraps around, and the bead colour is saved', () {
    final s = TasbihState()..select(builtInDhikr.length - 1);
    s.next();
    expect(s.selected, 0);
    s
      ..startSequence()
      ..next();
    expect(s.sequence, isFalse);
    expect(s.selected, 1);
    s.bead = 3;
    expect(TasbihState.decode(s.encode()).bead, 3);
  });
}
