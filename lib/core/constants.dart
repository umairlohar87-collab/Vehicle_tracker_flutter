import 'package:material_ui/material_ui.dart';

/// Currency symbol shown throughout the app. Change here to localise.
const String kCurrency = 'Rs';

const List<String> kFuelTypes = ['Petrol', 'Diesel', 'CNG', 'Hybrid', 'Electric'];

const List<String> kExpenseCategories = [
  'fuel',
  'service',
  'insurance',
  'toll',
  'parking',
  'repair',
  'other',
];

const Map<String, IconData> kExpenseIcons = {
  'fuel': Icons.local_gas_station_outlined,
  'service': Icons.build_outlined,
  'insurance': Icons.verified_user_outlined,
  'toll': Icons.toll_outlined,
  'parking': Icons.local_parking_outlined,
  'repair': Icons.car_repair_outlined,
  'other': Icons.receipt_long_outlined,
};

const List<String> kReminderTypes = [
  'Oil Change',
  'Service',
  'Insurance',
  'Tyre Rotation',
  'Registration',
  'Other',
];

const List<String> kShareRoles = ['viewer', 'editor'];

/// Alert type keys and display labels.
const Map<String, String> kAlertLabels = {
  'IGNITION_ON': 'Ignition On',
  'IGNITION_OFF': 'Ignition Off',
  'UNAUTHORIZED_START_ATTEMPT': 'Unauthorized Start',
  'IMMOBILIZER_ENGAGED': 'Immobilizer On',
  'IMMOBILIZER_DISENGAGED': 'Immobilizer Off',
  'GEOFENCE_ENTER': 'Geofence Enter',
  'GEOFENCE_EXIT': 'Geofence Exit',
  'SPEEDING': 'Overspeed',
  'POWER_CUT': 'Power Cut',
  'SOS': 'SOS',
  'THEFT_ALERT': 'Theft Alert',
  'OVERSPEED': 'Overspeed',
  'LOW_FUEL': 'Low Fuel',
  'MAINTENANCE_DUE': 'Maintenance Due',
};

const Map<String, IconData> kAlertIcons = {
  'IGNITION_ON': Icons.power_settings_new,
  'IGNITION_OFF': Icons.power_off_outlined,
  'UNAUTHORIZED_START_ATTEMPT': Icons.gpp_bad_outlined,
  'IMMOBILIZER_ENGAGED': Icons.lock_outline,
  'IMMOBILIZER_DISENGAGED': Icons.lock_open_outlined,
  'GEOFENCE_ENTER': Icons.login,
  'GEOFENCE_EXIT': Icons.logout,
  'SPEEDING': Icons.speed,
  'POWER_CUT': Icons.power_outlined,
  'SOS': Icons.sos_outlined,
  'THEFT_ALERT': Icons.shield_outlined,
  'OVERSPEED': Icons.speed,
  'LOW_FUEL': Icons.local_gas_station_outlined,
  'MAINTENANCE_DUE': Icons.build_circle_outlined,
};

String capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
