// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

// Serv8:Admin smoke test.
//
// The admin console bootstraps through `fetchRuntimeContext`, which has no
// network under the harness, so `AdminApp` renders its fail-closed scaffold.
//
// The client tests prove the governance contracts the console relies on: a
// promotion is a single POST to the promote route (the service owns the rung
// arithmetic), a target set is replaced wholesale, and a binding cannot be
// promoted past `execute_auto` in the UI's own ladder model.

import 'package:flutter_test/flutter_test.dart';

import 'package:serv8_admin/admin_client.dart';
import 'package:serv8_admin/app.dart';
import 'package:serv8_admin/bff_transport.dart';
import 'package:serv8_admin/models.dart';

/// A transport that records requests and answers from a lookup table.
class _FakeTransport {
  final List<String> calls = [];
  final Map<String, BffResult> answers;

  _FakeTransport(this.answers);

  BffTransport call({
    required String bffBaseUrl,
    required String serviceName,
    String? csrfToken,
    String? correlationId,
  }) =>
      _FakeClient(this, serviceName);
}

class _FakeClient implements BffTransport {
  _FakeClient(this._owner, this._service);

  final _FakeTransport _owner;
  final String _service;

  @override
  Future<BffResult> get(String path, {Map<String, String>? query}) async {
    _owner.calls.add('GET /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> post(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('POST /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> put(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('PUT /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> delete(String path) async {
    _owner.calls.add('DELETE /proxy/$_service$path');
    return _answer(path);
  }

  @override
  Future<BffResult> patch(String path, {Map<String, dynamic>? body}) async {
    _owner.calls.add('PATCH /proxy/$_service$path');
    return _answer(path);
  }

  BffResult _answer(String path) =>
      _owner.answers[path] ?? const BffResult(200, <dynamic>[]);
}

void main() {
  testWidgets('AdminApp fails closed when the host is not an instance', (
    tester,
  ) async {
    await tester.pumpWidget(const AdminApp());
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.textContaining('not an enrolled'), findsOneWidget);
  });

  test('a promotion is one POST to the promote route', () async {
    final fake = _FakeTransport({
      '/v1/bindings/b1/promote': const BffResult(200, {'state': 'enabled'}),
    });
    final client = AdminClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    await client.promoteBinding('b1');
    expect(fake.calls.single, 'POST /proxy/agent/v1/bindings/b1/promote');
  });

  test('a target set is replaced wholesale, never patched', () async {
    final fake = _FakeTransport({
      '/v1/service-levels/sl1/targets': const BffResult(200, {}),
    });
    final client = AdminClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    await client.replaceTargets('sl1', const [
      ServiceTarget(
        metric: 'tto',
        priority: 1,
        requestType: 'incident',
        unit: 'minutes',
        value: 15,
      ),
      ServiceTarget(
        metric: 'ttr',
        priority: 1,
        requestType: 'incident',
        unit: 'hours',
        value: 4,
      ),
    ]);
    expect(fake.calls.single, 'PUT /proxy/catalog/v1/service-levels/sl1/targets');
  });

  test('the autonomy ladder models one-rung steps and its ceiling', () {
    Binding at(String autonomy) => Binding.fromJson({
          'id': 'x',
          'process_code': 'ISRM',
          'agent_name': 'triage',
          'autonomy': autonomy,
          'state': 'enabled',
          'gated_risk_classes': [],
        });

    expect(at('shadow').canPromote, isTrue);
    expect(at('shadow').canDemote, isFalse);
    expect(at('execute_gated').canPromote, isTrue);
    expect(at('execute_auto').canPromote, isFalse);
    expect(at('execute_auto').canDemote, isTrue);
  });

  test('coverage decodes the owned/unowned counts', () async {
    final fake = _FakeTransport({
      '/v1/owners/coverage': const BffResult(200, {
        'owned': 13,
        'unowned': 1,
        'missing': 0,
        'without_backup': 4,
        'identity_reachable': true,
        'processes': [
          {
            'code': 'SPM',
            'name': 'Service portfolio',
            'process_id': 'p1',
            'owner_sub': 'sub-a',
            'backup_sub': null,
            'owner_named': true,
            'backup_named': false,
            'owner_missing': false,
          },
        ],
      }),
    });
    final client = AdminClient(
      bffBaseUrl: 'https://bff.example.test',
      transport: fake.call,
    );

    final cov = await client.coverage();
    expect(cov.owned, 13);
    expect(cov.unowned, 1);
    expect(cov.identityReachable, isTrue);
    expect(cov.processes.single.code, 'SPM');
  });
}
