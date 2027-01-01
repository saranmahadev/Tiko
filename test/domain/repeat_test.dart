import 'package:flutter_test/flutter_test.dart';
import 'package:tiko/domain/repeat.dart';

void main() {
  test('TSK-4 repeats land on the right days', () {
    final d = DateTime(2026, 12, 25);
    Repeat every(RepeatUnit unit, [int n = 1]) => Repeat(unit: unit, every: n);
    expect(every(RepeatUnit.day, 3).next(d), DateTime(2026, 12, 28));
    expect(every(RepeatUnit.week).next(d), DateTime(2027, 1, 1));
    expect(every(RepeatUnit.month).next(d), DateTime(2027, 1, 25));
    expect(every(RepeatUnit.year).next(d), DateTime(2027, 12, 25));
    // The 31st survives February, and a leap day comes back.
    const end = Repeat(unit: RepeatUnit.month, anchorDay: 31);
    expect(end.next(DateTime(2027, 1, 31)), DateTime(2027, 2, 28));
    expect(end.next(DateTime(2027, 2, 28)), DateTime(2027, 3, 31));
    const leap = Repeat(unit: RepeatUnit.year, anchorDay: 29);
    expect(leap.next(DateTime(2028, 2, 29)), DateTime(2029, 2, 28));
    expect(leap.next(DateTime(2031, 2, 28)), DateTime(2032, 2, 29));
  });

  test('TSK-4 a repeat reads back as it was saved, and names itself', () {
    const r = Repeat(unit: RepeatUnit.week, every: 2, anchorDay: 4);
    final again = Repeat.fromDoc(r.toDoc());
    expect((again.unit, again.every, again.anchorDay), (r.unit, 2, 4));
    expect(r.label, 'Every 2 weeks');
    expect(const Repeat(unit: RepeatUnit.day).label, 'Every day');
  });
}
