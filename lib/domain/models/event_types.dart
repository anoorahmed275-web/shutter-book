/// Fixed set of event types offered as multi-select chips. Kept as plain
/// strings (not an enum) since orders store a List<String> and these are
/// freely tag-like rather than a closed enum. Relocated from
/// `lib/models/event_types.dart` in Phase 2B — unchanged, moved because it
/// has no Hive dependency and belongs with the rest of the domain layer.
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
