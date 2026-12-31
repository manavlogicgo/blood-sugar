/// Used until Remote Config has answered, by key, so that a new user with slow
/// internet gets notifications too. The same as in
/// remote_config/remote_config_template.json.
///
/// `notif_paywall_close` is not here: which plan to offer is decided in Remote
/// Config only. To turn one off, set `enable` to false there: deleting the key
/// brings these values back.
const defaultNotificationConfig = <String, Map<String, dynamic>>{
  'notif_settings': {
    'enable': true,
    'max_per_day': 2,
    'min_gap_minutes': 120,
    'quiet_start_hour': 22,
    'quiet_end_hour': 9,
    'random_message': true,
  },
  'notif_daily_record': {
    'enable': true,
    'show_for_premium': true,
    'only_if_no_record_today': true,
    'days': ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
    'hour': 20,
    'minute': 0,
    'cooldown_minutes': 1200,
    'messages': [
      {
        'title': 'Time to log your blood sugar 🩸',
        'body': 'You have no reading for today. Add one in a few seconds',
      },
      {
        'title': 'Did you check today? 📋',
        'body': "Save today's reading and keep your history complete",
      },
      {
        'title': 'Keep your record going 📈',
        'body': 'One reading a day makes your trend easier to see',
      },
      {
        'title': "Don't forget today's reading ⏰",
        'body': 'Tap to add your blood sugar now',
      },
      {
        'title': 'Today is still empty 📝',
        'body': 'Add your blood sugar reading before the day ends',
      },
      {
        'title': 'A quick check-in 💙',
        'body': 'Log your reading, add a note and you are done',
      },
      {
        'title': 'Before or after a meal? 🍽️',
        'body': 'Save your reading with the right condition',
      },
      {
        'title': 'Your daily log is waiting 📖',
        'body': "It takes less than a minute to add today's reading",
      },
    ],
  },
  'notif_export_report': {
    'enable': true,
    'show_for_premium': true,
    'only_if_not_used': true,
    'min_records': 3,
    'after_hours': 6,
    'days': ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
    'cooldown_minutes': 4320,
    'max_count': 3,
    'messages': [
      {
        'title': 'Doctor visit coming up? 🩺',
        'body': 'Export your readings as a file and share them easily',
      },
      {
        'title': 'Your records in one file 📄',
        'body': 'Export your blood sugar history and keep a copy',
      },
      {
        'title': 'Share your readings easily 📤',
        'body': 'Try Export in Settings to send your records to your doctor',
      },
      {
        'title': 'Keep your history safe 💾',
        'body': 'Save a copy of all your readings with Export',
      },
      {
        'title': 'No more writing it down ✍️',
        'body': 'Export every reading with its date and time in one file',
      },
      {
        'title': 'Ready for your next checkup? 📊',
        'body': 'Take your blood sugar history with you',
      },
    ],
  },
  'notif_inactive_user': {
    'enable': true,
    'show_for_premium': true,
    'after_days': [3, 7, 14],
    'repeat_every_days': 7,
    'days': ['mon', 'tue', 'wed', 'thu', 'fri', 'sat', 'sun'],
    'hour': 10,
    'minute': 0,
    'cooldown_minutes': 720,
    'messages': [
      {
        'title': 'We miss you 👋',
        'body': 'Come back and add your latest blood sugar reading',
      },
      {
        'title': 'How have you been? 💙',
        'body': 'A new reading helps you see how things are going',
      },
      {
        'title': 'Your history is waiting 📈',
        'body': 'Open the app and continue where you stopped',
      },
      {
        'title': "It's been a while 📅",
        'body': 'Add a reading today and start tracking again',
      },
      {
        'title': 'Start again today 🌱',
        'body': 'One reading is all it takes to get back on track',
      },
      {
        'title': 'Learn something new 📚',
        'body': 'Read simple articles about blood sugar in the app',
      },
    ],
  },
};
