/// Fixed set of event types offered as multi-select chips. Kept as plain
/// strings (not an enum) since orders store a List<String> and the spec
/// treats these as freely tag-like rather than a closed Hive enum.
class EventTypes {
  EventTypes._();

  static const List<String> all = [
    'Wedding',
    'Reception',
    'Engagement',
    'Birthday',
    'Maternity',
    'Corporate',
    'Other',
  ];
}
