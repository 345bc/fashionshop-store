import 'package:flutter/material.dart';
import 'package:material_symbols_icons/symbols.dart';

class ActionMenuItem {
  final String value;
  final String label;
  final IconData? icon;
  final Color? color;
  final bool isDivider;

  const ActionMenuItem({
    required this.value,
    required this.label,
    this.icon,
    this.color,
    this.isDivider = false,
  });

  factory ActionMenuItem.divider() {
    return const ActionMenuItem(value: 'divider', label: '', isDivider: true);
  }
}

class ActionMenu extends StatelessWidget {
  final List<ActionMenuItem> items;
  final ValueChanged<String> onSelected;
  final bool showIcons;
  final Widget? trigger;

  const ActionMenu({
    super.key,
    required this.items,
    required this.onSelected,
    this.showIcons = false,
    this.trigger,
  });

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Thao tác',
      requestFocus: true,
      popUpAnimationStyle: AnimationStyle.noAnimation,
      color: Colors.white,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.black.withValues(alpha: 0.12),
      elevation: 6,
      position: PopupMenuPosition.under,
      offset: const Offset(0, 4),
      menuPadding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
      constraints: const BoxConstraints(minWidth: 140, maxWidth: 220),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFEAECF0), width: 1),
      ),
      onSelected: onSelected,
      icon: trigger ?? const Icon(Symbols.more_vert, size: 18),
      padding: EdgeInsets.zero,
      itemBuilder: (context) => items.map<PopupMenuEntry<String>>((item) {
        if (item.isDivider) return const PopupMenuDivider(height: 9);
        return PopupMenuItem<String>(
          value: item.value,
          height: 38,
          child: Row(
            children: [
              if (showIcons && item.icon != null) ...[
                Icon(item.icon, size: 16, color: item.color),
                const SizedBox(width: 8),
              ],
              Expanded(
                child: Text(item.label, style: TextStyle(color: item.color)),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}
