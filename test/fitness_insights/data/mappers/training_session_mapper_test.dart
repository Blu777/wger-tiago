import 'package:flutter_test/flutter_test.dart';
import 'package:wger/core/language.dart';
import 'package:wger/features/exercises/models/category.dart';
import 'package:wger/features/exercises/models/exercise.dart';
import 'package:wger/features/exercises/models/translation.dart';
import 'package:wger/features/fitness_insights/data/mappers/training_session_mapper.dart';
import 'package:wger/features/routines/models/log.dart';
import 'package:wger/features/routines/models/session.dart';

void main() {
  const english = Language(id: 2, shortName: 'en', fullName: 'English');
  const spanish = Language(id: 4, shortName: 'es', fullName: 'Spanish');
  const category = ExerciseCategory(id: 1, name: 'Legs');

  group('mapWorkoutSession', () {
    test('maps empty session correctly', () {
      final source = WorkoutSession(
        routineId: 1,
        datetimeStart: DateTime(2024, 1, 1),
        impression: WorkoutImpression.neutral,
        logs: [],
      );

      final result = mapWorkoutSession(source);

      expect(result.exercises, isEmpty);
      expect(result.date, DateTime(2024, 1, 1));
      expect(result.impression, 2);
    });

    test('maps session with single exercise and multiple sets', () {
      const exercise = Exercise(
        id: 1,
        uuid: 'ex-1',
        category: category,
        translations: [Translation(name: 'Squat', language: english, description: '')],
      );
      final log1 = Log(
        exerciseId: 1,
        routineId: 1,
        weight: 100,
        repetitions: 5,
      )..exerciseObj = exercise;
      final log2 = Log(
        exerciseId: 1,
        routineId: 1,
        weight: 105,
        repetitions: 5,
      )..exerciseObj = exercise;
      final source = WorkoutSession(
        routineId: 1,
        datetimeStart: DateTime(2024, 1, 1),
        impression: WorkoutImpression.good,
        logs: [log1, log2],
      );

      final result = mapWorkoutSession(source);

      expect(result.exercises.length, 1);
      expect(result.exercises.first.exerciseName, 'Squat');
      expect(result.exercises.first.sets.length, 2);
      expect(result.exercises.first.sets.first.weight, 100);
      expect(result.exercises.first.sets.last.weight, 105);
    });

    test('prefers Spanish exercise translation over English', () {
      const exercise = Exercise(
        id: 2,
        uuid: 'ex-2',
        category: category,
        translations: [
          Translation(name: 'Squat', language: english, description: ''),
          Translation(name: 'Sentadilla', language: spanish, description: ''),
        ],
      );
      final log = Log(
        exerciseId: 2,
        routineId: 1,
        weight: 100,
        repetitions: 5,
      )..exerciseObj = exercise;
      final source = WorkoutSession(
        routineId: 1,
        datetimeStart: DateTime(2024, 1, 1),
        logs: [log],
      );

      final result = mapWorkoutSession(source);

      expect(result.exercises.first.exerciseName, 'Sentadilla');
    });

    test('ignores logs with null weight or repetitions', () {
      const exercise = Exercise(
        id: 1,
        uuid: 'ex-1',
        category: category,
        translations: [Translation(name: 'Bench', language: english, description: '')],
      );
      final log1 = Log(
        exerciseId: 1,
        routineId: 1,
        weight: 80,
        repetitions: 8,
      )..exerciseObj = exercise;
      final log2 = Log(
        exerciseId: 1,
        routineId: 1,
        weight: null,
        repetitions: 8,
      )..exerciseObj = exercise;
      final source = WorkoutSession(
        routineId: 1,
        datetimeStart: DateTime(2024, 1, 1),
        impression: WorkoutImpression.neutral,
        logs: [log1, log2],
      );

      final result = mapWorkoutSession(source);

      expect(result.exercises.first.sets.length, 1);
    });
  });
}
