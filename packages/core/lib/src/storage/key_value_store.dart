/// A minimal key–value persistence port. Features depend on this interface,
/// not on any concrete storage plugin, so persistence can be swapped (e.g. for
/// secure storage or a backend) and faked in tests without platform channels.
abstract interface class KeyValueStore {
  /// Reads the string stored at [key], or null when nothing is stored.
  Future<String?> read(String key);

  /// Writes [value] at [key], replacing any previous value.
  Future<void> write(String key, String value);

  /// Removes any value stored at [key].
  Future<void> remove(String key);
}

/// An in-memory [KeyValueStore] for tests and as a safe no-persistence
/// fallback. Values live only for the lifetime of the instance.
class InMemoryKeyValueStore implements KeyValueStore {
  InMemoryKeyValueStore([Map<String, String>? initial])
    : _values = {...?initial};

  final Map<String, String> _values;

  @override
  Future<String?> read(String key) async => _values[key];

  @override
  Future<void> write(String key, String value) async => _values[key] = value;

  @override
  Future<void> remove(String key) async => _values.remove(key);
}
