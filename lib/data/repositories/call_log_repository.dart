import 'package:flutter/services.dart';
import '../../domain/entities/call_log_entity.dart';
import '../models/call_log_model.dart';

abstract class CallLogRepository {
  Future<List<CallLogEntity>> getCallLogs();
}

class CallLogRepositoryImpl implements CallLogRepository {
  static const platform = MethodChannel('com.yourcompany.contactapp/call_logs');

  @override
  Future<List<CallLogEntity>> getCallLogs() async {
    try {
      final List<dynamic>? result = await platform.invokeMethod('getCallLogs');
      if (result == null) return [];
      return result.map((e) => CallLogModel.fromMap(e as Map<dynamic, dynamic>)).toList();
    } on PlatformException catch (e) {
      // ignore: avoid_print
      print("Failed to get call logs: '${e.message}'.");
      return [];
    }
  }
}
