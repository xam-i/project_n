import '../../domain/entities/call_log_entity.dart';

class CallLogModel extends CallLogEntity {
  CallLogModel({
    required super.number,
    required super.name,
    required super.type,
    required super.duration,
    required super.timestamp,
  });

  factory CallLogModel.fromMap(Map<dynamic, dynamic> map) {
    return CallLogModel(
      number: map['number'] ?? '',
      name: map['name'] ?? '',
      type: map['type'] ?? 0,
      duration: int.tryParse(map['duration'].toString()) ?? 0,
      timestamp: DateTime.fromMillisecondsSinceEpoch(map['timestamp'] ?? 0),
    );
  }
}
