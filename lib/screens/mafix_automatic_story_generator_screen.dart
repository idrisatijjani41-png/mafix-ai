import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MafixAutomaticStoryGeneratorScreen extends StatefulWidget {
  const MafixAutomaticStoryGeneratorScreen({super.key});

  @override
  State<MafixAutomaticStoryGeneratorScreen> createState() =>
      _MafixAutomaticStoryGeneratorScreenState();
}

class _MafixAutomaticStoryGeneratorScreenState
    extends State<MafixAutomaticStoryGeneratorScreen> {
  static const String _storageKey =
      'mafix_automatic_story_jobs_v1';

  static const String _characterStorageKey =
      'mafix_created_characters_v1';

  final _formKey = GlobalKey<FormState>();
  final _promptController = TextEditingController();
  final _titleController = TextEditingController();

  String _episodeCount = '7';
  String _language = 'English';
  String _style = 'Educational Comedy';
  String _duration = '1–2 minutes';

  List<Map<String, dynamic>> _jobs = [];
  List<Map<String, dynamic>> _characters = [];
  final Set<String> _selectedCharacterIds = {};

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  @override
  void dispose() {
    _promptController.dispose();
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();

    // Load story requests.
    final rawJobs = prefs.getString(_storageKey);

    if (rawJobs != null && rawJobs.isNotEmpty) {
      try {
        final decoded = jsonDecode(rawJobs);

        if (decoded is List) {
          _jobs = decoded
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      } catch (_) {
        _jobs = [];
      }
    }

    // Load saved characters from Character Creation Engine.
    await _loadCharacters();

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _loadCharacters() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_characterStorageKey);

    if (raw == null || raw.isEmpty) {
      _characters = [];
      return;
    }

    try {
      final decoded = jsonDecode(raw);

      if (decoded is List) {
        _characters = decoded
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList();
      } else {
        _characters = [];
      }
    } catch (_) {
      _characters = [];
    }

    // Remove selections for characters that no longer exist.
    final availableIds = _characters
        .map((character) => character['id']?.toString() ?? '')
        .toSet();

    _selectedCharacterIds.removeWhere(
      (id) => !availableIds.contains(id),
    );
  }

  Future<void> _refreshCharacters() async {
    await _loadCharacters();

    if (!mounted) return;

    setState(() {});

    _showMessage(
      _characters.isEmpty
          ? 'No saved characters found.'
          : '${_characters.length} saved characters loaded.',
    );
  }

  Future<void> _saveJobs() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _storageKey,
      jsonEncode(_jobs),
    );
  }

  void _toggleCharacter(String id, bool selected) {
    setState(() {
      if (selected) {
        _selectedCharacterIds.add(id);
      } else {
        _selectedCharacterIds.remove(id);
      }
    });
  }

  List<Map<String, dynamic>> _getSelectedCharacters() {
    return _characters.where((character) {
      final id = character['id']?.toString() ?? '';
      return _selectedCharacterIds.contains(id);
    }).map((character) {
      // Store a snapshot of the character profile with the story job.
      return Map<String, dynamic>.from(character);
    }).toList();
  }

  Future<void> _createStoryJob() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    try {
      final selectedCharacters = _getSelectedCharacters();

      final job = <String, dynamic>{
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'title': _titleController.text.trim(),
        'prompt': _promptController.text.trim(),
        'episodeCount': int.parse(_episodeCount),
        'language': _language,
        'style': _style,
        'duration': _duration,
        'selectedCharacters': selectedCharacters,
        'selectedCharacterCount': selectedCharacters.length,
        'status': 'Waiting for AI connection',
        'episodes': [],
        'createdAt': DateTime.now().toIso8601String(),
      };

      _jobs.insert(0, job);

      await _saveJobs();

      _titleController.clear();
      _promptController.clear();

      setState(() {
        _selectedCharacterIds.clear();
      });

      if (!mounted) return;

      _showMessage(
        'Story request saved with '
        '${selectedCharacters.length} selected characters.',
      );
    } catch (e) {
      _showMessage('Could not save request: $e');
    }

    if (mounted) {
      setState(() => _saving = false);
    }
  }

  Future<void> _deleteJob(String id) async {
    setState(() {
      _jobs.removeWhere(
        (job) => job['id']?.toString() == id,
      );
    });

    await _saveJobs();

    _showMessage('Story request deleted.');
  }

  Future<void> _confirmDelete(Map<String, dynamic> job) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete story request?'),
        content: Text(
          'Delete "${job['title'] ?? 'Untitled story'}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DELETE'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _deleteJob(job['id'].toString());
    }
  }

  void _showJobDetails(Map<String, dynamic> job) {
    final selected = job['selectedCharacters'];

    final selectedCharacters = selected is List
        ? selected.whereType<Map>().toList()
        : <Map>[];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(job['title']?.toString() ?? 'Story'),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detail('Prompt', job['prompt']),
                _detail('Episodes', job['episodeCount']),
                _detail('Language', job['language']),
                _detail('Style', job['style']),
                _detail('Duration', job['duration']),
                _detail('Status', job['status']),
                const SizedBox(height: 12),
                const Text(
                  'SELECTED CHARACTERS',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                if (selectedCharacters.isEmpty)
                  const Text('No characters selected.')
                else
                  ...selectedCharacters.map((character) {
                    final name =
                        character['name']?.toString() ?? 'Unnamed';
                    final type =
                        character['type']?.toString() ?? 'Character';

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text('• $name ($type)'),
                    );
                  }),
                const SizedBox(height: 12),
                const Text(
                  'AI PRODUCTION',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'The story request and selected character profiles '
                  'are saved locally. AI script generation, voice '
                  'generation, animation and MP4 rendering still '
                  'require backend and rendering integration.',
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('CLOSE'),
          ),
        ],
      ),
    );
  }

  Widget _detail(String title, dynamic value) {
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
          Text(value?.toString() ?? ''),
        ],
      ),
    );
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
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
          letterSpacing: 0.6,
        ),
      ),
    );
  }

  Widget _buildDropdown({
    required String label,
    required String value,
    required List<String> options,
    required ValueChanged<String?> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: DropdownButtonFormField<String>(
        value: value,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
        items: options.map((item) {
          return DropdownMenuItem(
            value: item,
            child: Text(item),
          );
        }).toList(),
        onChanged: onChanged,
      ),
    );
  }

  Widget _buildCharacterSelector() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'CHARACTER LIBRARY',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _refreshCharacters,
                  tooltip: 'Refresh characters',
                  icon: const Icon(Icons.refresh),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              '${_characters.length} saved characters available',
              style: TextStyle(
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            const SizedBox(height: 12),
            if (_characters.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  'No saved characters found. Create characters '
                  'first in Character Creation Engine, then return '
                  'here and press refresh.',
                  style: TextStyle(height: 1.5),
                ),
              )
            else ...[
              const Text(
                'Select all the characters you want to use in this story:',
              ),
              const SizedBox(height: 8),
              for (final character in _characters)
                _buildCharacterTile(character),
              const Divider(),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${_selectedCharacterIds.length} characters selected',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedCharacterIds
                          ..clear()
                          ..addAll(
                            _characters.map(
                              (character) =>
                                  character['id']?.toString() ?? '',
                            ),
                          );
                        _selectedCharacterIds.remove('');
                      });
                    },
                    child: const Text('SELECT ALL'),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedCharacterIds.clear();
                      });
                    },
                    child: const Text('CLEAR'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildCharacterTile(Map<String, dynamic> character) {
    final id = character['id']?.toString() ?? '';
    final name = character['name']?.toString() ?? 'Unnamed Character';
    final type = character['type']?.toString() ?? 'Character';
    final voice = character['voice']?.toString() ?? '';

    return CheckboxListTile(
      value: _selectedCharacterIds.contains(id),
      onChanged: id.isEmpty
          ? null
          : (value) => _toggleCharacter(id, value ?? false),
      controlAffinity: ListTileControlAffinity.leading,
      contentPadding: EdgeInsets.zero,
      title: Text(
        name,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
      subtitle: Text(
        voice.isEmpty ? type : '$type • Voice: $voice',
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
      secondary: const CircleAvatar(
        child: Icon(Icons.person_outline),
      ),
    );
  }

  Widget _buildSavedJobs() {
    if (_jobs.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Center(
            child: Text('No story requests created yet.'),
          ),
        ),
      );
    }

    return Column(
      children: [
        for (final job in _jobs)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.movie_creation_outlined),
              ),
              title: Text(
                job['title']?.toString() ?? 'Untitled story',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(
                '${job['episodeCount']} episodes'
                ' • ${job['language']}'
                '\n${job['status']}'
                '\nCharacters: ${job['selectedCharacterCount'] ?? 0}',
              ),
              isThreeLine: true,
              onTap: () => _showJobDetails(job),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'view') {
                    _showJobDetails(job);
                  } else if (value == 'delete') {
                    _confirmDelete(job);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'view',
                    child: Text('View request'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete'),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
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
        title: const Text('AUTOMATIC STORY GENERATOR'),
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
                  Icon(Icons.auto_awesome, size: 38),
                  SizedBox(height: 12),
                  Text(
                    'ONE PROMPT. COMPLETE STORY SERIES.',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Describe your story once. Select reusable '
                    'characters from your library. The planned AI '
                    'pipeline will use these profiles when creating '
                    'episodes and scenes.',
                    style: TextStyle(height: 1.5),
                  ),
                ],
              ),
            ),

            _sectionTitle('1. YOUR STORY'),

            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Series Title',
                hintText: 'Example: Smart Boy & The Teacher',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Enter a series title.';
                }
                return null;
              },
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _promptController,
              minLines: 5,
              maxLines: 9,
              decoration: const InputDecoration(
                labelText: 'Write your story prompt',
                hintText:
                    'Describe the story, its purpose, events, '
                    'lessons and what should happen in each episode...',
                alignLabelWithHint: true,
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.trim().length < 20) {
                  return 'Write at least 20 characters describing your story.';
                }
                return null;
              },
            ),

            _sectionTitle('2. SELECT YOUR CHARACTERS'),

            _buildCharacterSelector(),

            _sectionTitle('3. PRODUCTION SETTINGS'),

            _buildDropdown(
              label: 'Number of Episodes',
              value: _episodeCount,
              options: const ['1', '2', '3', '5', '7'],
              onChanged: (value) {
                setState(() => _episodeCount = value ?? '7');
              },
            ),

            _buildDropdown(
              label: 'Dialogue Language',
              value: _language,
              options: const [
                'English',
                'Hausa',
                'French',
                'Arabic',
                'Spanish',
              ],
              onChanged: (value) {
                setState(() => _language = value ?? 'English');
              },
            ),

            _buildDropdown(
              label: 'Story Style',
              value: _style,
              options: const [
                'Educational Comedy',
                'Adventure',
                'Drama',
                'Crime Awareness',
                'Courtroom Story',
                'Public Safety',
                'Political Education',
                'Documentary Style',
              ],
              onChanged: (value) {
                setState(() => _style = value ?? 'Educational Comedy');
              },
            ),

            _buildDropdown(
              label: 'Episode Duration',
              value: _duration,
              options: const [
                '30 seconds',
                '1 minute',
                '1–2 minutes',
                '3 minutes',
                '5 minutes',
              ],
              onChanged: (value) {
                setState(() => _duration = value ?? '1–2 minutes');
              },
            ),

            const SizedBox(height: 12),

            FilledButton.icon(
              onPressed: _saving ? null : _createStoryJob,
              icon: const Icon(Icons.auto_awesome),
              label: Text(
                _saving ? 'SAVING...' : 'SAVE STORY REQUEST',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(56),
              ),
            ),

            const SizedBox(height: 10),

            const Card(
              child: Padding(
                padding: EdgeInsets.all(14),
                child: Text(
                  'CURRENT STATUS: STORY REQUESTS AND CHARACTER '
                  'PROFILES ARE STORED LOCALLY. AI script generation, '
                  'automatic scene creation, voice generation and '
                  'MP4 rendering still require backend integration.',
                  style: TextStyle(height: 1.5),
                ),
              ),
            ),

            _sectionTitle('4. YOUR STORY REQUESTS'),

            _buildSavedJobs(),

            const SizedBox(height: 30),
          ],
        ),
      ),
    );
  }
}
