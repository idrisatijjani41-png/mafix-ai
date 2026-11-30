import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mafix_character_edit_screen.dart';
import 'mafix_character_consistency_screen.dart';

class MafixCharacterCreationScreen extends StatefulWidget {
  const MafixCharacterCreationScreen({super.key});

  @override
  State<MafixCharacterCreationScreen> createState() =>
      _MafixCharacterCreationScreenState();
}

class _MafixCharacterCreationScreenState
    extends State<MafixCharacterCreationScreen> {
  static const String _storageKey = 'mafix_created_characters_v1';

  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _ageController = TextEditingController();
  final _heightController = TextEditingController();
  final _appearanceController = TextEditingController();
  final _hairController = TextEditingController();
  final _clothingController = TextEditingController();
  final _personalityController = TextEditingController();
  final _voiceController = TextEditingController();
  final _descriptionController = TextEditingController();

  final List<String> _characterTypes = [
    'Child',
    'Teacher',
    'Student',
    'Parent',
    'Doctor',
    'Nurse',
    'Lawyer',
    'Judge',
    'Police Officer',
    'Soldier',
    'Politician',
    'Business Person',
    'Shopkeeper',
    'Criminal Character',
    'Witness',
    'Government Officer',
    'Other',
  ];

  final List<String> _skinColors = [
    'Dark',
    'Brown',
    'Light Brown',
    'Fair',
    'Other',
  ];

  final List<String> _genders = [
    'Male',
    'Female',
    'Other',
  ];

  String _selectedType = 'Child';
  String _selectedGender = 'Male';
  String _selectedSkinColor = 'Brown';

  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _appearanceController.dispose();
    _hairController.dispose();
    _clothingController.dispose();
    _personalityController.dispose();
    _voiceController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<List<dynamic>> _readCharacters() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded;
    } catch (_) {
      return [];
    }

    return [];
  }

  Future<void> _writeCharacters(List<dynamic> characters) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _storageKey,
      jsonEncode(characters),
    );
  }

  Future<void> _saveCharacter() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final characters = await _readCharacters();

      final character = <String, dynamic>{
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': _nameController.text.trim(),
        'type': _selectedType,
        'gender': _selectedGender,
        'age': _ageController.text.trim(),
        'height': _heightController.text.trim(),
        'skinColor': _selectedSkinColor,
        'appearance': _appearanceController.text.trim(),
        'hair': _hairController.text.trim(),
        'clothing': _clothingController.text.trim(),
        'personality': _personalityController.text.trim(),
        'voice': _voiceController.text.trim(),
        'description': _descriptionController.text.trim(),
        'createdAt': DateTime.now().toIso8601String(),
      };

      characters.add(character);

      await _writeCharacters(characters);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Character saved successfully!'),
        ),
      );

      _clearForm();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not save character: $e'),
        ),
      );
    }

    if (mounted) {
      setState(() => _saving = false);
    }
  }

  void _clearForm() {
    _nameController.clear();
    _ageController.clear();
    _heightController.clear();
    _appearanceController.clear();
    _hairController.clear();
    _clothingController.clear();
    _personalityController.clear();
    _voiceController.clear();
    _descriptionController.clear();

    setState(() {
      _selectedType = 'Child';
      _selectedGender = 'Male';
      _selectedSkinColor = 'Brown';
    });
  }

  Future<void> _openSavedCharacters() async {
    final characters = await _readCharacters();

    if (!mounted) return;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => _SavedCharactersScreen(
          initialCharacters: characters,
        ),
      ),
    );
  }

  Widget _textField({
    required String label,
    required TextEditingController controller,
    String? hint,
    int maxLines = 1,
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        decoration: InputDecoration(
          labelText: label,
          hintText: hint,
          border: const OutlineInputBorder(),
          alignLabelWithHint: maxLines > 1,
        ),
        validator: required
            ? (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'This field is required';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget _dropdown({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: value,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: items.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('CHARACTER CREATION ENGINE'),
        actions: [
          IconButton(
            onPressed: _openSavedCharacters,
            tooltip: 'Saved characters',
            icon: const Icon(Icons.collections_bookmark),
          ),
        ],
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.face_retouching_natural, size: 38),
                  SizedBox(height: 12),
                  Text(
                    'CREATE YOUR OWN CHARACTER',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Create reusable character profiles for your '
                    'cartoon stories and episodes.',
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            const Text(
              'BASIC INFORMATION',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            _textField(
              label: 'Character Name',
              controller: _nameController,
              hint: 'Example: Smart Boy',
              required: true,
            ),

            _dropdown(
              label: 'Character Type',
              value: _selectedType,
              items: _characterTypes,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedType = value);
                }
              },
            ),

            _dropdown(
              label: 'Gender',
              value: _selectedGender,
              items: _genders,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedGender = value);
                }
              },
            ),

            _textField(
              label: 'Age',
              controller: _ageController,
              hint: 'Example: 10 years old',
            ),

            _textField(
              label: 'Height / Body Size',
              controller: _heightController,
              hint: 'Example: Short, average or tall',
            ),

            const SizedBox(height: 12),

            const Text(
              'PHYSICAL APPEARANCE',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            _dropdown(
              label: 'Skin Color',
              value: _selectedSkinColor,
              items: _skinColors,
              onChanged: (value) {
                if (value != null) {
                  setState(() => _selectedSkinColor = value);
                }
              },
            ),

            _textField(
              label: 'Face and Body Appearance',
              controller: _appearanceController,
              hint: 'Describe the face, eyes and body shape...',
              maxLines: 3,
            ),

            _textField(
              label: 'Hair Style',
              controller: _hairController,
              hint: 'Example: Short black hair',
            ),

            const SizedBox(height: 12),

            const Text(
              'CLOTHING AND PERSONALITY',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            _textField(
              label: 'Clothing',
              controller: _clothingController,
              hint: 'Describe clothes, uniform and colors...',
              maxLines: 3,
            ),

            _textField(
              label: 'Personality',
              controller: _personalityController,
              hint: 'Example: Intelligent, funny and confident...',
              maxLines: 3,
            ),

            const SizedBox(height: 12),

            const Text(
              'VOICE AND CHARACTER DESCRIPTION',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 12),

            _textField(
              label: 'Voice Style',
              controller: _voiceController,
              hint: 'Example: Young, energetic English voice...',
              maxLines: 2,
            ),

            _textField(
              label: 'Additional Description',
              controller: _descriptionController,
              hint: 'Any other important details...',
              maxLines: 3,
            ),

            const SizedBox(height: 18),

            FilledButton.icon(
              onPressed: _saving ? null : _saveCharacter,
              icon: const Icon(Icons.save),
              label: Text(
                _saving ? 'SAVING...' : 'SAVE CHARACTER',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(54),
              ),
            ),

            const SizedBox(height: 12),

            OutlinedButton.icon(
              onPressed: _openSavedCharacters,
              icon: const Icon(Icons.people_alt_outlined),
              label: const Text('VIEW SAVED CHARACTERS'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
            ),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// SAVED CHARACTERS MANAGEMENT
// ============================================================

class _SavedCharactersScreen extends StatefulWidget {
  final List<dynamic> initialCharacters;

  const _SavedCharactersScreen({
    required this.initialCharacters,
  });

  @override
  State<_SavedCharactersScreen> createState() =>
      _SavedCharactersScreenState();
}

class _SavedCharactersScreenState
    extends State<_SavedCharactersScreen> {
  static const String _storageKey = 'mafix_created_characters_v1';

  late List<dynamic> _characters;

  @override
  void initState() {
    super.initState();

    _characters = List<dynamic>.from(
      widget.initialCharacters,
    );
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _storageKey,
      jsonEncode(_characters),
    );
  }

  Future<void> _editCharacter(
    Map<String, dynamic> character,
  ) async {
    final updated = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(
        builder: (_) => MafixCharacterEditScreen(
          character: character,
        ),
      ),
    );

    if (updated == null || !mounted) return;

    final index = _characters.indexWhere(
      (item) => item['id'].toString() == updated['id'].toString(),
    );

    if (index == -1) return;

    setState(() {
      _characters[index] = updated;
    });

    await _persist();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Character updated successfully!'),
      ),
    );
  }

  void _openConsistency(
    Map<String, dynamic> character,
  ) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MafixCharacterConsistencyScreen(
          character: character,
        ),
      ),
    );
  }

  Future<void> _deleteCharacter(
    Map<String, dynamic> character,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete character?'),
        content: Text(
          'Delete ${character['name']} from your saved characters?',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final id = character['id'].toString();

    setState(() {
      _characters.removeWhere(
        (item) => item['id'].toString() == id,
      );
    });

    await _persist();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Character deleted.'),
      ),
    );
  }

  void _showDetails(
    Map<String, dynamic> character,
  ) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          character['name']?.toString() ?? 'Character',
        ),
        content: SingleChildScrollView(
          child: Text(
            character.entries
                .where((entry) =>
                    entry.key != 'id' &&
                    entry.key != 'createdAt')
                .map((entry) => '${entry.key}: ${entry.value}')
                .join('\n\n'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
            },
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  void _showCharacterActions(
    Map<String, dynamic> character,
  ) {
    showModalBottomSheet(
      context: context,
      builder: (sheetContext) {
        return SafeArea(
          child: Wrap(
            children: [
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('View Character Details'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _showDetails(character);
                },
              ),
              ListTile(
                leading: const Icon(Icons.edit_outlined),
                title: const Text('Edit Character'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _editCharacter(character);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.verified_user_outlined,
                ),
                title: const Text(
                  'Generate Character Identity Prompt',
                ),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _openConsistency(character);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: Colors.red,
                ),
                title: const Text('Delete Character'),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _deleteCharacter(character);
                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('SAVED CHARACTERS'),
      ),
      body: _characters.isEmpty
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 55,
                  ),
                  SizedBox(height: 12),
                  Text('No saved characters yet.'),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _characters.length,
              itemBuilder: (context, index) {
                final character =
                    Map<String, dynamic>.from(
                  _characters[index] as Map,
                );

                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      child: Icon(Icons.person),
                    ),
                    title: Text(
                      character['name']?.toString() ??
                          'Unnamed Character',
                    ),
                    subtitle: Text(
                      '${character['type'] ?? 'Character'}'
                      ' • ${character['gender'] ?? ''}',
                    ),
                    onTap: () {
                      _showDetails(character);
                    },
                    trailing: IconButton(
                      tooltip: 'Character actions',
                      icon: const Icon(Icons.more_vert),
                      onPressed: () {
                        _showCharacterActions(character);
                      },
                    ),
                  ),
                );
              },
            ),
    );
  }
}
