// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// Process ownership and the agent-autonomy ladder.
///
/// This is the governance plane, and the console shows the two guarantees it
/// enforces: every process has a named human owner, and a promotion moves one
/// rung. The buttons reflect the ladder so an operator cannot ask for a step
/// the service would refuse (`serv8-agent` DESIGN §3).
library;

import 'package:flutter/material.dart';

import '../admin_client.dart';
import '../app_context.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/states.dart';

class GovernancePage extends StatefulWidget {
  const GovernancePage({super.key});

  @override
  State<GovernancePage> createState() => _GovernancePageState();
}

class _GovernancePageState extends State<GovernancePage> {
  late Future<List<Process>> _processes;
  late Future<CoverageReport> _coverage;
  late Future<List<Binding>> _bindings;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reload();
  }

  void _reload() {
    final client = AdminScope.of(context).client!;
    _processes = client.listProcesses();
    _coverage = client.coverage();
    _bindings = client.listBindings();
  }

  Future<void> _setOwner(Process p) async {
    final input = await showDialog<_OwnerInput>(
      context: context,
      builder: (_) => _OwnerDialog(process: p),
    );
    if (input == null || !mounted) return;
    final client = AdminScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await client.setOwner(p.id,
          ownerSub: input.ownerSub, backupSub: input.backupSub);
      messenger.showSnackBar(SnackBar(content: Text('${p.code} owner set.')));
      setState(_reload);
    } on AdminApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Refused: ${e.operatorMessage}')),
      );
    }
  }

  Future<void> _move(Binding b, String verb) async {
    final client = AdminScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      switch (verb) {
        case 'promote':
          await client.promoteBinding(b.id);
        case 'demote':
          await client.demoteBinding(b.id);
        case 'suspend':
          await client.suspendBinding(b.id);
      }
      messenger.showSnackBar(
        SnackBar(content: Text('${b.agentName}: $verb applied.')),
      );
      setState(_reload);
    } on AdminApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('$verb refused: ${e.operatorMessage}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Governance',
          subtitle: 'A named owner for every process; autonomy earned one rung '
              'at a time.',
          action: IconButton(
            onPressed: () => setState(_reload),
            icon: const Icon(Icons.refresh),
            tooltip: 'Reload',
          ),
        ),
        AsyncView<CoverageReport>(
          future: _coverage,
          onRetry: () => setState(_reload),
          loadingLabel: 'Checking coverage',
          builder: (context, cov) => Row(
            children: [
              Expanded(
                child: MetricTile(
                  label: 'Processes owned',
                  value: '${cov.owned}',
                  caption: cov.unowned == 0
                      ? 'every process has an owner'
                      : '${cov.unowned} unowned',
                  color: cov.unowned == 0
                      ? Sentin8Colors.success
                      : Sentin8Colors.error,
                  icon: Icons.person_outline,
                ),
              ),
              const SizedBox(width: Sentin8Spacing.md),
              Expanded(
                child: MetricTile(
                  label: 'Owners resolvable',
                  value: cov.identityReachable ? 'yes' : 'no',
                  caption: 'an owner must resolve in Auth',
                  color: cov.identityReachable
                      ? Sentin8Colors.success
                      : Sentin8Colors.error,
                  icon: Icons.verified_user_outlined,
                ),
              ),
              const SizedBox(width: Sentin8Spacing.md),
              Expanded(
                child: MetricTile(
                  label: 'Without backup',
                  value: '${cov.withoutBackup}',
                  caption: 'a single point of accountability',
                  color: cov.withoutBackup == 0
                      ? Sentin8Colors.textSecondary
                      : Sentin8Colors.warning,
                  icon: Icons.people_outline,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: Sentin8Spacing.lg),
        AsyncView<List<Process>>(
          future: _processes,
          onRetry: () => setState(_reload),
          isEmpty: (p) => p.isEmpty,
          emptyHint: 'No processes seeded.',
          builder: (context, processes) => Panel(
            title: 'Process owners (${processes.length})',
            child: Column(
              children: [
                for (final p in processes)
                  _ProcessRow(process: p, onSetOwner: () => _setOwner(p)),
              ],
            ),
          ),
        ),
        const SizedBox(height: Sentin8Spacing.lg),
        AsyncView<List<Binding>>(
          future: _bindings,
          onRetry: () => setState(_reload),
          isEmpty: (b) => b.isEmpty,
          emptyHint: 'No agent bindings. A binding starts at shadow.',
          builder: (context, bindings) => Panel(
            title: 'Agent bindings (${bindings.length})',
            child: Column(
              children: [
                for (final b in bindings)
                  _BindingRow(binding: b, onMove: (v) => _move(b, v)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _ProcessRow extends StatelessWidget {
  const _ProcessRow({required this.process, required this.onSetOwner});
  final Process process;
  final VoidCallback onSetOwner;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Sentin8Colors.border)),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 64,
            child: Text(process.code,
                style: Sentin8Text.labelSmall.copyWith(
                  fontFamily: 'monospace',
                  fontWeight: FontWeight.w700,
                )),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(process.name, style: Sentin8Text.bodyMedium),
                Text(
                  process.owned
                      ? 'owner ${process.ownerSub}'
                      '${process.backupSub == null ? '' : ' · backup ${process.backupSub}'}'
                      : 'no owner — agent bindings are refused',
                  style: Sentin8Text.labelSmall.copyWith(
                    color: process.owned
                        ? Sentin8Colors.textSecondary
                        : Sentin8Colors.error,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onSetOwner,
            child: Text(process.owned ? 'Change owner' : 'Assign owner'),
          ),
        ],
      ),
    );
  }
}

class _BindingRow extends StatelessWidget {
  const _BindingRow({required this.binding, required this.onMove});
  final Binding binding;
  final ValueChanged<String> onMove;

  @override
  Widget build(BuildContext context) {
    final suspended = binding.state == 'suspended';
    return Container(
      padding: const EdgeInsets.symmetric(vertical: Sentin8Spacing.sm),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Sentin8Colors.border)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(binding.agentName,
                        style: Sentin8Text.bodyMedium
                            .copyWith(fontWeight: FontWeight.w600)),
                    const SizedBox(width: Sentin8Spacing.sm),
                    Text('on ${binding.processCode}',
                        style: Sentin8Text.labelSmall
                            .copyWith(color: Sentin8Colors.textSecondary)),
                  ],
                ),
                const SizedBox(height: 4),
                _Ladder(current: binding.autonomy),
                const SizedBox(height: 4),
                Text(
                  '${binding.gatedRiskClasses.isEmpty ? 'no gated classes' : 'gated: ${binding.gatedRiskClasses.join(', ')}'}'
                  '${binding.confidenceThresholdBp == null ? '' : ' · confidence ≥ ${binding.confidenceThresholdBp}bp'}',
                  style: Sentin8Text.labelSmall
                      .copyWith(color: Sentin8Colors.textSecondary),
                ),
              ],
            ),
          ),
          StateChip(binding.state),
          const SizedBox(width: Sentin8Spacing.sm),
          if (!suspended) ...[
            if (binding.canPromote)
              TextButton(
                onPressed: () => onMove('promote'),
                child: const Text('Promote'),
              ),
            if (binding.canDemote)
              TextButton(
                onPressed: () => onMove('demote'),
                child: const Text('Demote'),
              ),
            TextButton(
              onPressed: () => onMove('suspend'),
              child: const Text('Suspend'),
            ),
          ],
        ],
      ),
    );
  }
}

