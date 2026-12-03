typedef RoomMap = Map<Object?, Object?>;

abstract class RoomBackend {
  Stream<RoomMap?> watch(String code);

  Future<RoomMap?> get(String code);

  Future<void> set(String path, Object? value);

  Future<bool> transact(
    String path,
    Object? Function(Object? current) update, {
    bool Function(Object? current)? abortIf,
  });

  Future<void> onDisconnectSet(String path, Object? value);

  Future<void> cancelOnDisconnect(String path);

  Stream<bool> connected();

  Future<int> serverNow();
}
