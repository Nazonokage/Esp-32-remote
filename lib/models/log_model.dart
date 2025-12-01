class LogEntry {
  final int? id;
  final String action;
  final int? duration;
  final int timestamp;
  final String status;

  LogEntry({
    this.id,
    required this.action,
    this.duration,
    required this.timestamp,
    required this.status,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'action': action,
      'duration': duration,
      'timestamp': timestamp,
      'status': status,
    };
  }

  factory LogEntry.fromMap(Map<String, dynamic> map) {
    return LogEntry(
      id: map['id'],
      action: map['action'],
      duration: map['duration'],
      timestamp: map['timestamp'],
      status: map['status'],
    );
  }
}
