import 'package:wger/core/consts.dart';
import 'package:wger/features/exercises/models/translation.dart';
import 'package:wger/features/fitness_insights/domain/entities/exercise_performance.dart';
import 'package:wger/features/fitness_insights/domain/entities/exercise_set.dart';
import 'package:wger/features/fitness_insights/domain/entities/training_session.dart';
import 'package:wger/features/routines/models/log.dart';
import 'package:wger/features/routines/models/session.dart';

/// Pure function that maps a wger [WorkoutSession] to a domain
/// [TrainingSession]. No side effects, no dependencies on framework code.
TrainingSession mapWorkoutSession(WorkoutSession source) {
  // Group logs by exerciseId
  final logsByExercise = <int, List<Log>>{};
  for (final log in source.logs) {
    logsByExercise.putIfAbsent(log.exerciseId, () => []).add(log);
  }

  final performances = <ExercisePerformance>[];
  for (final entry in logsByExercise.entries) {
    final logs = entry.value;
    if (logs.isEmpty) {
      continue;
    }

    // Safely extract exercise name and muscles.
    String exerciseName;
    final muscleNames = <String>[];
    final exercise = logs.first.exerciseObjOrNull;
    if (exercise != null) {
      exerciseName = _pickExerciseName(exercise.translations, entry.key);
      for (final m in exercise.muscles) {
        muscleNames.add(m.name);
      }
      for (final m in exercise.musclesSecondary) {
        if (!muscleNames.contains(m.name)) {
          muscleNames.add(m.name);
        }
      }
    } else {
      exerciseName = 'Exercise ${entry.key}';
    }

    final sets = logs
        .where((log) => log.weight != null && log.repetitions != null)
        .map(
          (log) => ExerciseSet(
            weight: log.weight!,
            repetitions: log.repetitions!,
          ),
        )
        .toList();

    if (sets.isNotEmpty) {
      performances.add(
        ExercisePerformance(
          exerciseId: entry.key,
          exerciseName: exerciseName,
          sets: sets,
          muscleNames: muscleNames,
        ),
      );
    }
  }

  int? durationMinutes;
  final duration = source.duration;
  if (duration != null) {
    durationMinutes = duration.inMinutes;
  }

  return TrainingSession(
    date: source.datetimeStart,
    exercises: performances,
    impression: int.tryParse(source.impression.wireValue),
    durationMinutes: durationMinutes,
  );
}

/// Busca el nombre del ejercicio en español, luego inglés, luego cualquier disponible.
String _pickExerciseName(List<Translation> translations, int exerciseId) {
  if (translations.isEmpty) {
    return 'Exercise $exerciseId';
  }

  String? fallback;
  for (final t in translations) {
    final code = t.language.shortName;
    if (code == 'es') {
      return t.name;
    }
    if (code == LANGUAGE_SHORT_ENGLISH) {
      fallback = t.name;
    }
  }

  return fallback ?? translations.first.name;
}
