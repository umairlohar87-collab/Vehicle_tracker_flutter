class NamedRef {
  final String id;
  final String? name;

  const NamedRef({required this.id, this.name});

  factory NamedRef.fromJson(Map<String, dynamic> json) => NamedRef(
        id: json['id'] as String? ?? '',
        name: json['name'] as String?,
      );
}

class VehicleRef {
  final String id;
  final String plate;
  final int? odometer;
  final String? make;
  final String? model;

  const VehicleRef({
    required this.id,
    required this.plate,
    this.odometer,
    this.make,
    this.model,
  });

  factory VehicleRef.fromJson(Map<String, dynamic> json) => VehicleRef(
        id: json['id'] as String? ?? '',
        plate: json['plate'] as String? ?? '',
        odometer: (json['odometer'] as num?)?.toInt(),
        make: json['make'] as String?,
        model: json['model'] as String?,
      );
}

class AlertItem {
  final String id;
  final String kind;
  final String severity;
  final String message;
  final String ts;
  final double? lat;
  final double? lng;
  final String? acknowledgedAt;
  final VehicleRef? vehicle;

  const AlertItem({
    required this.id,
    required this.kind,
    required this.severity,
    required this.message,
    required this.ts,
    this.lat,
    this.lng,
    this.acknowledgedAt,
    this.vehicle,
  });

  bool get isAcknowledged => acknowledgedAt != null && acknowledgedAt!.isNotEmpty;

  factory AlertItem.fromJson(Map<String, dynamic> json) => AlertItem(
        id: json['id'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        severity: json['severity'] as String? ?? 'INFO',
        message: json['message'] as String? ?? '',
        ts: json['ts'] as String? ?? '',
        lat: (json['lat'] as num?)?.toDouble(),
        lng: (json['lng'] as num?)?.toDouble(),
        acknowledgedAt: json['acknowledgedAt'] as String?,
        vehicle: json['vehicle'] is Map<String, dynamic>
            ? VehicleRef.fromJson(json['vehicle'] as Map<String, dynamic>)
            : null,
      );
}

class TrendPoint {
  final String day;
  final double km;
  final int trips;

  const TrendPoint({required this.day, required this.km, required this.trips});

  factory TrendPoint.fromJson(Map<String, dynamic> json) => TrendPoint(
        day: json['day'] as String? ?? '',
        km: (json['km'] as num?)?.toDouble() ?? 0,
        trips: (json['trips'] as num?)?.toInt() ?? 0,
      );
}

class DashboardSummary {
  final int vehicles;
  final int devices;
  final int onlineDevices;
  final int openAlerts;
  final int activeTrips;

  const DashboardSummary({
    required this.vehicles,
    required this.devices,
    required this.onlineDevices,
    required this.openAlerts,
    required this.activeTrips,
  });

  factory DashboardSummary.fromJson(Map<String, dynamic> json) => DashboardSummary(
        vehicles: (json['vehicles'] as num?)?.toInt() ?? 0,
        devices: (json['devices'] as num?)?.toInt() ?? 0,
        onlineDevices: (json['onlineDevices'] as num?)?.toInt() ?? 0,
        openAlerts: (json['openAlerts'] as num?)?.toInt() ?? 0,
        activeTrips: (json['activeTrips'] as num?)?.toInt() ?? 0,
      );
}

class DashboardResponse {
  final DashboardSummary summary;
  final List<AlertItem> recentAlerts;
  final List<TrendPoint> trend;

  const DashboardResponse({
    required this.summary,
    required this.recentAlerts,
    required this.trend,
  });

