import 'package:flutter/material.dart';

class MafixCharacterEditScreen extends StatefulWidget {
  final Map<String, dynamic> character;

  const MafixCharacterEditScreen({
    super.key,
    required this.character,
  });

  @override
  State<MafixCharacterEditScreen> createState() =>
      _MafixCharacterEditScreenState();
}

class _MafixCharacterEditScreenState
    extends State<MafixCharacterEditScreen> {
  final Map<String, TextEditingController> _controllers = {};

  final List<String> _fieldOrder = [
    'name',
    'characterName',
    'type',
    'gender',
    'age',
    'height',
    'bodySize',
    'skinColor',
    'appearance',
    'hair',
    'clothing',
    'personality',
    'voiceStyle',
    'description',
    'additionalDescription',
  ];

  String _label(String key) {
    final labels = {
      'name': 'Character Name',
      'characterName': 'Character Name',
      'type': 'Character Type',
      'gender': 'Gender',
      'age': 'Age',
      'height': 'Height',
      'bodySize': 'Body Size',
      'skinColor': 'Skin Colour',
      'appearance': 'Physical Appearance',
      'hair': 'Hair Style',
      'clothing': 'Clothing',
      'personality': 'Personality',
      'voiceStyle': 'Voice Style',
      'description': 'Description',
      'additionalDescription': 'Additional Description',
    };

    if (labels.containsKey(key)) return labels[key]!;

    return key
        .replaceAllMapped(
          RegExp(r'([A-Z])'),
          (match) => ' ${match.group(0)}',
        )
        .replaceFirstMapped(
          RegExp(r'^[a-z]'),
          (match) => match.group(0)!.toUpperCase(),
        );
  }

  @override
  void initState() {
    super.initState();

    for (final entry in widget.character.entries) {
      final value = entry.value;

      if (value == null ||
          value is String ||
          value is num ||
          value is bool) {
        _controllers[entry.key] = TextEditingController(
          text: value?.toString() ?? '',
        );
      }
    }
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _saveChanges() {
    final updatedCharacter =
        Map<String, dynamic>.from(widget.character);

    for (final entry in _controllers.entries) {
      updatedCharacter[entry.key] = entry.value.text.trim();
    }

    Navigator.pop(context, updatedCharacter);
  }

  Widget _buildField(String key) {
    final controller = _controllers[key]!;

    final multilineKeys = [
      'appearance',
      'personality',
      'description',
      'additionalDescription',
      'clothing',
    ];

    final multiline = multilineKeys.contains(key);

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: TextField(
        controller: controller,
        maxLines: multiline ? 4 : 1,
        minLines: multiline ? 2 : 1,
        decoration: InputDecoration(
          labelText: _label(key),
          alignLabelWithHint: multiline,
          filled: true,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final orderedKeys = <String>[];

    for (final key in _fieldOrder) {
      if (_controllers.containsKey(key) &&
          !orderedKeys.contains(key)) {
        orderedKeys.add(key);
      }
    }

    for (final key in _controllers.keys) {
      if (!orderedKeys.contains(key)) {
        orderedKeys.add(key);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Character'),
        actions: [
          IconButton(
            onPressed: _saveChanges,
            icon: const Icon(Icons.save),
            tooltip: 'Save Changes',
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              color: Theme.of(context)
                  .colorScheme
                  .surfaceContainerHighest,
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'CHARACTER EDITOR',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  SizedBox(height: 6),
                  Text(
                    'Update your character details. '
                    'Your changes will be returned when saved.',
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  ...orderedKeys.map(_buildField),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton.icon(
                      onPressed: _saveChanges,
                      icon: const Icon(Icons.save),
                      label: const Text('SAVE CHARACTER CHANGES'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
