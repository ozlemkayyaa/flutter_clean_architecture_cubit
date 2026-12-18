abstract interface class ICacheStrategy {
  Future<void> init();

  Future<void> writeString(String key, String value);

  Future<void> writeInt(String key, int value);

  Future<void> writeBool(String key, {required bool value});

  Future<void> writeObject(String key, Object value);

  String? readString(String key);

  int? readInt(String key);

  bool? readBool(String key);

  T? readObject<T>(String key);

  Future<void> remove(String key);
}