/// The four-rung autonomy ladder rendered as pips.
class _Ladder extends StatelessWidget {
  const _Ladder({required this.current});
  final String current;

  @override
  Widget build(BuildContext context) {
    final rung = Binding.ladder.indexOf(current);
    return Row(
      children: [
        for (var i = 0; i < Binding.ladder.length; i++) ...[
          Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(right: 4),
            decoration: BoxDecoration(
              color: i <= rung
                  ? (i == rung ? serv8Accent : Sentin8Colors.success)
                  : Sentin8Colors.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          if (i == rung)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(humanise(current),
                  style: Sentin8Text.labelSmall.copyWith(
                    color: serv8Accent,
                    fontWeight: FontWeight.w600,
                  )),
            ),
        ],
      ],
    );
  }
}

class _OwnerInput {
  const _OwnerInput({required this.ownerSub, this.backupSub});
  final String ownerSub;
  final String? backupSub;
}

class _OwnerDialog extends StatefulWidget {
  const _OwnerDialog({required this.process});
  final Process process;

  @override
  State<_OwnerDialog> createState() => _OwnerDialogState();
}

class _OwnerDialogState extends State<_OwnerDialog> {
  late final _owner = TextEditingController(text: widget.process.ownerSub ?? '');
  late final _backup =
      TextEditingController(text: widget.process.backupSub ?? '');

  @override
  void dispose() {
    _owner.dispose();
    _backup.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Owner for ${widget.process.code}'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _owner,
              decoration: const InputDecoration(
                labelText: 'Owner subject',
                helperText: 'A human identity that resolves in Auth.',
              ),
            ),
            const SizedBox(height: Sentin8Spacing.md),
            TextField(
              controller: _backup,
              decoration:
                  const InputDecoration(labelText: 'Backup subject (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_owner.text.trim().isEmpty) return;
            Navigator.of(context).pop(_OwnerInput(
              ownerSub: _owner.text.trim(),
              backupSub:
                  _backup.text.trim().isEmpty ? null : _backup.text.trim(),
            ));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
