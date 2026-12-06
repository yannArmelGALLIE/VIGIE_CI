import 'package:formz/formz.dart';

class RequiredSelectionInput extends FormzInput<String, String> {
  const RequiredSelectionInput.pure() : super.pure('');

  const RequiredSelectionInput.dirty(super.value) : super.dirty();

  @override
  String? validator(String value) =>
      value.isEmpty ? 'Ce champ est obligatoire.' : null;
}

class OnsetDateInput extends FormzInput<DateTime?, String> {
  const OnsetDateInput.pure() : super.pure(null);

  const OnsetDateInput.dirty(super.value) : super.dirty();

  @override
  String? validator(DateTime? value) {
    if (value == null) {
      return 'Choisissez une date.';
    }

    final selectedDate = DateTime(value.year, value.month, value.day);
    final today = DateTime.now();
    final currentDate = DateTime(today.year, today.month, today.day);
    return selectedDate.isAfter(currentDate)
        ? 'La date ne peut pas être dans le futur.'
        : null;
  }
}

class HouseholdCountInput extends FormzInput<String, String> {
  const HouseholdCountInput.pure() : super.pure('');

  const HouseholdCountInput.dirty(super.value) : super.dirty();

  @override
  String? validator(String value) {
    final count = int.tryParse(value);
    return count == null || count < 1
        ? 'Entrez un nombre supérieur ou égal à 1.'
        : null;
  }
}

class SeverityAnswersInput extends FormzInput<Map<String, bool>, String> {
  const SeverityAnswersInput.pure()
    : requiredKeys = const {},
      super.pure(const {});

  SeverityAnswersInput.dirty(
    Map<String, bool> value, {
    required Set<String> requiredKeys,
  }) : requiredKeys = Set.unmodifiable(requiredKeys),
       super.dirty(Map.unmodifiable(value));

  final Set<String> requiredKeys;

  @override
  String? validator(Map<String, bool> value) =>
      requiredKeys.every(value.containsKey)
      ? null
      : 'Répondez à toutes les questions.';
}
