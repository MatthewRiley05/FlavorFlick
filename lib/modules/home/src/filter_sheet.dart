import 'package:flavor_flick/models/bookmark_filter.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flutter/material.dart';

Future<BookmarkFilter?> showBookmarkFilterSheet(
  BuildContext context, {
  required BookmarkFilter current,
}) {
  return showModalBottomSheet<BookmarkFilter>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _FilterSheet(initial: current),
  );
}

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.initial});

  final BookmarkFilter initial;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  static const _distanceOptions = <(String, double?)>[
    ('Any', null),
    ('500 m', 500),
    ('1 km', 1000),
    ('2 km', 2000),
    ('5 km', 5000),
  ];

  late double? _maxDistanceMeters;
  late String? _price;
  late String? _tag;
  late bool _shuffle;

  late final List<String> _availablePrices;
  late final List<String> _availableTags;

  @override
  void initState() {
    super.initState();
    _maxDistanceMeters = widget.initial.maxDistanceMeters;
    _price = widget.initial.price;
    _tag = widget.initial.tag;
    _shuffle = widget.initial.shuffle;

    final cached = BookmarkCache.load();
    _availablePrices = cached
        .map((b) => b.price)
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    _availableTags = cached.expand((b) => b.tags).toSet().toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final textTheme = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Filter & Sort',
              style: textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
            Text('Max Distance', style: textTheme.titleSmall),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _distanceOptions.map((opt) {
                final (label, meters) = opt;
                return ChoiceChip(
                  label: Text(label),
                  selected: _maxDistanceMeters == meters,
                  onSelected: (_) =>
                      setState(() => _maxDistanceMeters = meters),
                );
              }).toList(),
            ),
            if (_availablePrices.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Price Range', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availablePrices.map((p) {
                  return ChoiceChip(
                    label: Text(p),
                    selected: _price == p,
                    onSelected: (selected) =>
                        setState(() => _price = selected ? p : null),
                  );
                }).toList(),
              ),
            ],
            if (_availableTags.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('Cuisine & Tags', style: textTheme.titleSmall),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _availableTags.map((t) {
                  return ChoiceChip(
                    label: Text(t),
                    selected: _tag == t,
                    onSelected: (selected) =>
                        setState(() => _tag = selected ? t : null),
                  );
                }).toList(),
              ),
            ],
            const SizedBox(height: 12),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Shuffle deck'),
              subtitle: const Text('Randomize order instead of nearest first'),
              value: _shuffle,
              onChanged: (v) => setState(() => _shuffle = v),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(const BookmarkFilter());
                  },
                  child: const Text('Clear all'),
                ),
                const Spacer(),
                FilledButton(
                  onPressed: () {
                    Navigator.of(context).pop(
                      BookmarkFilter(
                        maxDistanceMeters: _maxDistanceMeters,
                        price: _price,
                        tag: _tag,
                        shuffle: _shuffle,
                      ),
                    );
                  },
                  child: const Text('Apply'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
