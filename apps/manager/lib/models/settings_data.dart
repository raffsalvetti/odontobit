// lib/models/settings_data.dart

class SettingsData {
  bool enableNotifications;
  String notificationSound;
  String theme;
  int sessionTimeoutMinutes;
  String clinicName;

  SettingsData({
    required this.enableNotifications,
    required this.notificationSound,
    required this.theme,
    required this.sessionTimeoutMinutes,
    required this.clinicName,
  });

  // A factory constructor to create default settings.
  // In a real app, you would load this from SharedPreferences or a database.
  factory SettingsData.defaults() {
    return SettingsData(
      enableNotifications: true,
      notificationSound: 'Default',
      theme: 'Light',
      sessionTimeoutMinutes: 15,
      clinicName: 'OdontoBit Clinic',
    );
  }

  // A method to create a copy of the settings. This is useful for editing
  // without modifying the original state until the user hits "Save".
  SettingsData copy() {
    return SettingsData(
      enableNotifications: enableNotifications,
      notificationSound: notificationSound,
      theme: theme,
      sessionTimeoutMinutes: sessionTimeoutMinutes,
      clinicName: clinicName,
    );
  }
}
