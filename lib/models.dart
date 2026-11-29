// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Wire models for Serv8:Admin.
///
/// The admin console owns the definition plane (catalogue, targets, calendars)
/// and the governance plane (processes, owners, agent bindings). It is where an
/// operator sets the rules; it never works a ticket. Every write here is a
/// definition change, and a definition change is exactly the kind of edit the
/// desk must see reflected through the definition services rather than through
/// a cached copy.
library;

int? _int(dynamic v) =>
    v is num ? v.toInt() : (v is String ? int.tryParse(v) : null);
double? _num(dynamic v) => v is num ? v.toDouble() : null;
bool _bool(dynamic v) => v == true;
String _str(dynamic v) => v == null ? '' : v.toString();
List<String> _strs(dynamic v) =>
    v is List ? v.map((e) => e.toString()).toList() : const [];

// ---------------------------------------------------------------------------
// catalog (serv8-catalog)
// ---------------------------------------------------------------------------

/// A catalogue item.
class CatalogItem {
  final String id;
  final String code;
  final String name;
  final String lifecycle;
  final String? ownerGroup;
  final String? parentId;

  const CatalogItem({
    required this.id,
    required this.code,
    required this.name,
    required this.lifecycle,
    required this.ownerGroup,
    required this.parentId,
  });

  factory CatalogItem.fromJson(Map<String, dynamic> j) => CatalogItem(
        id: _str(j['id']),
        code: _str(j['code']),
        name: _str(j['name']),
        lifecycle: _str(j['lifecycle']),
        ownerGroup: j['owner_group'] as String?,
        parentId: j['parent_id'] as String?,
      );
}

/// A service-level target: one metric, request type and priority.
class ServiceTarget {
  final String metric; // tto | ttr
  final int priority;
  final String requestType; // incident | service_request
  final String unit; // hours | minutes
  final double value;

  const ServiceTarget({
    required this.metric,
    required this.priority,
    required this.requestType,
    required this.unit,
    required this.value,
  });

  factory ServiceTarget.fromJson(Map<String, dynamic> j) => ServiceTarget(
        metric: _str(j['metric']),
        priority: _int(j['priority']) ?? 0,
        requestType: _str(j['request_type']),
        unit: _str(j['unit']),
        value: _num(j['value']) ?? 0,
      );
}

/// A calendar segment: a window on a weekday.
class CalendarSegment {
  final int dayOfWeek;
  final String beginsAt;
  final String endsAt;

  const CalendarSegment({
    required this.dayOfWeek,
    required this.beginsAt,
    required this.endsAt,
  });

  factory CalendarSegment.fromJson(Map<String, dynamic> j) => CalendarSegment(
        dayOfWeek: _int(j['day_of_week']) ?? 0,
        beginsAt: _str(j['begins_at']),
        endsAt: _str(j['ends_at']),
      );
}

/// A holiday window.
class Holiday {
  final String name;
  final String beginsOn;
  final String? endsOn;

  const Holiday({
    required this.name,
    required this.beginsOn,
    required this.endsOn,
  });

  factory Holiday.fromJson(Map<String, dynamic> j) => Holiday(
        name: _str(j['name']),
        beginsOn: _str(j['begins_on']),
        endsOn: j['ends_on'] as String?,
      );
}

/// A calendar with its segments and holidays.
class CalendarDoc {
  final bool isDefault;
  final String name;
  final String timezone;
  final List<CalendarSegment> segments;
  final List<Holiday> holidays;

  const CalendarDoc({
    required this.isDefault,
    required this.name,
    required this.timezone,
    required this.segments,
    required this.holidays,
  });

