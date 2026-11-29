// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// The admin console shell.
///
/// Two planes, two pages: the definition plane and the governance plane. The
/// console deliberately does not host the desk's operational pages; a
/// definition edit and a ticket triage are different jobs done by different
/// people, and one app that does both invites the wrong person into the wrong
/// record.
library;

import 'package:flutter/material.dart';

import 'app_context.dart';
import 'screens/catalog_page.dart';
import 'screens/governance_page.dart';
import 'theme.dart';

import 'package:sentin8/sentin8.dart' show NavItem;

class AdminShell extends StatefulWidget {
  const AdminShell({super.key});

  @override
  State<AdminShell> createState() => _AdminShellState();
}

class _AdminShellState extends State<AdminShell> {
  String _route = 'catalog';

  @override
  Widget build(BuildContext context) {
    final ctx = AdminScope.of(context);
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            width: 248,
            decoration: const BoxDecoration(
              color: Sentin8Colors.surface,
              border: Border(right: BorderSide(color: Sentin8Colors.border)),
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(Sentin8Spacing.lg),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: serv8Accent,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          alignment: Alignment.center,
                          child: const Text('S8',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              )),
                        ),
                        const SizedBox(width: Sentin8Spacing.sm),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Serv8:Admin',
                                  style: Sentin8Text.bodyMedium
                                      .copyWith(fontWeight: FontWeight.w700)),
                              Text(
                                ctx.runtime.displayName,
                                overflow: TextOverflow.ellipsis,
                                style: Sentin8Text.labelSmall.copyWith(
                                  color: Sentin8Colors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Sentin8Colors.border),
                  Expanded(
                    child: ListView(
                      padding:
                          const EdgeInsets.symmetric(vertical: Sentin8Spacing.sm),
                      children: [
                        NavItem(
                          icon: Icons.category_outlined,
                          label: 'Catalogue',
                          route: 'catalog',
                          current: _route,
                          onTap: (r) => setState(() => _route = r),
                        ),
                        NavItem(
                          icon: Icons.policy_outlined,
                          label: 'Governance',
                          route: 'governance',
                          current: _route,
                          onTap: (r) => setState(() => _route = r),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: Container(
              color: Sentin8Colors.background,
              child: SafeArea(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Sentin8Spacing.xl),
                  child: KeyedSubtree(
                    key: ValueKey(_route),
                    child: _route == 'catalog'
                        ? const CatalogPage()
                        : const GovernancePage(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        height: 44,
        decoration: const BoxDecoration(
          color: Sentin8Colors.surface,
          border: Border(top: BorderSide(color: Sentin8Colors.border)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: Sentin8Spacing.lg),
        child: Row(
          children: [
            Text(
              ctx.user?.email ?? '',
              style: Sentin8Text.labelSmall
                  .copyWith(color: Sentin8Colors.textSecondary),
            ),
            const Spacer(),
            TextButton.icon(
              onPressed: ctx.signOut,
              icon: const Icon(Icons.logout, size: 16),
              label: const Text('Sign out'),
            ),
          ],
        ),
      ),
    );
  }
}
