import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../models/task_model.dart';
import '../models/schedule_analysis.dart';

class AiScheduleService extends ChangeNotifier {

  ScheduleAnalysis? _currentAnalysis;
  bool _isLoading = false;
  String? _errorMessage;

  final String _apikey = "";

  ScheduleAnalysis? get currentAnalysis => _currentAnalysis;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> analyzeSchedule(List<TaskModel> tasks) async {
    if (_apikey.isEmpty || tasks.isEmpty) return;

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final model = GenerativeModel(model: "gemini-1.5-flash", apiKey: _apikey);
      final taskJson = jsonEncode(tasks.map((t) => t.toJson()).toList());

      final prompt = '''
       You are an expert student scheduling assistant. The user provided the following task for their day in JSON format:
       \$tasksJson
       
       Please provide exactly 4 sections of markdown text:
       1. ### Detected Conflicts
       List any scheduling conflicts or state that there are none.
       2. ### Ranked Tasks
       ranks which tasks needed attention first.
       3.### Recommended Schedule
       Provide a revised daily timeline view adjusting the task times
       4. ### Explanation
       Explain why this recommendation was made.
      ''';
      final content = [Content.text(prompt)];
      final response = await model.generateContent(content);

      _currentAnalysis = _parseResponse(response.text ?? '');
    } catch (e){
      _errorMessage = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();

    }
  }

  ScheduleAnalysis _parseResponse(String fullText){
    String conflicts = "", rankedTask = "", recommendedSchedule = "", explanation = "";

    final sections = fullText.split('### ');
    for (var section in sections){
      if (section.startsWith('Detected Conflicts')) conflicts = section.replaceFirst('Detected Conflicts', '').trim();
      if (section.startsWith('Ranked Tasks')) rankedTask = section.replaceFirst('Ranked Tasks', '').trim();
      if (section.startsWith('Recommended Schedule')) recommendedSchedule = section.replaceFirst('Recommended Schedule', '').trim();
      if (section.startsWith('Explanation')) explanation = section.replaceFirst('Explanation', '').trim();


    }
    return ScheduleAnalysis(
      conflicts: conflicts,
      rankedTasks: rankedTask,
      recommendedSchedule: recommendedSchedule,
      explanation: explanation,
    );
  }

}