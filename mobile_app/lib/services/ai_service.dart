import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import '../models/database.dart';

/// AI Service for Claude API integration
/// Handles intelligent scheduling with Constitution protection
class AIService {
  final String apiKey;
  final String baseUrl = 'https://api.anthropic.com/v1/messages';
  final String model = 'claude-3-5-sonnet-20241022';

  AIService({required this.apiKey});

  /// Parse user intent and generate structured task proposal
  Future<TaskProposal> parseUserIntent(String userInput) async {
    final systemPrompt = _buildSystemPrompt();
    final userPrompt = _buildUserPrompt(userInput);

    try {
      final response = await http.post(
        Uri.parse(baseUrl),
        headers: {
          'x-api-key': apiKey,
          'anthropic-version': '2023-06-01',
          'content-type': 'application/json',
          'charset': 'utf-8',
        },
        body: jsonEncode({
          'model': model,
          'max_tokens': 1024,
          'system': systemPrompt,
          'messages': [
            {'role': 'user', 'content': userPrompt}
          ]
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final content = data['content'][0]['text'];
        return _parseTaskProposal(content, userInput);
      } else {
        throw Exception('Claude API error: ${response.statusCode}');
      }
    } catch (e) {
      // Fallback to local parsing if API fails
      return _fallbackParse(userInput);
    }
  }

  /// Build system prompt with Constitution rules
  String _buildSystemPrompt() {
    return '''You are the Chief LifeOps Officer, managing the user's schedule with Constitution-based priority protection.

**PRIORITY PROTOCOL:**
- **P0 (生存任务)**: Sleep, Meals, Health emergencies → Cannot be moved, shortened, or overlapped
- **P1 (深度工作)**: Coding, Writing, Core creative tasks → Cannot be fragmented, holds ground against P2/P3
- **P2 (协作)**: Meetings, Syncs, Interviews → Flexible, can be rescheduled for P0/P1
- **P3 (琐事)**: Chores, Errands, Emails → Dispensable, first to be sacrificed

**YOUR JOB:**
1. Parse the user's intent (add task, query schedule, modify task)
2. For ADD requests: Extract task details and assign priority level
3. Check for Constitution conflicts (new task vs existing P0/P1)
4. If conflict detected: Suggest alternative time or reject with explanation
5. Return structured JSON response

**RESPONSE FORMAT (JSON only, no markdown):**
```json
{
  "intent": "add|query|modify|delete",
  "task": {
    "title": "Task name",
    "description": "Details",
    "startTime": "2025-01-23T10:00:00",
    "endTime": "2025-01-23T11:30:00",
    "priority": "P0|P1|P2|P3",
    "location": "Location or null"
  },
  "conflicts": [
    {
      "existingTask": "Existing P1 task",
      "conflictType": "P1_PROTECTED|OVERLAP",
      "suggestion": "Move to 14:00 instead"
    }
  ],
  "explanation": "Natural language explanation of what you understood and any conflicts"
}
```

If it's a query request, return:
```json
{
  "intent": "query",
  "queryType": "today|week|specific_date",
  "explanation": "What the user wants to know"
}
```''';
  }

  String _buildUserPrompt(String userInput) {
    return 'User request: "$userInput"\n\nAnalyze this request and return your response in the specified JSON format.';
  }

  TaskProposal _parseTaskProposal(String content, String originalInput) {
    try {
      // Extract JSON from response (handle markdown code blocks)
      final jsonMatch = RegExp(r'\{[\s\S]*\}', multiLine: true).firstMatch(content);
      if (jsonMatch != null) {
        final jsonStr = jsonMatch.group(0)!;
        final data = jsonDecode(jsonStr);
        return TaskProposal.fromJson(data);
      }
    } catch (e) {
      // Fall through to fallback
    }
    return _fallbackParse(originalInput);
  }

  TaskProposal _fallbackParse(String userInput) {
    // Simple rule-based fallback when API fails
    final lowerInput = userInput.toLowerCase();

    // Detect intent
    if (lowerInput.contains('今天') || lowerInput.contains('什么') || lowerInput.contains('安排')) {
      return TaskProposal(
        intent: 'query',
        queryType: 'today',
        explanation: '查询今天的日程安排',
      );
    }

    // Default: Assume it's an add request with basic extraction
    return TaskProposal(
      intent: 'add',
      explanation: '收到你的请求，让我帮你安排',
      task: TaskProposalData(
        title: userInput,
        priority: 'P2', // Default to P2 (collaborative)
      ),
    );
  }
}

/// Data structures for AI responses
class TaskProposal {
  final String intent;
  final String? queryType;
  final TaskProposalData? task;
  final List<Conflict>? conflicts;
  final String explanation;

  TaskProposal({
    required this.intent,
    this.queryType,
    this.task,
    this.conflicts,
    required this.explanation,
  });

  factory TaskProposal.fromJson(Map<String, dynamic> json) {
    return TaskProposal(
      intent: json['intent'] ?? 'query',
      queryType: json['queryType'],
      task: json['task'] != null ? TaskProposalData.fromJson(json['task']) : null,
      conflicts: json['conflicts'] != null
          ? (json['conflicts'] as List).map((c) => Conflict.fromJson(c)).toList()
          : null,
      explanation: json['explanation'] ?? '',
    );
  }
}

class TaskProposalData {
  final String title;
  final String? description;
  final DateTime? startTime;
  final DateTime? endTime;
  final String priority; // P0, P1, P2, P3
  final String? location;

  TaskProposalData({
    required this.title,
    this.description,
    this.startTime,
    this.endTime,
    required this.priority,
    this.location,
  });

  factory TaskProposalData.fromJson(Map<String, dynamic> json) {
    return TaskProposalData(
      title: json['title'] ?? '',
      description: json['description'],
      startTime: json['startTime'] != null ? DateTime.parse(json['startTime']) : null,
      endTime: json['endTime'] != null ? DateTime.parse(json['endTime']) : null,
      priority: json['priority'] ?? 'P2',
      location: json['location'],
    );
  }

  /// Convert to TasksCompanion for database insertion
  TasksCompanion toTasksCompanion() {
    return TasksCompanion.insert(
      title: title,
      description: description != null ? Value(description) : const Value(null),
      startTime: startTime ?? DateTime.now(),
      endTime: endTime ?? DateTime.now().add(const Duration(hours: 1)),
      priority: _priorityFromString(priority),
      status: 'pending',
      lastModified: DateTime.now(),
    );
  }

  String _priorityFromString(String p) {
    switch (p.toUpperCase()) {
      case 'P0':
        return 'P0';
      case 'P1':
        return 'P1';
      case 'P2':
        return 'P2';
      case 'P3':
        return 'P3';
      default:
        return 'P2';
    }
  }
}

class Conflict {
  final String existingTask;
  final String conflictType;
  final String suggestion;

  Conflict({
    required this.existingTask,
    required this.conflictType,
    required this.suggestion,
  });

  factory Conflict.fromJson(Map<String, dynamic> json) {
    return Conflict(
      existingTask: json['existingTask'] ?? '',
      conflictType: json['conflictType'] ?? '',
      suggestion: json['suggestion'] ?? '',
    );
  }
}
