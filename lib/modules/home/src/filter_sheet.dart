import 'package:flavor_flick/models/bookmark_filter.dart';
import 'package:flavor_flick/services/bookmark_cache.dart';
import 'package:flavor_flick/services/haptics.dart';
import 'package:flutter/material.dart';

Future<BookmarkFilter?> showBookmarkFilterSheet(
  BuildContext context, {
  required BookmarkFilter current,
}) {
  return showModalBottomSheet<BookmarkFilter>(
    context: context,
    showDragHandle: true,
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
  ];

  late double? _maxDistanceMeters;
  late String? _tag;
  late bool _shuffle;
  late final List<String> _availableTags;

  @override
  void initState() {
    super.initState();
    _maxDistanceMeters = widget.initial.maxDistanceMeters;
    _tag = widget.initial.tag;
    _shuffle = widget.initial.shuffle;
    _availableTags =
        BookmarkCache.load().expand((b) => b.tags).toSet().toList()..sort();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                'Filter',
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    Navigator.of(context).pop(const BookmarkFilter()),
                child: const Text('Reset'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'Distance',
            style: textTheme.labelLarge?.copyWith(color: colors.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          SegmentedButton<double?>(
            showSelectedIcon: false,
            segments: _distanceOptions
                .map(
                  (opt) => ButtonSegment<double?>(
                    value: opt.$2,
                    label: Text(opt.$1),
                  ),
                )
                .toList(),
            selected: {_maxDistanceMeters},
            onSelectionChanged: (selection) {
              AppHaptics.tick();
              setState(() => _maxDistanceMeters = selection.first);
            },
          ),
          if (_availableTags.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text(
              'Cuisine',
              style: textTheme.labelLarge?.copyWith(
                color: colors.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _availableTags.map((t) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(t),
                      selected: _tag == t,
                      onSelected: (selected) {
                        AppHaptics.tick();
                        setState(() => _tag = selected ? t : null);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Shuffle order'),
            value: _shuffle,
            onChanged: (v) {
              AppHaptics.tick();
              setState(() => _shuffle = v);
            },
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              AppHaptics.impact();
              Navigator.of(context).pop(
                BookmarkFilter(
                  maxDistanceMeters: _maxDistanceMeters,
                  tag: _tag,
                  shuffle: _shuffle,
                ),
              );
            },
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }
}
