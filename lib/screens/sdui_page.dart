// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-FileCopyrightText: Copyright Contributors to the Serv8:Admin
// SPDX-License-Identifier: Apache-2.0

// lib/screens/sdui_page.dart - render a service's remote admin page.
//
// Every serv8 service serves its own **field-level** admin surface at
// `GET /v1/admin/ui/{page}`, plus the row source each table loads from
// (`GET /v1/admin/{resource}`). Those pages belong to the service: it declares
// its pages, its columns and its empty state, and this console is a RENDERING
// HOST. Nothing about a service's records is known here, which is why adding a
// page to a service needs no change in this app.
//
// This is deliberately separate from the hand-written screens:
//
//   * hand-written (Catalogue, Governance) - cross-record work this console
//     composes for a person: a joined view no single service can serve.
//   * SDUI (this file) - every row of one service's own resource, with the
//     columns that identify it.
//
// Neither is a second source of truth: both read through the same service and
// the same environment scope.

import 'package:flutter/material.dart';
import 'package:sentin8/sentin8.dart';

import '../app_context.dart';
import '../theme.dart';

/// The services whose admin pages this console renders.
///
/// The order is the order an operator works in: define the vocabulary, record
/// the estate, then work the process. A service absent from this list is not
/// reachable from the sidebar, so adding one is a one-line change here plus its
/// declaration in `service-registration.json`.
const List<String> sduiServices = [
  'agent',
  'catalog',
  'cmdb',
  'ticket',
  'problem',
  'change',
  'secops',
  'ops',
  'supplier',
  'csi',
  'mcp',
];

/// The pages each service declares, in sidebar order.
///
/// Mirrors the service's own `ADMIN_PAGES` declaration. The service is the
/// authority - a route named here that the service does not serve is a 404 the
/// viewer sees as a broken page, so this list is kept deliberately short and
/// named after the service's own routes.
const Map<String, List<(String, String)>> sduiPages = {
  'agent': [
    ('processes', 'Processes'),
    ('owners', 'Owners'),
    ('bindings', 'Bindings'),
    ('gates', 'Gate decisions'),
  ],
  'catalog': [
    ('items', 'Catalogue items'),
    ('commitments', 'Service levels'),
    ('calendars', 'Calendars'),
  ],
  'cmdb': [
    ('cis', 'Configuration items'),
    ('drift', 'Drift'),
    ('blast', 'Blast radius'),
  ],
  'ticket': [
    ('tickets', 'Tickets'),
    ('major-incidents', 'Major incidents'),
    ('requests', 'Requests'),
  ],
  'problem': [
    ('problems', 'Problems'),
    ('known-errors', 'Known errors'),
    ('clusters', 'Clusters'),
  ],
  'change': [
    ('changes', 'Changes'),
  ],
  'secops': [
    ('incidents', 'Security incidents'),
  ],
  'ops': [
    ('availability', 'Availability'),
    ('capacity', 'Capacity'),
    ('breach-risk', 'Breach risk'),
  ],
  'supplier': [
    ('suppliers', 'Suppliers'),
  ],
  'csi': [
    ('improvements', 'Improvements'),
  ],
  'mcp': [
    ('tools', 'Tools'),
  ],
};

/// Render one service's remote admin page.
///
/// Thin wrapper around the shared [Sentin8SduiPage]: it resolves the BFF client
/// for the service and maps a navigation request back onto this console's
/// route scheme (`{service}/{page}`).
class Serv8SduiPage extends StatelessWidget {
  /// The service leaf name, e.g. `ticket`.
  final String service;

  /// The page route the service declares, e.g. `tickets`.
  final String page;

  /// Navigation requested BY the page (a link action or a row button).
  final void Function(String route) onNavigate;

  const Serv8SduiPage({
    super.key,
    required this.service,
    required this.page,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final ctx = AdminScope.of(context);
    // A client is built per service. The BFF proxy path is the same the
    // hand-written screens use, so a page cannot reach a service port that a
    // normal screen could not.
    final bff = ctx.bffClientFor(service);

    return Sentin8SduiPage(
      key: ValueKey('$service/$page'),
      service: service,
      page: page,
      bffClient: bff,
      // The page's own links are service-relative (`policy-sets`), so scope
      // them to the service before handing them back to the shell.
      onNavigate: (route) => onNavigate('$service/$route'),
    );
  }
}

/// The empty state shown when a service's page is not in the sidebar map.
///
/// A screen that silently renders nothing reads as a broken app; this says
/// which service has no pages wired, so the gap is visible rather than guessed.
class NoSduiPage extends StatelessWidget {
  /// The route the viewer asked for.
  final String route;

  const NoSduiPage({super.key, required this.route});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(Sentin8Spacing.xl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.dashboard_customize_outlined,
                size: 32, color: Sentin8Colors.textSecondary),
            const SizedBox(height: Sentin8Spacing.sm),
            Text('No admin page at "$route"',
                style: Sentin8Text.bodyLarge
                    .copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: Sentin8Spacing.xs),
            Text(
              'This console renders the pages a service declares. If a service '
              'should have a page here, add it to that service\'s '
              'ADMIN_PAGES and to lib/screens/sdui_page.dart.',
              textAlign: TextAlign.center,
              style: Sentin8Text.bodyMedium
                  .copyWith(color: Sentin8Colors.textSecondary),
            ),
          ],
        ),
      ),
    );
  }
}
