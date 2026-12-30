import 'package:material_ui/material_ui.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import 'package:quantumphysique/quantumphysique.dart';

/// Setting with its value below its title, changed in a menu.
class MenuListTile<T> extends StatefulWidget {
  /// Constructor.
  const MenuListTile({
    required this.title,
    required this.value,
    required this.values,
    required this.nameOf,
    required this.onSelected,
    this.details,
    super.key,
  });

  /// Name of the setting.
  final String title;

  /// The current value.
  final T value;

  /// All values to choose from.
  final List<T> values;

  /// Name of a value.
  final String Function(T value) nameOf;

  /// Called with the chosen value.
  final ValueChanged<T> onSelected;

  /// What the current value means, below it.
  final String? details;

  @override
  State<MenuListTile<T>> createState() => _MenuListTileState<T>();
}

class _MenuListTileState<T> extends State<MenuListTile<T>> {
  final MenuController _menu = MenuController();

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final TextStyle? valueStyle = theme.textTheme.bodyMedium?.copyWith(
      color: colorScheme.onSurfaceVariant,
    );
    return QPGroupedListTile(
      color: colorScheme.surfaceBright,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: QPLayout.padding,
        vertical: QPLayout.smallPadding,
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Text(widget.title, style: theme.textTheme.bodyLarge),
          Text(widget.nameOf(widget.value), style: valueStyle),
          if (widget.details != null) Text(widget.details!, style: valueStyle),
        ],
      ),
      trailing: MenuAnchor(
        controller: _menu,
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll<Color>(
            colorScheme.surfaceContainerHigh,
          ),
          shape: WidgetStatePropertyAll<OutlinedBorder>(QPLayout.borderShape),
        ),
        menuChildren: <Widget>[
          for (final T value in widget.values)
            MenuItemButton(
              leadingIcon: Icon(
                PhosphorIconsBold.check,
                color: value == widget.value ? null : Colors.transparent,
              ),
              onPressed: () => widget.onSelected(value),
              child: Text(widget.nameOf(value)),
            ),
        ],
        child: const Icon(PhosphorIconsBold.caretDown),
      ),
      onTap: () => _menu.isOpen ? _menu.close() : _menu.open(),
    );
  }
}