  factory DashboardResponse.fromJson(Map<String, dynamic> json) => DashboardResponse(
        summary: DashboardSummary.fromJson(
          (json['summary'] as Map<String, dynamic>?) ?? const {},
        ),
        recentAlerts: ((json['recentAlerts'] as List<dynamic>?) ?? const [])
            .map((e) => AlertItem.fromJson(e as Map<String, dynamic>))
            .toList(),
        trend: ((json['trend'] as List<dynamic>?) ?? const [])
            .map((e) => TrendPoint.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class DeviceSummary {
  final String id;
  final String imei;
  final String status;
  final String? model;
  final String? protocol;
  final String? lastSeenAt;

  const DeviceSummary({
    required this.id,
    required this.imei,
    required this.status,
    this.model,
    this.protocol,
    this.lastSeenAt,
  });

  factory DeviceSummary.fromJson(Map<String, dynamic> json) => DeviceSummary(
        id: json['id'] as String? ?? '',
        imei: json['imei'] as String? ?? '',
        status: json['status'] as String? ?? 'OFFLINE',
        model: json['model'] as String?,
        protocol: json['protocol'] as String?,
        lastSeenAt: json['lastSeenAt'] as String?,
      );
}

class VehicleListItem {
  final String id;
  final String plate;
  final String? make;
  final String? model;
  final int? year;
  final String? color;
  final String? fuelType;
  final String status;
  final int odometer;
  final NamedRef? driver;
  final DeviceSummary? device;
  final int tripCount;
  final int alertCount;

  const VehicleListItem({
    required this.id,
    required this.plate,
    this.make,
    this.model,
    this.year,
    this.color,
    this.fuelType,
    required this.status,
    required this.odometer,
    this.driver,
    this.device,
    this.tripCount = 0,
    this.alertCount = 0,
  });

  String get displayLabel {
    final parts = [make, model].where((e) => e != null && e.isNotEmpty).join(' ');
    return parts.isEmpty ? plate : parts;
  }

  factory VehicleListItem.fromJson(Map<String, dynamic> json) {
    final count = (json['_count'] as Map<String, dynamic>?) ?? const {};
    return VehicleListItem(
      id: json['id'] as String? ?? '',
      plate: json['plate'] as String? ?? '',
      make: json['make'] as String?,
      model: json['model'] as String?,
      year: (json['year'] as num?)?.toInt(),
      color: json['color'] as String?,
      fuelType: json['fuelType'] as String?,
      status: json['status'] as String? ?? 'ACTIVE',
      odometer: (json['odometer'] as num?)?.toInt() ?? 0,
      driver: json['driver'] is Map<String, dynamic>
          ? NamedRef.fromJson(json['driver'] as Map<String, dynamic>)
          : null,
      device: json['device'] is Map<String, dynamic>
          ? DeviceSummary.fromJson(json['device'] as Map<String, dynamic>)
          : null,
      tripCount: (count['trips'] as num?)?.toInt() ?? 0,
      alertCount: (count['alerts'] as num?)?.toInt() ?? 0,
    );
  }
}

class TrackPoint {
  final double lat;
  final double lng;
  final double? speed;
  final String ts;

  const TrackPoint({
    required this.lat,
    required this.lng,
    this.speed,
    required this.ts,
  });

  factory TrackPoint.fromJson(Map<String, dynamic> json) => TrackPoint(
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        speed: (json['speed'] as num?)?.toDouble(),
        ts: json['ts'] as String? ?? '',
      );
}

class TripSummary {
  final String id;
  final String startTs;
  final String? endTs;
  final int? distanceM;
  final int? durationS;
  final double? maxSpeed;
  final String status;

  const TripSummary({
    required this.id,
    required this.startTs,
    this.endTs,
    this.distanceM,
    this.durationS,
    this.maxSpeed,
    required this.status,
  });

  factory TripSummary.fromJson(Map<String, dynamic> json) => TripSummary(
        id: json['id'] as String? ?? '',
        startTs: json['startTs'] as String? ?? '',
        endTs: json['endTs'] as String?,
        distanceM: (json['distanceM'] as num?)?.toInt(),
        durationS: (json['durationS'] as num?)?.toInt(),
        maxSpeed: (json['maxSpeed'] as num?)?.toDouble(),
        status: json['status'] as String? ?? 'COMPLETED',
      );
}

class VehicleDetail {
  final String id;
  final String plate;
  final String? make;
  final String? model;
  final int? year;
  final String? vin;
  final String? color;
  final String? fuelType;
  final String status;
  final int odometer;
  final String? notes;
  final NamedRef? driver;
  final DeviceSummary? device;
  final List<TripSummary> trips;
  final List<MaintenanceRecord> maintenance;
  final bool immobilizerLocked;
  final bool theftAlertEnabled;
  final String? lastIgnitionAt;

  const VehicleDetail({
    required this.id,
    required this.plate,
    this.make,
    this.model,
    this.year,
    this.vin,
    this.color,
    this.fuelType,
    required this.status,
    required this.odometer,
    this.notes,
    this.driver,
    this.device,
    this.trips = const [],
    this.maintenance = const [],
    this.immobilizerLocked = false,
    this.theftAlertEnabled = true,
    this.lastIgnitionAt,
  });

  factory VehicleDetail.fromJson(Map<String, dynamic> json) => VehicleDetail(
        id: json['id'] as String? ?? '',
        plate: json['plate'] as String? ?? '',
        make: json['make'] as String?,
        model: json['model'] as String?,
        year: (json['year'] as num?)?.toInt(),
        vin: json['vin'] as String?,
        color: json['color'] as String?,
        fuelType: json['fuelType'] as String?,
        status: json['status'] as String? ?? 'ACTIVE',
        odometer: (json['odometer'] as num?)?.toInt() ?? 0,
        notes: json['notes'] as String?,
        driver: json['driver'] is Map<String, dynamic>
            ? NamedRef.fromJson(json['driver'] as Map<String, dynamic>)
            : null,
        device: json['device'] is Map<String, dynamic>
            ? DeviceSummary.fromJson(json['device'] as Map<String, dynamic>)
            : null,
        trips: ((json['trips'] as List<dynamic>?) ?? const [])
            .map((e) => TripSummary.fromJson(e as Map<String, dynamic>))
            .toList(),
        maintenance: ((json['maintenance'] as List<dynamic>?) ?? const [])
            .map((e) => MaintenanceRecord.fromJson(e as Map<String, dynamic>))
            .toList(),
        immobilizerLocked: json['immobilizerLocked'] as bool? ?? false,
        theftAlertEnabled: json['theftAlertEnabled'] as bool? ?? true,
        lastIgnitionAt: json['lastIgnitionAt'] as String?,
      );
}

class IgnitionStatus {
  final String vehicleId;
  final String plate;
  final String ignition;
  final bool immobilizerLocked;
  final bool hasDevice;
  final bool deviceOnline;
  final bool? acc;
  final bool? relayCut;
  final String? lastSeenAt;
  final bool commandPending;

  const IgnitionStatus({
    required this.vehicleId,
    required this.plate,
    required this.ignition,
    required this.immobilizerLocked,
    required this.hasDevice,
    this.deviceOnline = false,
    this.acc,
    this.relayCut,
    this.lastSeenAt,
    this.commandPending = false,
  });

  factory IgnitionStatus.fromJson(Map<String, dynamic> json) {
    final dev = json['device'] as Map<String, dynamic>?;
    return IgnitionStatus(
      vehicleId: json['vehicleId'] as String? ?? '',
      plate: json['plate'] as String? ?? '',
      ignition: json['ignition'] as String? ?? 'off',
      immobilizerLocked: json['immobilizerLocked'] as bool? ?? false,
      hasDevice: json['hasDevice'] as bool? ?? false,
      deviceOnline: dev?['online'] as bool? ?? false,
      acc: dev?['acc'] as bool?,
      relayCut: dev?['relayCut'] as bool?,
      lastSeenAt: dev?['lastSeenAt'] as String?,
      commandPending: dev?['commandPending'] as bool? ?? false,
    );
  }
}

class MaintenanceRecord {
  final String id;
  final String kind;
  final String status;
  final String title;
  final String? notes;
  final String? vendor;
  final String? dueAt;
  final int? dueOdometer;
  final String? completedAt;
  final int? costCents;
  final VehicleRef? vehicle;

  const MaintenanceRecord({
    required this.id,
    required this.kind,
    required this.status,
    required this.title,
    this.notes,
    this.vendor,
    this.dueAt,
    this.dueOdometer,
    this.completedAt,
    this.costCents,
    this.vehicle,
  });

  bool get isOverdue {
    if (status != 'SCHEDULED' && status != 'IN_PROGRESS') return false;
    if (dueAt != null) {
      final dt = DateTime.tryParse(dueAt!);
      if (dt != null && dt.isBefore(DateTime.now())) return true;
    }
    if (dueOdometer != null && vehicle?.odometer != null) {
      if (vehicle!.odometer! >= dueOdometer!) return true;
    }
    return false;
  }

  factory MaintenanceRecord.fromJson(Map<String, dynamic> json) =>
      MaintenanceRecord(
        id: json['id'] as String? ?? '',
        kind: json['kind'] as String? ?? 'SERVICE',
        status: json['status'] as String? ?? 'SCHEDULED',
        title: json['title'] as String? ?? '',
        notes: json['notes'] as String?,
        vendor: json['vendor'] as String?,
        dueAt: json['dueAt'] as String?,
        dueOdometer: (json['dueOdometer'] as num?)?.toInt(),
        completedAt: json['completedAt'] as String?,
        costCents: (json['costCents'] as num?)?.toInt(),
        vehicle: json['vehicle'] is Map<String, dynamic>
            ? VehicleRef.fromJson(json['vehicle'] as Map<String, dynamic>)
            : null,
      );
}

class ReportVehicleStat {
  final String vehicleId;
  final String plate;
  final int trips;
  final int distanceM;
  final int durationS;
  final int idleTimeS;
  final double maxSpeed;

  const ReportVehicleStat({
    required this.vehicleId,
    required this.plate,
    required this.trips,
    required this.distanceM,
    required this.durationS,
    required this.idleTimeS,
    required this.maxSpeed,
  });

  factory ReportVehicleStat.fromJson(Map<String, dynamic> json) =>
      ReportVehicleStat(
        vehicleId: json['vehicleId'] as String? ?? '',
        plate: json['plate'] as String? ?? '',
        trips: (json['trips'] as num?)?.toInt() ?? 0,
        distanceM: (json['distanceM'] as num?)?.toInt() ?? 0,
        durationS: (json['durationS'] as num?)?.toInt() ?? 0,
        idleTimeS: (json['idleTimeS'] as num?)?.toInt() ?? 0,
        maxSpeed: (json['maxSpeed'] as num?)?.toDouble() ?? 0,
      );
}

class ReportDayStat {
  final String day;
  final int distanceM;
  final int trips;

  const ReportDayStat({
    required this.day,
    required this.distanceM,
    required this.trips,
  });

  factory ReportDayStat.fromJson(Map<String, dynamic> json) => ReportDayStat(
        day: json['day'] as String? ?? '',
        distanceM: (json['distanceM'] as num?)?.toInt() ?? 0,
        trips: (json['trips'] as num?)?.toInt() ?? 0,
      );
}

class AlertKindCount {
  final String kind;
  final int count;

  const AlertKindCount({required this.kind, required this.count});

  factory AlertKindCount.fromJson(Map<String, dynamic> json) => AlertKindCount(
        kind: json['kind'] as String? ?? '',
        count: (json['count'] as num?)?.toInt() ?? 0,
      );
}

class ReportResponse {
  final int days;
  final int totalTrips;
  final int totalDistanceM;
  final int totalDurationS;
  final int totalIdleTimeS;
  final List<ReportVehicleStat> perVehicle;
  final List<ReportDayStat> perDay;
  final List<AlertKindCount> alertsByKind;

  const ReportResponse({
    required this.days,
    required this.totalTrips,
    required this.totalDistanceM,
    required this.totalDurationS,
    required this.totalIdleTimeS,
    required this.perVehicle,
    required this.perDay,
    required this.alertsByKind,
  });

  factory ReportResponse.fromJson(Map<String, dynamic> json) {
    final totals = (json['totals'] as Map<String, dynamic>?) ?? const {};
    return ReportResponse(
      days: (json['days'] as num?)?.toInt() ?? 30,
      totalTrips: (totals['trips'] as num?)?.toInt() ?? 0,
      totalDistanceM: (totals['distanceM'] as num?)?.toInt() ?? 0,
      totalDurationS: (totals['durationS'] as num?)?.toInt() ?? 0,
      totalIdleTimeS: (totals['idleTimeS'] as num?)?.toInt() ?? 0,
      perVehicle: ((json['perVehicle'] as List<dynamic>?) ?? const [])
          .map((e) => ReportVehicleStat.fromJson(e as Map<String, dynamic>))
          .toList(),
      perDay: ((json['perDay'] as List<dynamic>?) ?? const [])
          .map((e) => ReportDayStat.fromJson(e as Map<String, dynamic>))
          .toList(),
      alertsByKind: ((json['alertsByKind'] as List<dynamic>?) ?? const [])
          .map((e) => AlertKindCount.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}

class TripItem {
  final String id;
  final String startTs;
  final String? endTs;
  final String? startAddress;
  final String? endAddress;
  final int? distanceM;
  final int? durationS;
  final int? idleTimeS;
  final double? maxSpeed;
  final double? avgSpeed;
  final String status;
  final VehicleRef vehicle;
  final NamedRef? driver;

  const TripItem({
    required this.id,
    required this.startTs,
    this.endTs,
    this.startAddress,
    this.endAddress,
    this.distanceM,
    this.durationS,
    this.idleTimeS,
    this.maxSpeed,
    this.avgSpeed,
    required this.status,
    required this.vehicle,
    this.driver,
  });

  factory TripItem.fromJson(Map<String, dynamic> json) => TripItem(
        id: json['id'] as String? ?? '',
        startTs: json['startTs'] as String? ?? '',
        endTs: json['endTs'] as String?,
        startAddress: json['startAddress'] as String?,
        endAddress: json['endAddress'] as String?,
        distanceM: (json['distanceM'] as num?)?.toInt(),
        durationS: (json['durationS'] as num?)?.toInt(),
        idleTimeS: (json['idleTimeS'] as num?)?.toInt(),
        maxSpeed: (json['maxSpeed'] as num?)?.toDouble(),
        avgSpeed: (json['avgSpeed'] as num?)?.toDouble(),
        status: json['status'] as String? ?? 'COMPLETED',
        vehicle: VehicleRef.fromJson(
          (json['vehicle'] as Map<String, dynamic>?) ?? const {},
        ),
        driver: json['driver'] is Map<String, dynamic>
            ? NamedRef.fromJson(json['driver'] as Map<String, dynamic>)
            : null,
      );
}

class AlertRuleItem {
  final String id;
  final String name;
  final String kind;
  final String severity;
  final bool active;

  const AlertRuleItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.severity,
    required this.active,
  });

  factory AlertRuleItem.fromJson(Map<String, dynamic> json) => AlertRuleItem(
        id: json['id'] as String? ?? '',
        name: json['name'] as String? ?? '',
        kind: json['kind'] as String? ?? '',
        severity: json['severity'] as String? ?? 'INFO',
        active: json['active'] as bool? ?? false,
      );
}

class LiveVehiclePosition {
  final String id;
  final String plate;
  final String label;
  final String status;
  final String? deviceStatus;
  final String? driverName;
  final double lat;
  final double lng;
  final double? speed;
  final double? heading;
  final bool? ignition;
  final String ts;

  const LiveVehiclePosition({
    required this.id,
    required this.plate,
    required this.label,
    required this.status,
    this.deviceStatus,
    this.driverName,
    required this.lat,
    required this.lng,
    this.speed,
    this.heading,
    this.ignition,
    required this.ts,
  });

  factory LiveVehiclePosition.fromJson(Map<String, dynamic> json) =>
      LiveVehiclePosition(
        id: json['id'] as String? ?? '',
        plate: json['plate'] as String? ?? '',
        label: json['label'] as String? ?? '',
        status: json['status'] as String? ?? 'ACTIVE',
        deviceStatus: json['deviceStatus'] as String?,
        driverName: json['driverName'] as String?,
        lat: (json['lat'] as num).toDouble(),
        lng: (json['lng'] as num).toDouble(),
        speed: (json['speed'] as num?)?.toDouble(),
        heading: (json['heading'] as num?)?.toDouble(),
        ignition: json['ignition'] as bool?,
        ts: json['ts'] as String? ?? '',
      );
}

class OrganizationInfo {
  final String id;
  final String name;
  final String slug;
  final String timezone;
  final int usersCount;
  final int vehiclesCount;
  final int devicesCount;

  const OrganizationInfo({
    required this.id,
    required this.name,
    required this.slug,
    required this.timezone,
    required this.usersCount,
    required this.vehiclesCount,
    required this.devicesCount,
  });

  factory OrganizationInfo.fromJson(Map<String, dynamic> json) {
    final c = (json['_count'] as Map<String, dynamic>?) ?? const {};
    return OrganizationInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      slug: json['slug'] as String? ?? '',
      timezone: json['timezone'] as String? ?? 'UTC',
      usersCount: (c['users'] as num?)?.toInt() ?? 0,
      vehiclesCount: (c['vehicles'] as num?)?.toInt() ?? 0,
      devicesCount: (c['devices'] as num?)?.toInt() ?? 0,
    );
  }
}

class MemberItem {
  final String id;
  final String? name;
  final String email;
  final String role;
  final String? lastLoginAt;

  const MemberItem({
    required this.id,
    this.name,
    required this.email,
    required this.role,
    this.lastLoginAt,
  });

  factory MemberItem.fromJson(Map<String, dynamic> json) => MemberItem(
        id: json['id'] as String? ?? '',
        name: json['name'] as String?,
        email: json['email'] as String? ?? '',
        role: json['role'] as String? ?? 'VIEWER',
        lastLoginAt: json['lastLoginAt'] as String?,
      );
}

class DeviceItem {
  final String id;
  final String imei;
  final String status;
  final String? model;
  final String protocol;
  final String? lastSeenAt;
  final VehicleRef? vehicle;

  const DeviceItem({
    required this.id,
    required this.imei,
    required this.status,
    this.model,
    required this.protocol,
    this.lastSeenAt,
    this.vehicle,
  });

  factory DeviceItem.fromJson(Map<String, dynamic> json) => DeviceItem(
        id: json['id'] as String? ?? '',
        imei: json['imei'] as String? ?? '',
        status: json['status'] as String? ?? 'UNASSIGNED',
        model: json['model'] as String?,
        protocol: json['protocol'] as String? ?? 'GT06',
        lastSeenAt: json['lastSeenAt'] as String?,
        vehicle: json['vehicle'] is Map<String, dynamic>
            ? VehicleRef.fromJson(json['vehicle'] as Map<String, dynamic>)
            : null,
      );
}
