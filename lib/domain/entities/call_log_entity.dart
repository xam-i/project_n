class CallLogEntity {
  final String number;
  final String name;
  final int type;
  final int duration;
  final DateTime timestamp;

  CallLogEntity({
    required this.number,
    required this.name,
    required this.type,
    required this.duration,
    required this.timestamp,
  });

  String get callTypeString {
    switch (type) {
      case 1: return "Incoming";
      case 2: return "Outgoing";
      case 3: return "Missed";
      default: return "Unknown";
    }
  }
}
