class CommandLogEntry {
  final String command;
  final String response;
  final DateTime timestamp;
  final bool success;
  final bool simulated;

  CommandLogEntry({
    required this.command,
    required this.response,
    required this.success,
    this.simulated = false,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();
}