  factory CalendarDoc.fromJson(Map<String, dynamic> j) => CalendarDoc(
        isDefault: _bool(j['is_default']),
        name: _str(j['name']),
        timezone: _str(j['timezone']),
        segments: (j['segments'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CalendarSegment.fromJson)
            .toList(),
        holidays: (j['holidays'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(Holiday.fromJson)
            .toList(),
      );
}

/// An escalation level within a commitment.
class EscalationLevel {
  final int ordinal;
  final int offsetMinutes;
  final String criteriaLogic;
  final bool isActive;
  final List<String> actions;

  const EscalationLevel({
    required this.ordinal,
    required this.offsetMinutes,
    required this.criteriaLogic,
    required this.isActive,
    required this.actions,
  });

  factory EscalationLevel.fromJson(Map<String, dynamic> j) => EscalationLevel(
        ordinal: _int(j['ordinal']) ?? 0,
        offsetMinutes: _int(j['offset_minutes']) ?? 0,
        criteriaLogic: _str(j['criteria_logic']),
        isActive: _bool(j['is_active']),
        actions: _strs(j['actions']),
      );
}

// ---------------------------------------------------------------------------
// agent (serv8-agent)
// ---------------------------------------------------------------------------

/// A FitSM process, with its owner.
class Process {
  final String id;
  final String code;
  final String name;
  final String? parentId;
  final String? ownerSub;
  final String? backupSub;

  const Process({
    required this.id,
    required this.code,
    required this.name,
    required this.parentId,
    required this.ownerSub,
    required this.backupSub,
  });

  factory Process.fromJson(Map<String, dynamic> j) => Process(
        id: _str(j['id']),
        code: _str(j['code']),
        name: _str(j['name']),
        parentId: j['parent_id'] as String?,
        ownerSub: j['owner_sub'] as String?,
        backupSub: j['backup_sub'] as String?,
      );

  bool get owned => ownerSub != null && ownerSub!.isNotEmpty;
}

/// An agent binding: who acts, on which process, at which autonomy.
class Binding {
  final String id;
  final String processCode;
  final String agentName;
  final String autonomy; // shadow | advise | execute_gated | execute_auto
  final String state; // enabled | suspended
  final int? confidenceThresholdBp;
  final String? spendThreshold;
  final List<String> gatedRiskClasses;

  const Binding({
    required this.id,
    required this.processCode,
    required this.agentName,
    required this.autonomy,
    required this.state,
    required this.confidenceThresholdBp,
    required this.spendThreshold,
    required this.gatedRiskClasses,
  });

  factory Binding.fromJson(Map<String, dynamic> j) => Binding(
        id: _str(j['id']),
        processCode: _str(j['process_code']),
        agentName: _str(j['agent_name']),
        autonomy: _str(j['autonomy']),
        state: _str(j['state']),
        confidenceThresholdBp: _int(j['confidence_threshold_bp']),
        spendThreshold: j['spend_threshold'] as String?,
        gatedRiskClasses: _strs(j['gated_risk_classes']),
      );

  /// The ladder, in order, so a promotion step is one rung (`agent` contracts).
  static const ladder = [
    'shadow',
    'advise',
    'execute_gated',
    'execute_auto',
  ];

  int get rung => ladder.indexOf(autonomy);

  bool get canPromote => rung >= 0 && rung < ladder.length - 1;
  bool get canDemote => rung > 0;
}

/// The owner-coverage report: whether every process has a resolvable owner.
class CoverageReport {
  final int owned;
  final int unowned;
  final int missing;
  final int withoutBackup;
  final bool identityReachable;
  final List<CoverageRow> processes;

  const CoverageReport({
    required this.owned,
    required this.unowned,
    required this.missing,
    required this.withoutBackup,
    required this.identityReachable,
    required this.processes,
  });

  factory CoverageReport.fromJson(Map<String, dynamic> j) => CoverageReport(
        owned: _int(j['owned']) ?? 0,
        unowned: _int(j['unowned']) ?? 0,
        missing: _int(j['missing']) ?? 0,
        withoutBackup: _int(j['without_backup']) ?? 0,
        identityReachable: _bool(j['identity_reachable']),
        processes: (j['processes'] as List<dynamic>? ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(CoverageRow.fromJson)
            .toList(),
      );
}

/// One row of the coverage report.
class CoverageRow {
  final String code;
  final String name;
  final String processId;
  final String? ownerSub;
  final String? backupSub;
  final bool ownerNamed;
  final bool backupNamed;
  final bool ownerMissing;

  const CoverageRow({
    required this.code,
    required this.name,
    required this.processId,
    required this.ownerSub,
    required this.backupSub,
    required this.ownerNamed,
    required this.backupNamed,
    required this.ownerMissing,
  });

  factory CoverageRow.fromJson(Map<String, dynamic> j) => CoverageRow(
        code: _str(j['code']),
        name: _str(j['name']),
        processId: _str(j['process_id']),
        ownerSub: j['owner_sub'] as String?,
        backupSub: j['backup_sub'] as String?,
        ownerNamed: _bool(j['owner_named']),
        backupNamed: _bool(j['backup_named']),
        ownerMissing: _bool(j['owner_missing']),
      );
}
