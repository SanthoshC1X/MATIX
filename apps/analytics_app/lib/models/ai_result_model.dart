class AiAgentResult {
  final String agentName;
  final bool success;
  final Map<String, dynamic>? data;
  final String? error;

  const AiAgentResult({
    required this.agentName,
    required this.success,
    this.data,
    this.error,
  });

  factory AiAgentResult.fromJson(String name, dynamic json) {
    if (json is Map<String, dynamic>) {
      return AiAgentResult(
        agentName: name,
        success: true,
        data: json,
      );
    }
    return AiAgentResult(
      agentName: name,
      success: false,
      error: json?.toString() ?? 'Unknown error',
    );
  }
}

class AiGenerationResult {
  final AiAgentResult? contentWriter;
  final AiAgentResult? priceAnalytics;
  final AiAgentResult? keyword;
  final AiAgentResult? timing;
  final AiAgentResult? chatbot;

  const AiGenerationResult({
    this.contentWriter,
    this.priceAnalytics,
    this.keyword,
    this.timing,
    this.chatbot,
  });

  factory AiGenerationResult.fromJson(Map<String, dynamic> json) {
    return AiGenerationResult(
      contentWriter: json.containsKey('contentWriter')
          ? AiAgentResult.fromJson('Content Writer', json['contentWriter'])
          : null,
      priceAnalytics: json.containsKey('priceAnalytics')
          ? AiAgentResult.fromJson('Price Analytics', json['priceAnalytics'])
          : null,
      keyword: json.containsKey('keyword')
          ? AiAgentResult.fromJson('Keyword', json['keyword'])
          : null,
      timing: json.containsKey('timing')
          ? AiAgentResult.fromJson('Timing', json['timing'])
          : null,
      chatbot: json.containsKey('chatbot')
          ? AiAgentResult.fromJson('Chatbot', json['chatbot'])
          : null,
    );
  }

  List<AiAgentResult> get allResults => [
        if (contentWriter != null) contentWriter!,
        if (priceAnalytics != null) priceAnalytics!,
        if (keyword != null) keyword!,
        if (timing != null) timing!,
        if (chatbot != null) chatbot!,
      ];
}

class AiGenerationRequest {
  final String productName;
  final String category;
  final String baseDescription;
  final String? imageUrl;

  const AiGenerationRequest({
    required this.productName,
    required this.category,
    required this.baseDescription,
    this.imageUrl,
  });

  Map<String, dynamic> toJson() => {
        'productName': productName,
        'category': category,
        'baseDescription': baseDescription,
        if (imageUrl != null) 'imageUrl': imageUrl,
      };
}
