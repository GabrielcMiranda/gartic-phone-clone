import 'package:casseb_phone/data/presence.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_room_backend.dart';

void main() {
  const online = 'rooms/ABCDE/players/me/online';

  late FakeRoomBackend backend;
  late Presence presence;

  setUp(() {
    backend = FakeRoomBackend();
    backend.write('rooms/ABCDE/players/me', {
      'name': 'Eu',
      'joinedAt': 1,
      'online': true,
    });
    presence = Presence(backend);
  });

  test('registra onDisconnect antes de gravar online', () async {
    presence.start('ABCDE', 'me');
    backend.setConnected(true);
    await pumpEventQueue();

    expect(backend.calls, [
      'onDisconnectSet $online false',
      'set $online true',
    ]);
  });

  test('após queda e volta o mesmo uid fica online', () async {
    presence.start('ABCDE', 'me');
    backend.setConnected(true);
    await pumpEventQueue();

    backend.setConnected(false);
    await pumpEventQueue();
    expect(backend.read(online), isFalse);

    backend.setConnected(true);
    await pumpEventQueue();
    expect(backend.read(online), isTrue);
    expect(
      backend.calls.where((c) => c.startsWith('onDisconnectSet')),
      hasLength(2),
    );
  });

  test('stop cancela o onDisconnect e para de reagir', () async {
    presence.start('ABCDE', 'me');
    backend.setConnected(true);
    await pumpEventQueue();

    await presence.stop();
    backend.calls.clear();
    backend.setConnected(true);
    await pumpEventQueue();

    expect(backend.pendingOnDisconnect, isEmpty);
    expect(backend.calls, isEmpty);
  });
}
