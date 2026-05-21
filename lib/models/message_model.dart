enum MessageRole { user, agent, system }

enum MessageStatus { sending, thinking, done, error }

class AgentStep {
  final String title;
  final String detail;
  final bool isDone;

  const AgentStep({
    required this.title,
    required this.detail,
    this.isDone = false,
  });

  AgentStep copyWith({bool? isDone}) {
    return AgentStep(
      title: title,
      detail: detail,
      isDone: isDone ?? this.isDone,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'detail': detail,
        'isDone': isDone,
      };

  factory AgentStep.fromJson(Map<String, dynamic> json) {
    return AgentStep(
      title: json['title'] as String? ?? '',
      detail: json['detail'] as String? ?? '',
      isDone: json['isDone'] as bool? ?? false,
    );
  }
}

class ChatMessage {
  final String id;
  final String content;
  final MessageRole role;
  final MessageStatus status;
  final DateTime createdAt;
  final List<AgentStep> agentSteps;
  final List<String> documentsUsed;
  final int confidence;
  final String? languageDetected;
  final Map<String, dynamic>? dataPoints;

  const ChatMessage({
    required this.id,
    required this.content,
    required this.role,
    this.status = MessageStatus.done,
    required this.createdAt,
    this.agentSteps = const [],
    this.documentsUsed = const [],
    this.confidence = 0,
    this.languageDetected,
    this.dataPoints,
  });

  ChatMessage copyWith({
    String? content,
    MessageStatus? status,
    List<AgentStep>? agentSteps,
    List<String>? documentsUsed,
    int? confidence,
    String? languageDetected,
    Map<String, dynamic>? dataPoints,
  }) {
    return ChatMessage(
      id: id,
      content: content ?? this.content,
      role: role,
      status: status ?? this.status,
      createdAt: createdAt,
      agentSteps: agentSteps ?? this.agentSteps,
      documentsUsed: documentsUsed ?? this.documentsUsed,
      confidence: confidence ?? this.confidence,
      languageDetected: languageDetected ?? this.languageDetected,
      dataPoints: dataPoints ?? this.dataPoints,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'content': content,
        'role': role.name,
        'status': status.name,
        'createdAt': createdAt.toIso8601String(),
        'agentSteps': agentSteps.map((s) => s.toJson()).toList(),
        'documentsUsed': documentsUsed,
        'confidence': confidence,
        'languageDetected': languageDetected,
        'dataPoints': dataPoints,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    final roleRaw = json['role'] as String? ?? MessageRole.user.name;
    final statusRaw = json['status'] as String? ?? MessageStatus.done.name;
    return ChatMessage(
      id: json['id'] as String? ?? '',
      content: json['content'] as String? ?? '',
      role: MessageRole.values.firstWhere(
        (e) => e.name == roleRaw,
        orElse: () => MessageRole.user,
      ),
      status: MessageStatus.values.firstWhere(
        (e) => e.name == statusRaw,
        orElse: () => MessageStatus.done,
      ),
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      agentSteps: (json['agentSteps'] as List<dynamic>? ?? [])
          .whereType<Map>()
          .map((e) => AgentStep.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
      documentsUsed: (json['documentsUsed'] as List<dynamic>? ?? [])
          .whereType<String>()
          .toList(),
      confidence: (json['confidence'] as num?)?.toInt() ?? 0,
      languageDetected: json['languageDetected'] as String?,
      dataPoints: (json['dataPoints'] as Map?)
          ?.map((k, v) => MapEntry(k.toString(), v)),
    );
  }

  bool get isUser => role == MessageRole.user;
  bool get isAgent => role == MessageRole.agent;
  bool get isThinking => status == MessageStatus.thinking;
}
