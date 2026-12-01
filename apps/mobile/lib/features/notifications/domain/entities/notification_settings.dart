/// The push events a user can switch off (spec 7.5, BR-PSH-01). The wire
/// name is the field of NotificationSettingsDto. "Payment tracking stopped"
/// is a local notification of the phone and is not listed here.
enum PushEvent {
  friendRequestReceived,
  friendRequestAccepted,
  joinRequest,
  joinApproved,
  newPost,
  reaction,
  insightReady;

  String get wireName => name;
}

/// One toggle per [PushEvent]. Default: all on (BR-PSH-01).
class NotificationSettings {
  const NotificationSettings(this._on);

  /// All events on.
  NotificationSettings.allOn()
    : _on = {for (final e in PushEvent.values) e: true};

  final Map<PushEvent, bool> _on;

  bool isOn(PushEvent e) => _on[e] ?? true;

  NotificationSettings withEvent(PushEvent e, bool on) =>
      NotificationSettings({..._on, e: on});

  Map<PushEvent, bool> get values => {
    for (final e in PushEvent.values) e: isOn(e),
  };

  @override
  bool operator ==(Object other) =>
      other is NotificationSettings &&
      PushEvent.values.every((e) => other.isOn(e) == isOn(e));

  @override
  int get hashCode => Object.hashAll(PushEvent.values.map(isOn));

  @override
  String toString() => 'NotificationSettings($values)';
}
