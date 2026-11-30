import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MafixCompleteVideoProductionScreen extends StatefulWidget {
  const MafixCompleteVideoProductionScreen({super.key});

  @override
  State<MafixCompleteVideoProductionScreen> createState() =>
      _MafixCompleteVideoProductionScreenState();
}

class _MafixCompleteVideoProductionScreenState
    extends State<MafixCompleteVideoProductionScreen>
    with SingleTickerProviderStateMixin {
  static const String _characterKey = 'mafix_created_characters_v1';
  static const String _storyKey = 'mafix_automatic_story_jobs_v1';
  static const String _sceneKey = 'mafix_created_scenes_v1';
  static const String _audioKey = 'mafix_audio_cartoon_jobs_v1';
  static const String _lipSyncKey = 'mafix_lip_sync_timelines_v1';
  static const String _packageKey =
      'mafix_episode_production_packages_v1';
  static const String _renderKey = 'mafix_video_render_jobs_v1';

  late TabController _tabs;

  bool _loading = true;
  bool _saving = false;

  List<Map<String, dynamic>> _characters = [];
  List<Map<String, dynamic>> _stories = [];
  List<Map<String, dynamic>> _scenes = [];
  List<Map<String, dynamic>> _audioJobs = [];
  List<Map<String, dynamic>> _lipSyncJobs = [];
  List<Map<String, dynamic>> _packages = [];
  List<Map<String, dynamic>> _renderJobs = [];

  final _storyTitle = TextEditingController();
  final _storyPrompt = TextEditingController();
  final _storyNotes = TextEditingController();

  final _audioStart = TextEditingController();
  final _audioEnd = TextEditingController();
  final _audioDialogue = TextEditingController();

  final _renderName = TextEditingController();

  final _selectedStoryCharacters = <String>{};

  PlatformFile? _audioFile;

  String _episodeCount = '7';
  String _language = 'English';
  String _style = 'Educational Comedy';
  String _duration = '1–2 minutes';

  String _speakerCount = '1';
  String _selectedAudioJob = '';
  String _selectedSpeaker = '1';
  String _selectedLipCharacter = '';
  String _mouthShape = 'Open';
  String _lipSyncNote = '';

  String _selectedPackage = '';
  String _aspectRatio = '9:16 Portrait';
  String _resolution = '1080p';
  String _frameRate = '30 FPS';

  bool _renderSubtitles = true;
  bool _renderAudio = true;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 5, vsync: this);
    _loadAll();
  }

  @override
  void dispose() {
    _tabs.dispose();
    _storyTitle.dispose();
    _storyPrompt.dispose();
    _storyNotes.dispose();
    _audioStart.dispose();
    _audioEnd.dispose();
    _audioDialogue.dispose();
    _renderName.dispose();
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

  Future<void> _writeList(
    String key,
    List<Map<String, dynamic>> value,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  Future<void> _loadAll() async {
    final results = await Future.wait([
      _readList(_characterKey),
      _readList(_storyKey),
      _readList(_sceneKey),
      _readList(_audioKey),
      _readList(_lipSyncKey),
      _readList(_packageKey),
      _readList(_renderKey),
    ]);

    if (!mounted) return;

    setState(() {
      _characters = results[0];
      _stories = results[1];
      _scenes = results[2];
      _audioJobs = results[3];
      _lipSyncJobs = results[4];
      _packages = results[5];
      _renderJobs = results[6];

      _loading = false;
    });
  }

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

  String _characterName(Map<String, dynamic> character) {
    return character['name']?.toString() ?? 'Unnamed Character';
  }

  Map<String, dynamic>? _findCharacter(String id) {
    for (final character in _characters) {
      if (character['id']?.toString() == id) {
        return character;
      }
    }
    return null;
  }

  Map<String, dynamic>? _findAudioJob(String id) {
    for (final job in _audioJobs) {
      if (job['id']?.toString() == id) return job;
    }
    return null;
  }

  Map<String, dynamic>? _findPackage(String id) {
    for (final item in _packages) {
      if (item['id']?.toString() == id) return item;
    }
    return null;
  }

  // ==========================================================
  // 1. AUTOMATIC STORY PLANNER
  // ==========================================================

  Future<void> _createStory() async {
    if (_storyTitle.text.trim().isEmpty ||
        _storyPrompt.text.trim().isEmpty) {
      _message('Enter a story title and story prompt.');
      return;
    }

    setState(() => _saving = true);

    try {
      final selected = _characters.where((character) {
        return _selectedStoryCharacters.contains(
          character['id']?.toString() ?? '',
        );
      }).map((item) => Map<String, dynamic>.from(item)).toList();

      final story = <String, dynamic>{
        'id': _newId(),
        'title': _storyTitle.text.trim(),
        'prompt': _storyPrompt.text.trim(),
        'episodeCount': int.parse(_episodeCount),
        'language': _language,
        'style': _style,
        'duration': _duration,
        'selectedCharacters': selected,
        'selectedCharacterCount': selected.length,
        'productionNotes': _storyNotes.text.trim(),
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Story Plan Saved - Awaiting AI Generation',
        'generationMode': 'Local Planning',
      };

      _stories.insert(0, story);
      await _writeList(_storyKey, _stories);

      _storyTitle.clear();
      _storyPrompt.clear();
      _storyNotes.clear();
      _selectedStoryCharacters.clear();

      _message(
        'Story plan saved. Actual AI story writing needs backend.',
      );
    } catch (e) {
      _message('Could not save story: $e');
    }

    if (mounted) setState(() => _saving = false);
  }

  Widget _storyPlanner() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _header(
          'AUTOMATIC STORY PLANNER',
          'Prepare stories, characters and episode plans.',
          Icons.auto_awesome,
        ),
        _field(
          _storyTitle,
          'Story Title',
          'Enter story title',
        ),
        const SizedBox(height: 12),
        _field(
          _storyPrompt,
          'Story Prompt',
          'Describe the story you want to create...',
          maxLines: 5,
        ),
        const SizedBox(height: 12),
        _field(
          _storyNotes,
          'Production Notes',
          'Additional story instructions (optional)',
          maxLines: 3,
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Number of Episodes',
          value: _episodeCount,
          values: const ['1', '2', '3', '5', '7'],
          onChanged: (value) {
            if (value != null) {
              setState(() => _episodeCount = value);
            }
          },
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Language',
          value: _language,
          values: const [
            'English',
            'Hausa',
            'French',
            'Arabic',
            'Spanish',
          ],
          onChanged: (value) {
            if (value != null) setState(() => _language = value);
          },
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Story Style',
          value: _style,
          values: const [
            'Educational Comedy',
            'School Comedy',
            'Moral Story',
            'Crime Awareness',
            'Courtroom Drama',
            'Public Safety',
            'Political Education',
            'Adventure',
          ],
          onChanged: (value) {
            if (value != null) setState(() => _style = value);
          },
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Episode Duration',
          value: _duration,
          values: const [
            '30 seconds',
            '1 minute',
            '1–2 minutes',
            '3 minutes',
            '5 minutes',
          ],
          onChanged: (value) {
            if (value != null) setState(() => _duration = value);
          },
        ),
        _sectionTitle('SELECT STORY CHARACTERS'),
        if (_characters.isEmpty)
          _empty('Create characters in Character Creation Engine first.')
        else
          ..._characters.map((character) {
            final id = character['id']?.toString() ?? '';
            return CheckboxListTile(
              value: _selectedStoryCharacters.contains(id),
              title: Text(_characterName(character)),
              subtitle: Text(character['type']?.toString() ?? ''),
              onChanged: (value) {
                setState(() {
                  if (value == true) {
                    _selectedStoryCharacters.add(id);
                  } else {
                    _selectedStoryCharacters.remove(id);
                  }
                });
              },
            );
          }),
        const SizedBox(height: 12),
        _primaryButton(
          'SAVE STORY PLAN',
          Icons.save,
          _saving ? null : _createStory,
        ),
        _sectionTitle('SAVED STORY PLANS'),
        if (_stories.isEmpty)
          _empty('No story plans saved yet.')
        else
          ..._stories.map((story) => Card(
                child: ListTile(
                  leading: const Icon(Icons.menu_book),
                  title: Text(story['title']?.toString() ?? 'Story'),
                  subtitle: Text(
                    '${story['episodeCount'] ?? 1} episodes • '
                    '${story['status'] ?? 'Saved'}',
                  ),
                  isThreeLine: true,
                ),
              )),
        _notice(
          'This planner saves story requests and episode settings. '
          'AI script generation and automatic dialogue writing '
          'require an AI backend.',
        ),
      ],
    );
  }

  // ==========================================================
  // 2. AUDIO-TO-CARTOON
  // ==========================================================

  Future<void> _pickAudio() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'mp3',
          'wav',
          'm4a',
          'aac',
          'ogg',
          'flac',
        ],
        allowMultiple: false,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;

      if (file.path == null || file.path!.isEmpty) {
        _message('Could not access this audio file.');
        return;
      }

      setState(() => _audioFile = file);
    } catch (e) {
      _message('Audio selection failed: $e');
    }
  }

  Future<void> _saveAudioJob() async {
    final audio = _audioFile;

    if (audio == null || audio.path == null) {
      _message('Select an audio file first.');
      return;
    }

    if (_characters.isEmpty) {
      _message('Create at least one character first.');
      return;
    }

    setState(() => _saving = true);

    try {
      final speakerCount = int.parse(_speakerCount);

      final job = <String, dynamic>{
        'id': _newId(),
        'audioName': audio.name,
        'audioPath': audio.path,
        'audioSizeBytes': audio.size,
        'speakerCount': speakerCount,
        'speakerCharacters': <String, dynamic>{},
        'aspectRatio': _aspectRatio,
        'subtitlesEnabled': true,
        'subtitleLanguage': _language,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Waiting for AI backend connection',
        'note': 'Local request only. No video has been rendered.',
      };

      _audioJobs.insert(0, job);
      await _writeList(_audioKey, _audioJobs);

      _audioFile = null;

      _message('Audio-to-Cartoon request saved.');
    } catch (e) {
      _message('Could not save audio request: $e');
    }

    if (mounted) setState(() => _saving = false);
  }

  Future<void> _assignSpeaker(
    String jobId,
    int speaker,
    String characterId,
  ) async {
    final index = _audioJobs.indexWhere(
      (item) => item['id']?.toString() == jobId,
    );

    if (index < 0) return;

    final mapping = Map<String, dynamic>.from(
      (_audioJobs[index]['speakerCharacters'] as Map?) ?? {},
    );

    final character = _findCharacter(characterId);

    mapping['speaker$speaker'] = {
      'characterId': characterId,
      'characterName': character == null
          ? 'Character'
          : _characterName(character),
    };

    setState(() {
      _audioJobs[index]['speakerCharacters'] = mapping;
    });

    await _writeList(_audioKey, _audioJobs);
  }

  Widget _audioToCartoon() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _header(
          'AUDIO-TO-CARTOON',
          'Use your own audio and assign cartoon characters.',
          Icons.graphic_eq,
        ),
        OutlinedButton.icon(
          onPressed: _pickAudio,
          icon: const Icon(Icons.audio_file),
          label: const Text('SELECT AUDIO FROM PHONE'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(52),
          ),
        ),
        if (_audioFile != null)
          Card(
            child: ListTile(
              leading: const Icon(Icons.music_note),
              title: Text(_audioFile!.name),
              subtitle: Text(
                '${(_audioFile!.size / 1024).toStringAsFixed(1)} KB',
              ),
              trailing: IconButton(
                onPressed: () => setState(() => _audioFile = null),
                icon: const Icon(Icons.close),
              ),
            ),
          ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Number of Speakers',
          value: _speakerCount,
          values: const ['1', '2', '3', '4', '5', '6'],
          onChanged: (value) {
            if (value != null) setState(() => _speakerCount = value);
          },
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Video Format',
          value: _aspectRatio,
          values: const [
            '9:16 Portrait',
            '16:9 Landscape',
            '1:1 Square',
          ],
          onChanged: (value) {
            if (value != null) setState(() => _aspectRatio = value);
          },
        ),
        const SizedBox(height: 12),
        _primaryButton(
          'SAVE AUDIO GENERATION REQUEST',
          Icons.save,
          _saving ? null : _saveAudioJob,
        ),
        _sectionTitle('AUDIO JOBS'),
        if (_audioJobs.isEmpty)
          _empty('No audio jobs yet.')
        else
          ..._audioJobs.map((job) {
            final id = job['id']?.toString() ?? '';
            final count = int.tryParse(
                  job['speakerCount']?.toString() ?? '1',
                ) ??
                1;

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.audio_file),
                      title: Text(
                        job['audioName']?.toString() ?? 'Audio',
                      ),
                      subtitle: Text(
                        job['status']?.toString() ?? '',
                      ),
                    ),
                    const Text(
                      'ASSIGN CHARACTERS TO SPEAKERS',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    for (int i = 1; i <= count; i++)
                      DropdownButtonFormField<String>(
                        value: _validCharacterId(
                          _speakerCharacterId(job, i),
                        ),
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: 'Speaker $i',
                        ),
                        items: _characters.map((character) {
                          final characterId =
                              character['id']?.toString() ?? '';

                          return DropdownMenuItem<String>(
                            value: characterId,
                            child: Text(_characterName(character)),
                          );
                        }).toList(),
                        onChanged: (value) {
                          if (value != null) {
                            _assignSpeaker(id, i, value);
                          }
                        },
                      ),
                  ],
                ),
              ),
            );
          }),
        _notice(
          'Audio selection and speaker assignments are saved locally. '
          'Automatic speech detection, voice separation, lip-sync '
          'and video generation need backend processing.',
        ),
      ],
    );
  }

  String _speakerCharacterId(Map<String, dynamic> job, int speaker) {
    final mapping = job['speakerCharacters'];

    if (mapping is Map) {
      final entry = mapping['speaker$speaker'];
      if (entry is Map) {
        return entry['characterId']?.toString() ?? '';
      }
    }

    return '';
  }

  String? _validCharacterId(String id) {
    if (id.isEmpty) return null;

    if (_characters.any(
      (character) => character['id']?.toString() == id,
    )) {
      return id;
    }

    return null;
  }

  // ==========================================================
  // 3. LIP-SYNC EDITOR
  // ==========================================================

  Future<void> _saveLipSyncCue() async {
    if (_selectedAudioJob.isEmpty) {
      _message('Select an audio job first.');
      return;
    }

    final audioJob = _findAudioJob(_selectedAudioJob);

    if (audioJob == null) {
      _message('Audio job not found.');
      return;
    }

    if (_selectedLipCharacter.isEmpty) {
      _message('Select a character first.');
      return;
    }

    final start = double.tryParse(_audioStart.text.trim());
    final end = double.tryParse(_audioEnd.text.trim());

    if (start == null || end == null || start < 0 || end <= start) {
      _message('Enter valid start and end times in seconds.');
      return;
    }

    final cue = <String, dynamic>{
      'id': _newId(),
      'audioJobId': _selectedAudioJob,
      'speaker': _selectedSpeaker,
      'characterId': _selectedLipCharacter,
      'characterName': _characterName(
        _findCharacter(_selectedLipCharacter)!,
      ),
      'startSeconds': start,
      'endSeconds': end,
      'mouthShape': _mouthShape,
      'dialogue': _audioDialogue.text.trim(),
      'createdAt': DateTime.now().toIso8601String(),
    };

    final timeline = <String, dynamic>{
      'id': cue['id'],
      'audioJobId': _selectedAudioJob,
      'speaker': _selectedSpeaker,
      'characterId': _selectedLipCharacter,
      'characterName': cue['characterName'],
      'startSeconds': start,
      'endSeconds': end,
      'mouthShape': _mouthShape,
      'dialogue': _audioDialogue.text.trim(),
    };

    _lipSyncJobs.insert(0, timeline);

    await _writeList(_lipSyncKey, _lipSyncJobs);

    _audioStart.clear();
    _audioEnd.clear();
    _audioDialogue.clear();

    _message('Lip-sync cue saved to timeline.');
    setState(() {});
  }

  Future<void> _deleteLipSyncCue(String id) async {
    _lipSyncJobs.removeWhere(
      (item) => item['id']?.toString() == id,
    );

    await _writeList(_lipSyncKey, _lipSyncJobs);

    if (mounted) setState(() {});
  }

  Widget _lipSyncEditor() {
    final audioJobs = _audioJobs;

    final selectedJob = _findAudioJob(_selectedAudioJob);

    final speakers = selectedJob == null
        ? 1
        : int.tryParse(
              selectedJob['speakerCount']?.toString() ?? '1',
            ) ??
            1;

    final filteredCues = _lipSyncJobs.where((cue) {
      return cue['audioJobId']?.toString() == _selectedAudioJob;
    }).toList()
      ..sort((a, b) {
        final first = (a['startSeconds'] as num?)?.toDouble() ?? 0;
        final second = (b['startSeconds'] as num?)?.toDouble() ?? 0;
        return first.compareTo(second);
      });

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _header(
          'LIP-SYNC EDITOR',
          'Create a manual mouth-movement timeline for speakers.',
          Icons.record_voice_over,
        ),
        if (audioJobs.isEmpty)
          _empty('Create an Audio-to-Cartoon job first.')
        else
          _dropdown<String>(
            label: 'Select Audio Job',
            value: _selectedAudioJob,
            values: audioJobs
                .map((job) => job['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList(),
            labels: audioJobs
                .map((job) => job['audioName']?.toString() ?? 'Audio')
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _selectedAudioJob = value;
                  _selectedSpeaker = '1';
                });
              }
            },
          ),
        const SizedBox(height: 12),
        if (selectedJob != null) ...[
          _dropdown<String>(
            label: 'Speaker',
            value: _selectedSpeaker,
            values: List.generate(
              speakers,
              (index) => '${index + 1}',
            ),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedSpeaker = value);
              }
            },
          ),
          const SizedBox(height: 12),
          _dropdown<String>(
            label: 'Character',
            value: _selectedLipCharacter,
            values: _characters
                .map((item) => item['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList(),
            labels: _characters
                .map(_characterName)
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedLipCharacter = value);
              }
            },
          ),
          const SizedBox(height: 12),
          _field(
            _audioStart,
            'Start Time (seconds)',
            'Example: 2.5',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          _field(
            _audioEnd,
            'End Time (seconds)',
            'Example: 4.0',
            keyboardType: TextInputType.number,
          ),
          const SizedBox(height: 12),
          _dropdown<String>(
            label: 'Mouth Shape',
            value: _mouthShape,
            values: const [
              'Closed',
              'Open',
              'Wide Open',
              'Small Open',
              'Smile',
              'Laugh',
            ],
            onChanged: (value) {
              if (value != null) setState(() => _mouthShape = value);
            },
          ),
          const SizedBox(height: 12),
          _field(
            _audioDialogue,
            'Dialogue / Sound Note',
            'Words spoken during this section (optional)',
            maxLines: 2,
          ),
          const SizedBox(height: 14),
          _primaryButton(
            'ADD LIP-SYNC TIMELINE CUE',
            Icons.add_circle_outline,
            _saveLipSyncCue,
          ),
        ],
        _sectionTitle('LIP-SYNC TIMELINE'),
        if (filteredCues.isEmpty)
          _empty('No mouth movement cues saved for this audio.')
        else
          ...filteredCues.map((cue) => Card(
                child: ListTile(
                  leading: const Icon(Icons.timeline),
                  title: Text(
                    '${cue['characterName']} • ${cue['mouthShape']}',
                  ),
                  subtitle: Text(
                    '${cue['startSeconds']}s – ${cue['endSeconds']}s'
                    '\n${cue['dialogue'] ?? ''}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    onPressed: () => _deleteLipSyncCue(
                      cue['id']?.toString() ?? '',
                    ),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              )),
        _notice(
          'This editor saves manual mouth-shape cues. '
          'It does not animate the character or synchronize '
          'mouth movements with audio automatically. That requires '
          'a connected animation and rendering engine.',
        ),
      ],
    );
  }

  // ==========================================================
  // 4. VIDEO RENDERING SETUP
  // ==========================================================

  Future<void> _saveRenderJob() async {
    if (_selectedPackage.isEmpty) {
      _message('Select an episode package first.');
      return;
    }

    final package = _findPackage(_selectedPackage);

    if (package == null) {
      _message('Episode package not found.');
      return;
    }

    final render = <String, dynamic>{
      'id': _newId(),
      'packageId': _selectedPackage,
      'renderName': _renderName.text.trim().isEmpty
          ? '${package['storyTitle'] ?? 'MAFIX'} '
              'Episode ${package['episodeNumber'] ?? 1}'
          : _renderName.text.trim(),
      'aspectRatio': _aspectRatio,
      'resolution': _resolution,
      'frameRate': _frameRate,
      'includeSubtitles': _renderSubtitles,
      'includeOriginalAudio': _renderAudio,
      'createdAt': DateTime.now().toIso8601String(),
      'status': 'Render Setup Saved - Awaiting Rendering Backend',
      'outputFormat': 'MP4',
    };

    _renderJobs.insert(0, render);
    await _writeList(_renderKey, _renderJobs);

    _renderName.clear();

    _message('Video render setup saved.');
    setState(() {});
  }

  Future<void> _deleteRenderJob(String id) async {
    _renderJobs.removeWhere(
      (item) => item['id']?.toString() == id,
    );

    await _writeList(_renderKey, _renderJobs);

    if (mounted) setState(() {});
  }

  Widget _renderSetup() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _header(
          'VIDEO RENDERING SETUP',
          'Prepare episode export settings and production options.',
          Icons.video_settings,
        ),
        if (_packages.isEmpty)
          _empty('Prepare an episode package first.')
        else
          _dropdown<String>(
            label: 'Episode Package',
            value: _selectedPackage,
            values: _packages
                .map((item) => item['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList(),
            labels: _packages.map((item) {
              return '${item['storyTitle'] ?? 'Story'} '
                  '- Episode ${item['episodeNumber'] ?? 1}';
            }).toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() => _selectedPackage = value);
              }
            },
          ),
        const SizedBox(height: 12),
        _field(
          _renderName,
          'Output Video Name',
          'Example: Smart Boy Episode 1',
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Aspect Ratio',
          value: _aspectRatio,
          values: const [
            '9:16 Portrait',
            '16:9 Landscape',
            '1:1 Square',
          ],
          onChanged: (value) {
            if (value != null) setState(() => _aspectRatio = value);
          },
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Resolution',
          value: _resolution,
          values: const ['720p', '1080p', '1440p', '4K'],
          onChanged: (value) {
            if (value != null) setState(() => _resolution = value);
          },
        ),
        const SizedBox(height: 12),
        _dropdown<String>(
          label: 'Frame Rate',
          value: _frameRate,
          values: const ['24 FPS', '25 FPS', '30 FPS', '60 FPS'],
          onChanged: (value) {
            if (value != null) setState(() => _frameRate = value);
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Include Subtitles'),
          value: _renderSubtitles,
          onChanged: (value) {
            setState(() => _renderSubtitles = value);
          },
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Include Original Audio'),
          value: _renderAudio,
          onChanged: (value) {
            setState(() => _renderAudio = value);
          },
        ),
        const SizedBox(height: 12),
        _primaryButton(
          'SAVE RENDER CONFIGURATION',
          Icons.save,
          _saveRenderJob,
        ),
        _sectionTitle('RENDER QUEUE'),
        if (_renderJobs.isEmpty)
          _empty('No render configurations saved.')
        else
          ..._renderJobs.map((job) => Card(
                child: ListTile(
                  leading: const Icon(Icons.movie_creation_outlined),
                  title: Text(
                    job['renderName']?.toString() ?? 'Video',
                  ),
                  subtitle: Text(
                    '${job['resolution']} • ${job['aspectRatio']}'
                    '\n${job['status']}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    onPressed: () => _deleteRenderJob(
                      job['id']?.toString() ?? '',
                    ),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              )),
        _notice(
          'This module prepares MP4 export settings and a render queue. '
          'It does not create an MP4 file. Video encoding, animation, '
          'audio mixing and subtitle burning require a rendering service.',
        ),
      ],
    );
  }

  // ==========================================================
  // 5. EPISODE PRODUCTION MANAGER
  // ==========================================================

  Map<String, dynamic>? _selectedStoryForEpisode;

  String _episodeStoryId = '';
  int _episodeNumber = 1;

  Map<String, dynamic>? get _episodeStory {
    for (final story in _stories) {
      if (story['id']?.toString() == _episodeStoryId) {
        return story;
      }
    }
    return null;
  }

  int get _episodeTotal {
    final value = _episodeStory?['episodeCount'];
    return value is int && value > 0 ? value : 1;
  }

  List<Map<String, dynamic>> get _currentEpisodeScenes {
    return _scenes.where((scene) {
      return scene['storyJobId']?.toString() == _episodeStoryId &&
          scene['episodeNumber'] == _episodeNumber;
    }).toList()
      ..sort((a, b) {
        final first = a['sequence'] is int
            ? a['sequence'] as int
            : 999999;
        final second = b['sequence'] is int
            ? b['sequence'] as int
            : 999999;
        return first.compareTo(second);
      });
  }

  Future<void> _prepareEpisode() async {
    final story = _episodeStory;

    if (story == null) {
      _message('Select a story first.');
      return;
    }

    final scenes = _currentEpisodeScenes;

    if (scenes.isEmpty) {
      _message('This episode has no saved scenes yet.');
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

      final totalSeconds = scenes.fold<int>(0, (total, scene) {
        final duration = scene['duration']?.toString() ?? '';
        return total + (int.tryParse(duration.split(' ').first) ?? 0);
      });

      final package = <String, dynamic>{
        'id': _newId(),
        'storyJobId': _episodeStoryId,
        'storyTitle': story['title']?.toString() ?? '',
        'storyPrompt': story['prompt']?.toString() ?? '',
        'episodeNumber': _episodeNumber,
        'episodeCount': _episodeTotal,
        'language': story['language']?.toString() ?? '',
        'style': story['style']?.toString() ?? '',
        'scenes': scenes
            .map((scene) => Map<String, dynamic>.from(scene))
            .toList(),
        'characters': characters.values.toList(),
        'sceneCount': scenes.length,
        'characterCount': characters.length,
        'estimatedDurationSeconds': totalSeconds,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Prepared - Awaiting Production',
      };

      _packages.removeWhere((item) {
        return item['storyJobId']?.toString() == _episodeStoryId &&
            item['episodeNumber'] == _episodeNumber;
      });

      _packages.insert(0, package);

      await _writeList(_packageKey, _packages);

      _message('Episode production package prepared.');
    } catch (e) {
      _message('Could not prepare episode: $e');
    }

    if (mounted) setState(() => _saving = false);
  }

  Future<void> _deletePackage(String id) async {
    _packages.removeWhere(
      (item) => item['id']?.toString() == id,
    );

    await _writeList(_packageKey, _packages);

    if (mounted) setState(() {});
  }

  Widget _episodeManager() {
    final scenes = _currentEpisodeScenes;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _header(
          'EPISODE PRODUCTION MANAGER',
          'Organize scenes and prepare complete episode packages.',
          Icons.video_collection_outlined,
        ),
        if (_stories.isEmpty)
          _empty('Create a story plan first.')
        else
          _dropdown<String>(
            label: 'Select Story',
            value: _episodeStoryId,
            values: _stories
                .map((item) => item['id']?.toString() ?? '')
                .where((id) => id.isNotEmpty)
                .toList(),
            labels: _stories
                .map((item) => item['title']?.toString() ?? 'Story')
                .toList(),
            onChanged: (value) {
              if (value != null) {
                setState(() {
                  _episodeStoryId = value;
                  _episodeNumber = 1;
                });
              }
            },
          ),
        const SizedBox(height: 12),
        if (_episodeStory != null)
          _dropdown<int>(
            label: 'Episode Number',
            value: _episodeNumber,
            values: List.generate(_episodeTotal, (i) => i + 1),
            labels: List.generate(
              _episodeTotal,
              (i) => 'Episode ${i + 1}',
            ),
            onChanged: (value) {
              if (value != null) {
                setState(() => _episodeNumber = value);
              }
            },
          ),
        if (_episodeStory != null) ...[
          _sectionTitle('EPISODE SUMMARY'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _episodeStory!['title']?.toString() ?? '',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('Episode $_episodeNumber of $_episodeTotal'),
                  Text('Scenes: ${scenes.length}'),
                  Text(
                    'Characters: ${_episodeCharacters(scenes).length}',
                  ),
                  Text(
                    'Estimated duration: ${_episodeDuration(scenes)} seconds',
                  ),
                ],
              ),
            ),
          ),
          _sectionTitle('SCENES IN THIS EPISODE'),
          if (scenes.isEmpty)
            _empty(
              'No scenes linked to this episode. '
              'Create them in Scene Creation Engine.',
            )
          else
            ...scenes.asMap().entries.map((entry) {
              final scene = entry.value;

              return Card(
                child: ListTile(
                  leading: CircleAvatar(
                    child: Text('${entry.key + 1}'),
                  ),
                  title: Text(
                    scene['name']?.toString() ?? 'Scene',
                  ),
                  subtitle: Text(
                    '${scene['location'] ?? 'No location'}'
                    ' • ${scene['duration'] ?? ''}',
                  ),
                ),
              );
            }),
          const SizedBox(height: 12),
          _primaryButton(
            'PREPARE EPISODE PACKAGE',
            Icons.check_circle_outline,
            _saving ? null : _prepareEpisode,
          ),
        ],
        _sectionTitle('PREPARED EPISODES'),
        if (_packages.isEmpty)
          _empty('No episode packages prepared.')
        else
          ..._packages.map((package) => Card(
                child: ListTile(
                  leading: const Icon(Icons.video_library),
                  title: Text(
                    '${package['storyTitle'] ?? 'Story'} '
                    '- Episode ${package['episodeNumber'] ?? 1}',
                  ),
                  subtitle: Text(
                    '${package['sceneCount'] ?? 0} scenes • '
                    '${package['characterCount'] ?? 0} characters'
                    '\n${package['status'] ?? 'Prepared'}',
                  ),
                  isThreeLine: true,
                  trailing: IconButton(
                    onPressed: () => _deletePackage(
                      package['id']?.toString() ?? '',
                    ),
                    icon: const Icon(Icons.delete_outline),
                  ),
                ),
              )),
      ],
    );
  }

  List<Map<String, dynamic>> _episodeCharacters(
    List<Map<String, dynamic>> scenes,
  ) {
    final result = <String, Map<String, dynamic>>{};

    for (final scene in scenes) {
      final list = scene['characters'];

      if (list is List) {
        for (final item in list) {
          if (item is Map) {
            final character = Map<String, dynamic>.from(item);
            final id = character['id']?.toString() ?? '';
            if (id.isNotEmpty) result[id] = character;
          }
        }
      }
    }

    return result.values.toList();
  }

  int _episodeDuration(List<Map<String, dynamic>> scenes) {
    return scenes.fold<int>(0, (total, scene) {
      final value = scene['duration']?.toString() ?? '';
      return total + (int.tryParse(value.split(' ').first) ?? 0);
    });
  }

  // ==========================================================
  // SHARED UI
  // ==========================================================

  Widget _header(String title, String subtitle, IconData icon) {
    final theme = Theme.of(context);

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 38),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            subtitle,
            style: const TextStyle(height: 1.45),
          ),
        ],
      ),
    );
  }

  Widget _field(
    TextEditingController controller,
    String label,
    String hint, {
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        border: const OutlineInputBorder(),
      ),
    );
  }

  Widget _dropdown<T>({
    required String label,
    required T value,
    required List<T> values,
    List<String>? labels,
    required ValueChanged<T?> onChanged,
  }) {
    final validValue = values.contains(value) ? value : null;

    return DropdownButtonFormField<T>(
      value: validValue,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      items: List.generate(values.length, (index) {
        return DropdownMenuItem<T>(
          value: values[index],
          child: Text(
            labels != null && index < labels.length
                ? labels[index]
                : values[index].toString(),
            overflow: TextOverflow.ellipsis,
          ),
        );
      }),
      onChanged: onChanged,
    );
  }

  Widget _primaryButton(
    String label,
    IconData icon,
    VoidCallback? action,
  ) {
    return FilledButton.icon(
      onPressed: action,
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        minimumSize: const Size.fromHeight(54),
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 10),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 15,
        ),
      ),
    );
  }

  Widget _empty(String message) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(message),
      ),
    );
  }

  Widget _notice(String message) {
    return Card(
      margin: const EdgeInsets.only(top: 18, bottom: 20),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Icon(Icons.info_outline),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(height: 1.45),
              ),
            ),
          ],
        ),
      ),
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
        title: const Text('MAFIX VIDEO PRODUCTION'),
        bottom: TabBar(
          controller: _tabs,
          isScrollable: true,
          tabs: const [
            Tab(
              icon: Icon(Icons.auto_awesome),
              text: 'Story',
            ),
            Tab(
              icon: Icon(Icons.graphic_eq),
              text: 'Audio',
            ),
            Tab(
              icon: Icon(Icons.record_voice_over),
              text: 'Lip-Sync',
            ),
            Tab(
              icon: Icon(Icons.video_settings),
              text: 'Rendering',
            ),
            Tab(
              icon: Icon(Icons.video_collection),
              text: 'Episodes',
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh data',
            onPressed: () async {
              setState(() => _loading = true);
              await _loadAll();
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: TabBarView(
        controller: _tabs,
        children: [
          _storyPlanner(),
          _audioToCartoon(),
          _lipSyncEditor(),
          _renderSetup(),
          _episodeManager(),
        ],
      ),
    );
  }
}
