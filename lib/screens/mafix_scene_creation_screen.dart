import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MafixSceneCreationScreen extends StatefulWidget {
  const MafixSceneCreationScreen({super.key});

  @override
  State<MafixSceneCreationScreen> createState() =>
      _MafixSceneCreationScreenState();
}

class _MafixSceneCreationScreenState
    extends State<MafixSceneCreationScreen> {
  static const String _characterKey = 'mafix_created_characters_v1';
  static const String _assetKey = 'mafix_video_engine_asset_library_v1';
  static const String _sceneKey = 'mafix_created_scenes_v1';
  static const String _storyKey = 'mafix_automatic_story_jobs_v1';

  final _formKey = GlobalKey<FormState>();

  final _sceneName = TextEditingController();
  final _action = TextEditingController();
  final _dialogue = TextEditingController();
  final _camera = TextEditingController();
  final _customLocation = TextEditingController();

  List<Map<String, dynamic>> _characters = [];
  List<Map<String, dynamic>> _locations = [];
  List<Map<String, dynamic>> _scenes = [];
  List<Map<String, dynamic>> _storyJobs = [];

  final Set<String> _selectedCharacters = {};

  String _selectedLocation = '';
  String _selectedStoryId = '';
  String _duration = '15 seconds';
  String _episodeNumber = '1';

  bool _loading = true;
  bool _saving = false;

  Map<String, dynamic>? get _selectedStory {
    for (final story in _storyJobs) {
      if (story['id']?.toString() == _selectedStoryId) {
        return story;
      }
    }
    return null;
  }

  int get _selectedStoryEpisodeCount {
    final count = _selectedStory?['episodeCount'];
    if (count is int && count > 0) return count;
    return 1;
  }

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _sceneName.dispose();
    _action.dispose();
    _dialogue.dispose();
    _camera.dispose();
    _customLocation.dispose();
    super.dispose();
  }

  Future<List<Map<String, dynamic>>> _readList(String key) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(key);

    if (raw == null || raw.isEmpty) return [];

    try {
      final decoded = jsonDecode(raw);

      if (decoded is List) {
        return decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      }
    } catch (_) {}

    return [];
  }

  Future<void> _loadAllData() async {
    final characters = await _readList(_characterKey);
    final assets = await _readList(_assetKey);
    final scenes = await _readList(_sceneKey);
    final stories = await _readList(_storyKey);

    if (!mounted) return;

    setState(() {
      _characters = characters;
      _locations = assets
          .where((item) => item['category'] == 'Locations')
          .toList();
      _scenes = scenes;
      _storyJobs = stories;
      _loading = false;
    });
  }

  Future<void> _saveScenes() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _sceneKey,
      jsonEncode(_scenes),
    );
  }

  Future<void> _refreshAllData() async {
    setState(() => _loading = true);
    await _loadAllData();

    if (!mounted) return;

    _showMessage('Story, character and scene libraries refreshed.');
  }

  void _selectStory(String? storyId) {
    if (storyId == null) return;

    Map<String, dynamic>? story;

    for (final item in _storyJobs) {
      if (item['id']?.toString() == storyId) {
        story = item;
        break;
      }
    }

    if (story == null) return;

    final rawCharacters = story['selectedCharacters'];

    final storyCharacters = rawCharacters is List
        ? rawCharacters.whereType<Map>().map((item) {
            return Map<String, dynamic>.from(item);
          }).toList()
        : <Map<String, dynamic>>[];

    // Include saved story characters if they are not already
    // present in the Character Creation library.
    final mergedCharacters = List<Map<String, dynamic>>.from(
      _characters,
    );

    for (final profile in storyCharacters) {
      final id = profile['id']?.toString() ?? '';

      if (id.isEmpty) continue;

      final exists = mergedCharacters.any(
        (item) => item['id']?.toString() == id,
      );

      if (!exists) {
        mergedCharacters.add(profile);
      }
    }

    final storyTitle =
        story['title']?.toString() ?? 'Untitled Story';

    final storyPrompt =
        story['prompt']?.toString() ?? '';

    final episodeCount = story['episodeCount'] is int
        ? story['episodeCount'] as int
        : 1;

    setState(() {
      _selectedStoryId = storyId;

      _characters = mergedCharacters;

      _selectedCharacters.clear();

      for (final character in storyCharacters) {
        final id = character['id']?.toString() ?? '';
        if (id.isNotEmpty) {
          _selectedCharacters.add(id);
        }
      }

      _episodeNumber = '1';

      _sceneName.text = '$storyTitle - Episode 1 Scene 1';

      _action.text = storyPrompt;

      _dialogue.clear();
      _camera.clear();
    });

    _showMessage(
      'Story loaded with ${storyCharacters.length} characters.',
    );
  }

  void _changeEpisode(String? value) {
    if (value == null) return;

    setState(() {
      _episodeNumber = value;

      final storyTitle =
          _selectedStory?['title']?.toString() ?? 'Story';

      _sceneName.text =
          '$storyTitle - Episode $_episodeNumber Scene 1';
    });
  }

  String get _locationName {
    if (_selectedLocation == '__custom__') {
      return _customLocation.text.trim();
    }

    for (final location in _locations) {
      if (location['id']?.toString() == _selectedLocation) {
        return location['name']?.toString() ?? '';
      }
    }

    return '';
  }

  Future<void> _createScene() async {
    if (!_formKey.currentState!.validate()) return;

    if (_selectedCharacters.isEmpty) {
      _showMessage('Please select at least one character.');
      return;
    }

    if (_locationName.isEmpty) {
      _showMessage('Please select or enter a scene location.');
      return;
    }

    setState(() => _saving = true);

    try {
      final selectedProfiles = _characters.where((character) {
        return _selectedCharacters.contains(
          character['id']?.toString(),
        );
      }).map((character) {
        return {
          'id': character['id']?.toString() ?? '',
          'name': character['name']?.toString() ?? 'Unknown',
          'type': character['type']?.toString() ?? '',
          'gender': character['gender']?.toString() ?? '',
          'age': character['age']?.toString() ?? '',
          'height': character['height']?.toString() ?? '',
          'skinColor': character['skinColor']?.toString() ?? '',
          'appearance': character['appearance']?.toString() ?? '',
          'hair': character['hair']?.toString() ?? '',
          'clothing': character['clothing']?.toString() ?? '',
          'personality': character['personality']?.toString() ?? '',
          'voice': character['voice']?.toString() ?? '',
          'description': character['description']?.toString() ?? '',
        };
      }).toList();

      final story = _selectedStory;

      final scene = <String, dynamic>{
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'name': _sceneName.text.trim(),
        'location': _locationName,
        'characters': selectedProfiles,
        'action': _action.text.trim(),
        'dialogue': _dialogue.text.trim(),
        'camera': _camera.text.trim(),
        'duration': _duration,
        'storyJobId': story?['id']?.toString() ?? '',
        'storyTitle': story?['title']?.toString() ?? '',
        'storyPrompt': story?['prompt']?.toString() ?? '',
        'episodeNumber': int.tryParse(_episodeNumber) ?? 1,
        'episodeCount': _selectedStoryEpisodeCount,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Draft',
      };

      _scenes.insert(0, scene);

      await _saveScenes();

      if (!mounted) return;

      _sceneName.clear();
      _action.clear();
      _dialogue.clear();
      _camera.clear();
      _customLocation.clear();

      setState(() {
        _selectedCharacters.clear();
        _selectedLocation = '';
        _duration = '15 seconds';
        _episodeNumber = '1';
      });

      _showMessage(
        'Scene saved and linked to the selected story.',
      );
    } catch (e) {
      _showMessage('Could not save scene: $e');
    }

    if (mounted) {
      setState(() => _saving = false);
    }
  }

  Future<void> _deleteScene(String id) async {
    setState(() {
      _scenes.removeWhere(
        (scene) => scene['id']?.toString() == id,
      );
    });

    await _saveScenes();

    if (mounted) {
      _showMessage('Scene deleted.');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showSceneDetails(Map<String, dynamic> scene) {
    final characters = (scene['characters'] as List?) ?? [];

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(scene['name']?.toString() ?? 'Scene'),
          content: SizedBox(
            width: 420,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _detail('Story', scene['storyTitle']),
                  _detail('Episode', scene['episodeNumber']),
                  _detail('Location', scene['location']),
                  _detail('Duration', scene['duration']),
                  _detail('Camera direction', scene['camera']),
                  _detail('Character actions', scene['action']),
                  _detail('Dialogue', scene['dialogue']),
                  const SizedBox(height: 12),
                  const Text(
                    'CHARACTERS IN THIS SCENE',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  for (final character in characters)
                    if (character is Map)
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.person),
                        ),
                        title: Text(
                          character['name']?.toString() ?? 'Unknown',
                        ),
                        subtitle: Text(
                          character['type']?.toString() ?? '',
                        ),
                      ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('CLOSE'),
            ),
          ],
        );
      },
    );
  }

  Widget _detail(String title, dynamic value) {
    final text = value?.toString() ?? '';

    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(text),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.7,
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
                  return 'This field is required.';
                }
                return null;
              }
            : null,
      ),
    );
  }

  Widget _buildStorySelector() {
    if (_storyJobs.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No saved story requests found. Create a story first '
            'in Automatic Story Generator.',
            style: TextStyle(height: 1.5),
          ),
        ),
      );
    }

    final validSelectedStory = _storyJobs.any(
      (story) => story['id']?.toString() == _selectedStoryId,
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'SELECT A SAVED STORY',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: validSelectedStory ? _selectedStoryId : null,
              isExpanded: true,
              decoration: const InputDecoration(
                labelText: 'Choose Story Request',
                border: OutlineInputBorder(),
              ),
              items: _storyJobs.map((story) {
                final id = story['id']?.toString() ?? '';
                final title =
                    story['title']?.toString() ?? 'Untitled Story';

                return DropdownMenuItem<String>(
                  value: id,
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                  ),
                );
              }).toList(),
              onChanged: _selectStory,
            ),
            if (_selectedStory != null) ...[
              const SizedBox(height: 14),
              Text(
                'Story: ${_selectedStory!['title'] ?? ''}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 6),
              Text(
                'Episodes: $_selectedStoryEpisodeCount',
              ),
              Text(
                'Language: ${_selectedStory!['language'] ?? 'Not specified'}',
              ),
              Text(
                'Style: ${_selectedStory!['style'] ?? 'Not specified'}',
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: _episodeNumber,
                decoration: const InputDecoration(
                  labelText: 'Choose Episode',
                  border: OutlineInputBorder(),
                ),
                items: List.generate(
                  _selectedStoryEpisodeCount,
                  (index) => DropdownMenuItem<String>(
                    value: '${index + 1}',
                    child: Text('Episode ${index + 1}'),
                  ),
                ),
                onChanged: _changeEpisode,
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterSelector() {
    if (_characters.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No saved characters found. Create characters first '
            'in Character Creation Engine.',
          ),
        ),
      );
    }

    return Card(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'Choose the characters who will appear.',
                  ),
                ),
                Chip(
                  label: Text('${_selectedCharacters.length} selected'),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          for (final character in _characters)
            CheckboxListTile(
              value: _selectedCharacters.contains(
                character['id']?.toString(),
              ),
              title: Text(
                character['name']?.toString() ?? 'Unknown',
              ),
              subtitle: Text(
                character['type']?.toString() ?? 'Character',
              ),
              secondary: const CircleAvatar(
                child: Icon(Icons.person),
              ),
              onChanged: (selected) {
                final id = character['id']?.toString() ?? '';

                setState(() {
                  if (selected == true) {
                    _selectedCharacters.add(id);
                  } else {
                    _selectedCharacters.remove(id);
                  }
                });
              },
            ),
        ],
      ),
    );
  }

  Widget _buildLocationSelector() {
    final locationExists = _locations.any(
      (location) =>
          location['id']?.toString() == _selectedLocation,
    );

    final dropdownValue = _selectedLocation == '__custom__'
        ? '__custom__'
        : locationExists
            ? _selectedLocation
            : null;

    return Column(
      children: [
        DropdownButtonFormField<String>(
          value: dropdownValue,
          isExpanded: true,
          decoration: const InputDecoration(
            labelText: 'Scene Location',
            border: OutlineInputBorder(),
          ),
          items: [
            ..._locations.map((location) {
              return DropdownMenuItem<String>(
                value: location['id']?.toString() ?? '',
                child: Text(
                  location['name']?.toString() ?? 'Location',
                  overflow: TextOverflow.ellipsis,
                ),
              );
            }),
            const DropdownMenuItem<String>(
              value: '__custom__',
              child: Text('Enter a custom location'),
            ),
          ],
          onChanged: (value) {
            setState(() {
              _selectedLocation = value ?? '';
            });
          },
        ),
        if (_selectedLocation == '__custom__') ...[
          const SizedBox(height: 14),
          _textField(
            label: 'Custom location name',
            controller: _customLocation,
            hint: 'Example: A busy city street',
            required: true,
          ),
        ],
        if (_locations.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 8),
            child: Text(
              'No saved locations found. You can enter a custom location.',
              style: TextStyle(fontSize: 12),
            ),
          ),
      ],
    );
  }

  Widget _buildSavedScenes() {
    if (_scenes.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Center(
            child: Text('No scenes created yet.'),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final scene in _scenes)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.movie_outlined),
              ),
              title: Text(
                scene['name']?.toString() ?? 'Untitled scene',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                '${scene['storyTitle'] ?? 'Standalone scene'}'
                ' • Episode ${scene['episodeNumber'] ?? 1}'
                '\n${scene['location'] ?? 'No location'}'
                ' • ${scene['duration'] ?? ''}'
                '\n${((scene['characters'] as List?) ?? []).length} characters',
              ),
              isThreeLine: true,
              onTap: () => _showSceneDetails(scene),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'view') {
                    _showSceneDetails(scene);
                  } else if (value == 'delete') {
                    _confirmDelete(scene);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'view',
                    child: Text('View details'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete scene'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Future<void> _confirmDelete(
    Map<String, dynamic> scene,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete scene?'),
        content: Text(
          'Delete "${scene['name'] ?? 'this scene'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteScene(scene['id']?.toString() ?? '');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('SCENE CREATION ENGINE'),
        actions: [
          IconButton(
            tooltip: 'Refresh libraries',
            onPressed: _refreshAllData,
            icon: const Icon(Icons.refresh),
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
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.movie_creation_outlined, size: 38),
                  SizedBox(height: 12),
                  Text(
                    'CREATE SCENES FROM YOUR STORY',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Choose a saved story, select an episode, '
                    'use its saved characters and create scenes '
                    'connected to that story.',
                    style: TextStyle(height: 1.45),
                  ),
                ],
              ),
            ),

            _sectionTitle('1. CONNECT YOUR STORY'),

            _buildStorySelector(),

            _sectionTitle('2. SCENE INFORMATION'),

            _textField(
              label: 'Scene Name',
              controller: _sceneName,
              hint: 'Example: Smart Boy enters the classroom',
              required: true,
            ),

            _buildLocationSelector(),

            _sectionTitle('3. SELECT CHARACTERS'),

            _buildCharacterSelector(),

            _sectionTitle('4. SCENE ACTION'),

            _textField(
              label: 'What happens in this scene?',
              controller: _action,
              hint: 'Describe the movements and actions of each character...',
              maxLines: 4,
              required: true,
            ),

            _textField(
              label: 'Dialogue / Conversation',
              controller: _dialogue,
              hint: 'Smart Boy: Good morning, teacher!\n'
                  'Teacher: Good morning, Smart Boy!',
              maxLines: 5,
            ),

            _sectionTitle('5. CAMERA AND TIMING'),

            _textField(
              label: 'Camera Direction',
              controller: _camera,
              hint: 'Example: Wide shot, then close-up on Smart Boy.',
              maxLines: 2,
            ),

            DropdownButtonFormField<String>(
              value: _duration,
              decoration: const InputDecoration(
                labelText: 'Scene Duration',
                border: OutlineInputBorder(),
              ),
              items: const [
                '5 seconds',
                '10 seconds',
                '15 seconds',
                '20 seconds',
                '30 seconds',
                '45 seconds',
                '60 seconds',
              ].map((value) {
                return DropdownMenuItem(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => _duration = value);
                }
              },
            ),

            const SizedBox(height: 20),

            FilledButton.icon(
              onPressed: _saving ? null : _createScene,
              icon: const Icon(Icons.save),
              label: Text(
                _saving ? 'SAVING SCENE...' : 'SAVE SCENE',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(55),
              ),
            ),

            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'CONNECTION STATUS: Story requests, selected '
                  'characters and scenes are linked through local '
                  'storage. AI script generation, animation, voice '
                  'generation and MP4 rendering still require '
                  'backend integration.',
                  style: TextStyle(height: 1.5),
                ),
              ),
            ),

            _sectionTitle('6. YOUR SAVED SCENES'),

            _buildSavedScenes(),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
