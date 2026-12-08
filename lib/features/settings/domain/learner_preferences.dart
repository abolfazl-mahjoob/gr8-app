/// Account preferences from the reviewed server contract. Mandatory security
/// messages are not configurable here. OS push permission is separate.
enum LearnerPreference { learning, reminders, messages, push }

final class LearnerPreferences {
  LearnerPreferences(Map<LearnerPreference, bool> values)
    : values = Map.unmodifiable(values);

  /// An absent key means the server has not enabled that preference.
  final Map<LearnerPreference, bool> values;
}
