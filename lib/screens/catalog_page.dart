// SPDX-FileCopyrightText: Copyright Logically Magic Inc. <hello@logicallymagic.com>
// SPDX-FileCopyrightText: Copyright Hamid Jahanzad <Hamid@Jahanzad.com>
// SPDX-License-Identifier: Apache-2.0

/// The catalogue and its commitments.
///
/// A service-level target lives on the timing plane and is replaced wholesale:
/// a half-written target set is a contract with a hole in it. This page edits
/// the item register and shows the target/calendar shape a commitment resolves
/// against.
library;

import 'package:flutter/material.dart';

import '../admin_client.dart';
import '../app_context.dart';
import '../models.dart';
import '../theme.dart';
import '../widgets/states.dart';

class CatalogPage extends StatefulWidget {
  const CatalogPage({super.key});

  @override
  State<CatalogPage> createState() => _CatalogPageState();
}

class _CatalogPageState extends State<CatalogPage> {
  late Future<List<CatalogItem>> _items;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _reload();
  }

  void _reload() {
    _items = AdminScope.of(context).client!.listItems();
  }

  Future<void> _create() async {
    final input = await showDialog<_NewItem>(
      context: context,
      builder: (_) => const _NewItemDialog(),
    );
    if (input == null || !mounted) return;
    final client = AdminScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await client.createItem(
        code: input.code,
        name: input.name,
        ownerGroup: input.ownerGroup,
      );
      messenger.showSnackBar(const SnackBar(content: Text('Item created.')));
      setState(_reload);
    } on AdminApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Create failed: ${e.operatorMessage}')),
      );
    }
  }

  Future<void> _retire(CatalogItem item) async {
    final client = AdminScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await client.retireItem(item.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${item.code} retired.')),
      );
      setState(_reload);
    } on AdminApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Retire refused: ${e.operatorMessage}')),
      );
    }
  }

  /// One step along `pipeline → live → retired`.
  ///
  /// The service owns the transition table and refuses an illegal move, so the
  /// console never re-derives the ladder - it asks for the next step and
  /// reports the refusal verbatim.
  Future<void> _advance(CatalogItem item) async {
    final client = AdminScope.of(context).client!;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await client.advanceLifecycle(item.id);
      messenger.showSnackBar(
        SnackBar(content: Text('${item.code} advanced.')),
      );
      setState(_reload);
    } on AdminApiException catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Advance refused: ${e.operatorMessage}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PageHeader(
          title: 'Service catalogue',
          subtitle: 'The definition plane: items, their lifecycle, and the '
              'commitments that resolve against them.',
          action: FilledButton.icon(
            onPressed: _create,
            icon: const Icon(Icons.add, size: 16),
            label: const Text('New item'),
          ),
        ),
        AsyncView<List<CatalogItem>>(
          future: _items,
          onRetry: () => setState(_reload),
          isEmpty: (i) => i.isEmpty,
          emptyHint: 'No catalogue items yet.',
          builder: (context, items) => Panel(
            title: 'Items (${items.length})',
            child: Column(
              children: [
                for (final i in items)
                  _ItemRow(
                    item: i,
                    onAdvance: () => _advance(i),
                    onRetire: () => _retire(i),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: Sentin8Spacing.lg),
        const Panel(
          title: 'The definition a ticket resolves against',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              KeyValue('Lifecycle', 'live · pipeline · retired'),
              KeyValue('Targets', 'metric (tto/ttr) × type × priority → value'),
              KeyValue('Escalation', 'ordinal · offset · criteria · actions'),
              KeyValue('Calendar', 'segments per weekday + holidays + tz'),
              SizedBox(height: Sentin8Spacing.sm),
              Text(
                'A target varies by priority and request type, so it is a plane '
                'and not a pair of columns on the commitment (OSS research item '
                '2). The desk never edits these; it resolves them.',
                style: Sentin8Text.labelSmall,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({
    required this.item,
    required this.onAdvance,
    required this.onRetire,
  });
  final CatalogItem item;
  final VoidCallback onAdvance;
  final VoidCallback onRetire;

  @override
  Widget build(BuildContext context) {
    final retired = item.lifecycle == 'retired';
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
                    Text(item.code,
                        style: Sentin8Text.labelSmall.copyWith(
                          fontFamily: 'monospace',
                          color: Sentin8Colors.textSecondary,
                        )),
                    const SizedBox(width: Sentin8Spacing.sm),
                    Text(item.name, style: Sentin8Text.bodyMedium),
                  ],
                ),
                Text(
                  item.ownerGroup == null
                      ? 'no owner group'
                      : 'owned by ${item.ownerGroup}',
                  style: Sentin8Text.labelSmall
                      .copyWith(color: Sentin8Colors.textSecondary),
                ),
              ],
            ),
          ),
          StateChip(item.lifecycle),
          const SizedBox(width: Sentin8Spacing.sm),
          if (!retired)
            TextButton(onPressed: onAdvance, child: const Text('Publish')),
          if (!retired)
            TextButton(onPressed: onRetire, child: const Text('Retire')),
        ],
      ),
    );
  }
}

class _NewItem {
  const _NewItem({required this.code, required this.name, this.ownerGroup});
  final String code;
  final String name;
  final String? ownerGroup;
}

class _NewItemDialog extends StatefulWidget {
  const _NewItemDialog();

  @override
  State<_NewItemDialog> createState() => _NewItemDialogState();
}

class _NewItemDialogState extends State<_NewItemDialog> {
  final _code = TextEditingController();
  final _name = TextEditingController();
  final _owner = TextEditingController();

  @override
  void dispose() {
    _code.dispose();
    _name.dispose();
    _owner.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New catalogue item'),
      content: SizedBox(
        width: 460,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _code,
              decoration: const InputDecoration(
                labelText: 'Code',
                helperText: 'A stable, human-readable identifier.',
              ),
            ),
            const SizedBox(height: Sentin8Spacing.md),
            TextField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            const SizedBox(height: Sentin8Spacing.md),
            TextField(
              controller: _owner,
              decoration:
                  const InputDecoration(labelText: 'Owner group (optional)'),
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
            if (_code.text.trim().isEmpty || _name.text.trim().isEmpty) return;
            Navigator.of(context).pop(_NewItem(
              code: _code.text.trim(),
              name: _name.text.trim(),
              ownerGroup:
                  _owner.text.trim().isEmpty ? null : _owner.text.trim(),
            ));
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}
