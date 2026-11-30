import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MafixEpisodeProductionManagerScreen extends StatefulWidget {
  const MafixEpisodeProductionManagerScreen({super.key});

  @override
  State<MafixEpisodeProductionManagerScreen> createState() =>
      _MafixEpisodeProductionManagerScreenState();
}

class _MafixEpisodeProductionManagerScreenState
    extends State<MafixEpisodeProductionManagerScreen> {
  static const String _storyKey = 'mafix_automatic_story_jobs_v1';
  static const String _sceneKey = 'mafix_created_scenes_v1';
  static const String _packageKey =
      'mafix_episode_production_packages_v1';

  List<Map<String, dynamic>> _stories = [];
  List<Map<String, dynamic>> _scenes = [];
  List<Map<String, dynamic>> _packages = [];

  String _storyId = '';
  int _episode = 1;
  bool _loading = true;
  bool _saving = false;

  Map<String, dynamic>? get _story {
    for (final item in _stories) {
      if (item['id']?.toString() == _storyId) return item;
    }
    return null;
  }

  int get _episodeCount {
    final value = _story?['episodeCount'];
    return value is int && value > 0 ? value : 1;
  }

  List<Map<String, dynamic>> get _episodeScenes {
    return _scenes.where((scene) {
      return scene['storyJobId']?.toString() == _storyId &&
          scene['episodeNumber'] == _episode;
    }).toList()
      ..sort((a, b) {
        final first = a['sequence'] is int ? a['sequence'] as int : 999999;
        final second = b['sequence'] is int ? b['sequence'] as int : 999999;
        return first.compareTo(second);
      });
  }

  @override
  void initState() {
    super.initState();
    _loadData();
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

  Future<void> _loadData() async {
    final stories = await _readList(_storyKey);
    final scenes = await _readList(_sceneKey);
    final packages = await _readList(_packageKey);

    if (!mounted) return;

    setState(() {
      _stories = stories;
      _scenes = scenes;
      _packages = packages;
      _loading = false;
    });
  }

  Future<void> _saveScenes() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_sceneKey, jsonEncode(_scenes));
  }

  Future<void> _savePackages() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_packageKey, jsonEncode(_packages));
  }

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _selectStory(String? value) {
    if (value == null) return;

    setState(() {
      _storyId = value;
      _episode = 1;
    });
  }

  void _selectEpisode(int? value) {
    if (value == null) return;
    setState(() => _episode = value);
  }

  Future<void> _moveScene(int index, int direction) async {
    final scenes = _episodeScenes;

    final newIndex = index + direction;

    if (newIndex < 0 || newIndex >= scenes.length) return;

    final firstId = scenes[index]['id']?.toString();
    final secondId = scenes[newIndex]['id']?.toString();

    final firstGlobal = _scenes.indexWhere(
      (scene) => scene['id']?.toString() == firstId,
    );

    final secondGlobal = _scenes.indexWhere(
      (scene) => scene['id']?.toString() == secondId,
    );

    if (firstGlobal < 0 || secondGlobal < 0) return;

    final firstSequence =
        scenes[index]['sequence'] is int
            ? scenes[index]['sequence'] as int
            : index;

    final secondSequence =
        scenes[newIndex]['sequence'] is int
            ? scenes[newIndex]['sequence'] as int
            : newIndex;

    setState(() {
      _scenes[firstGlobal]['sequence'] = secondSequence;
      _scenes[secondGlobal]['sequence'] = firstSequence;
    });

    await _saveScenes();
  }

  int get _totalSeconds {
    int total = 0;

    for (final scene in _episodeScenes) {
      final value = scene['duration']?.toString() ?? '';
      final seconds = int.tryParse(value.split(' ').first) ?? 0;
      total += seconds;
    }

    return total;
  }

  Future<void> _prepareEpisode() async {
    if (_story == null) {
      _showMessage('Please select a story first.');
      return;
    }

    final scenes = _episodeScenes;

    if (scenes.isEmpty) {
      _showMessage('This episode has no saved scenes yet.');
      return;
    }

    setState(() => _saving = true);

    try {
      final characters = <String, Map<String, dynamic>>{};

      for (final scene in scenes) {
        final list = scene['characters'];

        if (list is List) {
          for (final item in list) {
            if (item is Map) {
              final character = Map<String, dynamic>.from(item);
              final id = character['id']?.toString() ?? '';

              if (id.isNotEmpty) {
                characters[id] = character;
              }
            }
          }
        }
      }

      final package = <String, dynamic>{
        'id': DateTime.now().microsecondsSinceEpoch.toString(),
        'storyJobId': _storyId,
        'storyTitle': _story?['title']?.toString() ?? '',
        'storyPrompt': _story?['prompt']?.toString() ?? '',
        'episodeNumber': _episode,
        'episodeCount': _episodeCount,
        'language': _story?['language']?.toString() ?? '',
        'style': _story?['style']?.toString() ?? '',
        'scenes': scenes.map((scene) => Map<String, dynamic>.from(scene)).toList(),
        'characters': characters.values.toList(),
        'sceneCount': scenes.length,
        'characterCount': characters.length,
        'estimatedDurationSeconds': _totalSeconds,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Prepared - Awaiting Production',
      };

      _packages.removeWhere((item) {
        return item['storyJobId']?.toString() == _storyId &&
            item['episodeNumber'] == _episode;
      });

      _packages.insert(0, package);

      await _savePackages();

      if (!mounted) return;

      _showMessage('Episode production package prepared.');
    } catch (e) {
      _showMessage('Could not prepare episode: $e');
    }

    if (mounted) {
      setState(() => _saving = false);
    }
  }

  Future<void> _deletePackage(String id) async {
    setState(() {
      _packages.removeWhere(
        (item) => item['id']?.toString() == id,
      );
    });

    await _savePackages();

    if (mounted) _showMessage('Production package deleted.');
  }

  void _showPackage(Map<String, dynamic> package) {
    final scenes = (package['scenes'] as List?) ?? [];
    final characters = (package['characters'] as List?) ?? [];

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          '${package['storyTitle'] ?? 'Story'} '
          '- Episode ${package['episodeNumber'] ?? 1}',
        ),
        content: SizedBox(
          width: 420,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _detail('Status', package['status']),
                _detail('Language', package['language']),
                _detail('Style', package['style']),
                _detail('Scenes', package['sceneCount']),
                _detail('Characters', package['characterCount']),
                _detail(
                  'Estimated duration',
                  '${package['estimatedDurationSeconds'] ?? 0} seconds',
                ),
                const SizedBox(height: 14),
                const Text(
                  'SCENE ORDER',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (int i = 0; i < scenes.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      child: Text('${i + 1}'),
                    ),
                    title: Text(
                      scenes[i] is Map
                          ? scenes[i]['name']?.toString() ?? 'Scene'
                          : 'Scene',
                    ),
                    subtitle: Text(
                      scenes[i] is Map
                          ? scenes[i]['duration']?.toString() ?? ''
                          : '',
                    ),
                  ),
                const SizedBox(height: 12),
                const Text(
                  'CHARACTERS',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                for (final character in characters)
                  if (character is Map)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.person),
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
      ),
    );
  }

  Widget _detail(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(value?.toString() ?? ''),
        ],
      ),
    );
  }

  Widget _section(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 15,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildStorySelector() {
    if (_stories.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'No saved stories found. Create a story first.',
          ),
        ),
      );
    }

    final valid = _stories.any(
      (item) => item['id']?.toString() == _storyId,
    );

    return DropdownButtonFormField<String>(
      value: valid ? _storyId : null,
      isExpanded: true,
      decoration: const InputDecoration(
        labelText: 'Select Story',
        border: OutlineInputBorder(),
      ),
      items: _stories.map((story) {
        return DropdownMenuItem<String>(
          value: story['id']?.toString() ?? '',
          child: Text(
            story['title']?.toString() ?? 'Untitled Story',
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
      onChanged: _selectStory,
    );
  }

  Widget _buildEpisodeSelector() {
    if (_story == null) return const SizedBox.shrink();

    return DropdownButtonFormField<int>(
      value: _episode,
      decoration: const InputDecoration(
        labelText: 'Select Episode',
        border: OutlineInputBorder(),
      ),
      items: List.generate(
        _episodeCount,
        (index) => DropdownMenuItem<int>(
          value: index + 1,
          child: Text('Episode ${index + 1}'),
        ),
      ),
      onChanged: _selectEpisode,
    );
  }

  Widget _buildScenes() {
    final scenes = _episodeScenes;

    if (scenes.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text(
            'No scenes linked to this episode yet. '
            'Create scenes in Scene Creation Engine first.',
          ),
        ),
      );
    }

    return Column(
      children: [
        for (int index = 0; index < scenes.length; index++)
          Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: CircleAvatar(
                child: Text('${index + 1}'),
              ),
              title: Text(
                scenes[index]['name']?.toString() ?? 'Untitled Scene',
              ),
              subtitle: Text(
                '${scenes[index]['location'] ?? 'No location'}'
                ' • ${scenes[index]['duration'] ?? ''}'
                '\n${((scenes[index]['characters'] as List?) ?? []).length}'
                ' characters',
              ),
              isThreeLine: true,
              trailing: SizedBox(
                width: 88,
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Move up',
                      onPressed: index == 0
                          ? null
                          : () => _moveScene(index, -1),
                      icon: const Icon(Icons.arrow_upward),
                    ),
                    IconButton(
                      tooltip: 'Move down',
                      onPressed: index == scenes.length - 1
                          ? null
                          : () => _moveScene(index, 1),
                      icon: const Icon(Icons.arrow_downward),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildPackages() {
    if (_packages.isEmpty) {
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(18),
          child: Text('No episode packages prepared yet.'),
        ),
      );
    }

    return Column(
      children: [
        for (final package in _packages)
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                child: Icon(Icons.video_library_outlined),
              ),
              title: Text(
                '${package['storyTitle'] ?? 'Story'}'
                ' - Episode ${package['episodeNumber'] ?? 1}',
              ),
              subtitle: Text(
                '${package['sceneCount'] ?? 0} scenes'
                ' • ${package['characterCount'] ?? 0} characters'
                '\n${package['status'] ?? 'Prepared'}',
              ),
              isThreeLine: true,
              onTap: () => _showPackage(package),
              trailing: PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'view') {
                    _showPackage(package);
                  } else if (value == 'delete') {
                    _deletePackage(package['id']?.toString() ?? '');
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: 'view',
                    child: Text('View package'),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete package'),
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

    final scenes = _episodeScenes;

    return Scaffold(
      appBar: AppBar(
        title: const Text('EPISODE PRODUCTION MANAGER'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: () async {
              setState(() => _loading = true);
              await _loadData();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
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
                Icon(Icons.video_collection_outlined, size: 38),
                SizedBox(height: 12),
                Text(
                  'PREPARE YOUR CARTOON EPISODE',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Organize scenes, characters and scene order '
                  'before sending an episode to production.',
                ),
              ],
            ),
          ),

          _section('1. SELECT YOUR STORY'),
          _buildStorySelector(),

          _section('2. SELECT EPISODE'),
          _buildEpisodeSelector(),

          if (_story != null) ...[
            _section('3. EPISODE SUMMARY'),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _story!['title']?.toString() ?? '',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 17,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text('Episode: $_episode of $_episodeCount'),
                    Text('Scenes: ${scenes.length}'),
                    Text(
                      'Characters: ${{
                        for (final scene in scenes)
                          for (final character
                              in ((scene['characters'] as List?) ?? []))
                            if (character is Map)
                              character['id']?.toString() ??
                                  character['name']?.toString() ??
                                  ''
                      }.where((id) => id.isNotEmpty).toSet().length}',
                    ),
                    Text('Estimated scene duration: $_totalSeconds seconds'),
                  ],
                ),
              ),
            ),

            _section('4. ARRANGE SCENE ORDER'),
            _buildScenes(),

            const SizedBox(height: 18),

            FilledButton.icon(
              onPressed: _saving ? null : _prepareEpisode,
              icon: const Icon(Icons.check_circle_outline),
              label: Text(
                _saving
                    ? 'PREPARING...'
                    : 'PREPARE EPISODE PACKAGE',
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(55),
              ),
            ),
          ],

          const Card(
            margin: EdgeInsets.only(top: 18),
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'PRODUCTION STATUS: This manager organizes and '
                'saves an episode production package locally. '
                'It does not yet generate voices, subtitles, '
                'animation or an MP4 video.',
                style: TextStyle(height: 1.5),
              ),
            ),
          ),

          _section('5. PREPARED EPISODES'),
          _buildPackages(),

          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
