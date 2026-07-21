import 'package:flutter/material.dart';

class SavePlaceDialog extends StatefulWidget {
  final String address;
  final ValueChanged<String> onSave;

  const SavePlaceDialog({
    super.key,
    required this.address,
    required this.onSave,
  });

  @override
  State<SavePlaceDialog> createState() => _SavePlaceDialogState();
}

class _SavePlaceDialogState extends State<SavePlaceDialog> {
  final TextEditingController _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    if (widget.address.isNotEmpty && !widget.address.startsWith('Selected on Map')) {
      _nameController.text = widget.address.split(',').first;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return AlertDialog(
      backgroundColor: theme.cardColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Text(
        'Save Place',
        style: TextStyle(color: theme.textTheme.titleLarge?.color),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Give this location a custom name to quickly access it next time.',
            style: TextStyle(
              color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _nameController,
            decoration: InputDecoration(
              labelText: 'Label Name (e.g. Home, Work)',
              labelStyle: TextStyle(color: theme.colorScheme.primary),
              focusedBorder: UnderlineInputBorder(
                borderSide: BorderSide(color: theme.colorScheme.primary),
              ),
            ),
            style: TextStyle(color: theme.textTheme.bodyLarge?.color),
            autofocus: true,
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(
            'Cancel',
            style: TextStyle(color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7)),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: theme.colorScheme.primary,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          onPressed: () {
            final name = _nameController.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context);
            widget.onSave(name);
          },
          child: Text(
            'Save',
            style: TextStyle(
              color: theme.brightness == Brightness.dark ? Colors.black : Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    );
  }
}
