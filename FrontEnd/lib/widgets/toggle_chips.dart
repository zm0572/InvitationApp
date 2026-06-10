import 'package:flutter/material.dart';

/// A simple segmented toggle that doesn't use animation tickers.
/// Drop-in replacement for SegmentedButton to avoid ticker errors.
class ToggleChips<T> extends StatelessWidget {
  final List<ToggleChipItem<T>> items;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool compact;

  const ToggleChips({
    super.key,
    required this.items,
    required this.selected,
    required this.onChanged,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: items.asMap().entries.map((entry) {
          final i = entry.key;
          final item = entry.value;
          final isSelected = item.value == selected;
          final isFirst = i == 0;
          final isLast = i == items.length - 1;

          return GestureDetector(
            onTap: () => onChanged(item.value),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 10 : 14,
                vertical: compact ? 6 : 8,
              ),
              decoration: BoxDecoration(
                color: isSelected ? primary : Colors.transparent,
                border: Border.all(color: isSelected ? primary : Colors.grey.shade400),
                borderRadius: BorderRadius.horizontal(
                  left: isFirst ? const Radius.circular(20) : Radius.zero,
                  right: isLast ? const Radius.circular(20) : Radius.zero,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (item.icon != null) ...[
                    Icon(item.icon,
                        size: compact ? 14 : 16,
                        color: isSelected ? Colors.white : Colors.grey.shade700),
                    const SizedBox(width: 4),
                  ],
                  Text(
                    item.label,
                    style: TextStyle(
                      fontSize: compact ? 12 : 13,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? Colors.white : Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class ToggleChipItem<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ToggleChipItem({required this.value, required this.label, this.icon});
}
