// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Serv8:Admin's typed BFF client.
///
/// The admin console is the only app that writes the definition and governance
/// planes. Every mutation here is a definition change, and the console never
/// shortcuts a governance rule: promotion is one rung at a time and it is the
/// service that enforces the ladder, not this client.
library;

import 'bff_transport.dart';
import 'models.dart';

/// The services the admin console reads and writes.
class AdminClient {
  AdminClient({
    required String bffBaseUrl,
    String? csrfToken,
    String? correlationId,
    TransportFactory? transport,
  })  : _bffBaseUrl = bffBaseUrl,
        _csrf = csrfToken,
        _correlationId = correlationId,
        _transport = transport ?? defaultTransport;

  final String _bffBaseUrl;
  final String? _csrf;
  final String? _correlationId;
  final TransportFactory _transport;

  BffTransport _svc(String name) => _transport(
        bffBaseUrl: _bffBaseUrl,
        serviceName: name,
        csrfToken: _csrf,
        correlationId: _correlationId,
      );

  // ── catalog ──────────────────────────────────────────────────────────────

  /// `GET /v1/items`
  Future<List<CatalogItem>> listItems({String? state}) async {
    final r = await _svc('catalog').get('/v1/items', query: {
      if (state != null) 'state': state,
    });
    return _list(r, CatalogItem.fromJson);
  }

  /// `POST /v1/items`
  Future<CatalogItem> createItem({
    required String code,
    required String name,
    String? description,
    String? ownerGroup,
  }) async {
    final r = await _svc('catalog').post('/v1/items', body: {
      'code': code,
      'name': name,
      if (description != null) 'description': description,
      if (ownerGroup != null) 'owner_group': ownerGroup,
    });
    return CatalogItem.fromJson(_one(r));
  }

  /// `POST /v1/items/{id}/lifecycle` - one step along `pipeline → live →
  /// retired`. The service owns the transition table; the console only asks
  /// for the next step, so an illegal move is the service's refusal to report.
  Future<void> advanceLifecycle(String id) async {
    final r = await _svc('catalog').post('/v1/items/$id/lifecycle');
    _ensureOk(r);
  }

  /// `POST /v1/items/{id}/retire`
  Future<void> retireItem(String id) async {
    final r = await _svc('catalog').post('/v1/items/$id/retire');
    _ensureOk(r);
  }

  /// `GET /v1/service-levels/{id}/targets`
  Future<List<ServiceTarget>> getTargets(String serviceLevelId) async {
    final r = await _svc('catalog').get('/v1/service-levels/$serviceLevelId/targets');
    return _list(r, ServiceTarget.fromJson);
  }

  /// `PUT /v1/service-levels/{id}/targets` - replaces the whole set, because a
  /// partial write to a timing plane is a contract nobody can reason about.
  Future<void> replaceTargets(
    String serviceLevelId,
    List<ServiceTarget> targets,
  ) async {
    final r = await _svc('catalog').put(
      '/v1/service-levels/$serviceLevelId/targets',
      body: {
        'targets': [
          for (final t in targets)
            {
              'metric': t.metric,
              'priority': t.priority,
              'request_type': t.requestType,
              'unit': t.unit,
              'value': t.value.round(),
            },
        ],
      },
    );
    _ensureOk(r);
  }

  /// `GET /v1/service-levels/{id}/calendar`
  Future<CalendarDoc> getCalendar(String serviceLevelId) async {
    final r = await _svc('catalog').get('/v1/service-levels/$serviceLevelId/calendar');
    return CalendarDoc.fromJson(_one(r));
  }

  // ── agent ────────────────────────────────────────────────────────────────

  /// `GET /v1/processes`
  Future<List<Process>> listProcesses() async {
    final r = await _svc('agent').get('/v1/processes');
    return _list(r, Process.fromJson);
  }

  /// `PUT /v1/processes/{id}/owner` - an owner must be a human subject; a
  /// machine owner is refused at enrollment, not here.
  Future<void> setOwner(
    String processId, {
    required String ownerSub,
    String? backupSub,
  }) async {
    final r = await _svc('agent').put('/v1/processes/$processId/owner', body: {
      'owner_sub': ownerSub,
      if (backupSub != null) 'backup_sub': backupSub,
    });
    _ensureOk(r);
  }

  /// `GET /v1/owners/coverage`
  Future<CoverageReport> coverage() async {
    final r = await _svc('agent').get('/v1/owners/coverage');
    return CoverageReport.fromJson(_one(r));
  }

  /// `GET /v1/bindings`
  Future<List<Binding>> listBindings() async {
    final r = await _svc('agent').get('/v1/bindings');
    return _list(r, Binding.fromJson);
  }

  /// `POST /v1/bindings` - a new binding starts at `shadow`; the autonomy on
  /// the request is the floor, not a grant.
  Future<Binding> createBinding({
    required String processCode,
    required String agentName,
    int? confidenceThresholdBp,
    String? spendThreshold,
    List<String> gatedRiskClasses = const [],
  }) async {
    final r = await _svc('agent').post('/v1/bindings', body: {
      'process_code': processCode,
      'agent_name': agentName,
      if (confidenceThresholdBp != null)
        'confidence_threshold_bp': confidenceThresholdBp,
      if (spendThreshold != null) 'spend_threshold': spendThreshold,
      'gated_risk_classes': gatedRiskClasses,
    });
    return Binding.fromJson(_one(r));
  }

  /// `POST /v1/bindings/{id}/promote` - one rung, owner's decision.
  Future<void> promoteBinding(String id) async {
    final r = await _svc('agent').post('/v1/bindings/$id/promote');
    _ensureOk(r);
  }

  /// `POST /v1/bindings/{id}/demote` - any number of rungs down, immediate.
  Future<void> demoteBinding(String id) async {
    final r = await _svc('agent').post('/v1/bindings/$id/demote');
    _ensureOk(r);
  }

  /// `POST /v1/bindings/{id}/suspend` - blocks every write until reinstated.
  Future<void> suspendBinding(String id) async {
    final r = await _svc('agent').post('/v1/bindings/$id/suspend');
    _ensureOk(r);
  }
}

void _ensureOk(BffResult r) {
  if (r.ok) return;
  final body = r.body;
  final message =
      body is Map ? (body['message'] ?? body['error'] ?? '$body') : '$body';
  throw AdminApiException('$message', r.status);
}

List<T> _list<T>(BffResult r, T Function(Map<String, dynamic>) build) {
  _ensureOk(r);
  final body = r.body;
  final raw = body is List
      ? body
      : body is Map
          ? (body['items'] ?? body['rows'] ?? body['data'])
          : null;
  if (raw is! List) return const [];
  return raw.whereType<Map<String, dynamic>>().map(build).toList();
}

Map<String, dynamic> _one(BffResult r) {
  _ensureOk(r);
  final body = r.body;
  if (body is Map<String, dynamic>) {
    final inner = body['data'];
    if (inner is Map<String, dynamic>) return inner;
    return body;
  }
  throw AdminApiException('expected one object, got ${body.runtimeType}', r.status);
}

/// A refused or failed call.
class AdminApiException implements Exception {
  final String message;
  final int status;

  const AdminApiException(this.message, this.status);

  bool get isForbidden => status == 403;
  bool get isNotFound => status == 404;

  String get operatorMessage => isForbidden
      ? 'You do not have the admin scope for this. Only an environment '
          'administrator can change definitions.'
      : message;

  @override
  String toString() => 'AdminApiException($status): $message';
}
