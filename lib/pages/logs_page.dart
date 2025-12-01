import 'package:flutter/material.dart';
import 'package:power_remote/services/database_service.dart';
import 'package:power_remote/models/log_model.dart';
import 'package:power_remote/widgets/neumorphic_container.dart';

class LogsPage extends StatefulWidget {
  const LogsPage({super.key});

  @override
  State<LogsPage> createState() => _LogsPageState();
}

class _LogsPageState extends State<LogsPage> {
  List<LogEntry> _logs = [];

  @override
  void initState() {
    super.initState();
    _loadLogs();
  }

  Future<void> _loadLogs() async {
    final logs = await DatabaseService().getLogs();
    setState(() {
      _logs = logs;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF5F7FA),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF333333)),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Activity Logs',
          style: TextStyle(
            color: Color(0xFF212121),
            fontSize: 20,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: _logs.isEmpty
              ? const Center(
                  child: Text(
                    'No logs available',
                    style: TextStyle(color: Color(0xFF666666), fontSize: 16),
                  ),
                )
              : ListView.builder(
                  itemCount: _logs.length,
                  itemBuilder: (context, index) {
                    final log = _logs[index];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: NeumorphicContainer(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            Icon(
                              log.status == 'success'
                                  ? Icons.check_circle
                                  : Icons.error,
                              color: log.status == 'success'
                                  ? Colors.green
                                  : Colors.red,
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    log.action,
                                    style: const TextStyle(
                                      color: Color(0xFF212121),
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  if (log.duration != null) ...[
                                    Text(
                                      'Duration: ${log.duration}s',
                                      style: const TextStyle(
                                        color: Color(0xFF666666),
                                        fontSize: 14,
                                      ),
                                    ),
                                  ],
                                  Text(
                                    DateTime.fromMillisecondsSinceEpoch(
                                      log.timestamp,
                                    ).toString(),
                                    style: const TextStyle(
                                      color: Color(0xFF999999),
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ),
    );
  }
}
