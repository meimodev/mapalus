class Version {
  final int major;
  final int minor;
  final int patch;

  const Version({
    required this.major,
    required this.minor,
    required this.patch,
  });

  Version.fromMap(Map<String, dynamic> data)
    : major = data['major'],
      minor = data['minor'],
      patch = data['patch'];

  Version.fromList(List<String> data)
    : major = int.parse(data[0]),
      minor = int.parse(data[1]),
      patch = int.parse(data[2]);

  Map<String, dynamic> toMap() {
    return {'major': major, 'minor': minor, 'patch': patch};
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Version &&
          runtimeType == other.runtimeType &&
          major == other.major &&
          minor == other.minor &&
          patch == other.patch;

  /// Compares versions using proper semantic versioning order:
  /// major → minor → patch.
  bool operator >(Version other) {
    if (major != other.major) return major > other.major;
    if (minor != other.minor) return minor > other.minor;
    return patch > other.patch;
  }

  @override
  int get hashCode => major.hashCode ^ minor.hashCode ^ patch.hashCode;

  @override
  String toString() {
    return '$major.$minor.$patch';
  }
}
