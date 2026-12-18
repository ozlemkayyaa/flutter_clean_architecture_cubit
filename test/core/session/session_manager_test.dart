import 'package:app_architecture/core/session/session_manager.dart';
import 'package:flutter_test/flutter_test.dart';

final class _Participant implements Resettable {
  _Participant({this.fails = false});

  final bool fails;
  int resets = 0;

  @override
  void resetSession() {
    resets++;
    if (fails) throw StateError('reset failed');
  }
}

void main() {
  test('one failing participant does not stop the others', () async {
    final first = _Participant();
    final failing = _Participant(fails: true);
    final last = _Participant();
    final manager = SessionManager(() => [first, failing, last]);

    await manager.resetAll();

    expect([first.resets, failing.resets, last.resets], [1, 1, 1]);
  });

  test('participants are resolved at reset time', () async {
    final participants = <Resettable>[];
    final manager = SessionManager(() => participants);
    final late = _Participant();
    participants.add(late);

    await manager.resetAll();

    expect(late.resets, 1);
  });
}
