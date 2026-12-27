final _values = <String, String>{};

String? readSetting(String name) => _values[name];
void writeSetting(String name, String value) => _values[name] = value;
