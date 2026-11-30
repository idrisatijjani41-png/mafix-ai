import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MafixAudioToCartoonScreen extends StatefulWidget {
  const MafixAudioToCartoonScreen({super.key});

  @override
  State<MafixAudioToCartoonScreen> createState() =>
      _MafixAudioToCartoonScreenState();
}

class _MafixAudioToCartoonScreenState
    extends State<MafixAudioToCartoonScreen> {
  static const String _charactersKey = 'mafix_created_characters_v1';
  static const String _jobsKey = 'mafix_audio_cartoon_jobs_v1';

  PlatformFile? _audio;

  List<Map<String, dynamic>> _characters = [];

  final Map<int, String> _speakerCharacters = {};

  int _speakerCount = 1;

  String _aspectRatio = '9:16 Portrait';
  String _subtitleLanguage = 'English';

  bool _subtitles = true;
  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _loadCharacters();
  }

  Future<void> _loadCharacters() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_charactersKey);

      final items = <Map<String, dynamic>>[];

      if (raw != null) {
        final decoded = jsonDecode(raw);

        if (decoded is List) {
          for (final item in decoded) {
            if (item is Map) {
              final character = Map<String, dynamic>.from(item);

              final id = character['id']?.toString() ?? '';
              final name = character['name']?.toString() ?? '';

              if (id.isNotEmpty && name.isNotEmpty) {
                items.add(character);
              }
            }
          }
        }
      }

      if (!mounted) return;

      setState(() {
        _characters = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _characters = [];
        _loading = false;
      });

      _message('Could not load character library: $e');
    }
  }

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
        _message(
          'Could not access this audio file. Choose another.',
        );
        return;
      }

      setState(() {
        _audio = file;
      });
    } catch (e) {
      _message('Audio selection failed: $e');
    }
  }

  void _message(String value) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  // Returns characters that have not been assigned
  // to another speaker.
  List<Map<String, dynamic>> _availableCharactersForSpeaker(
    int speaker,
  ) {
    return _characters.where((character) {
      final id = character['id']?.toString() ?? '';

      final assignedToAnotherSpeaker =
          _speakerCharacters.entries.any(
        (entry) =>
            entry.key != speaker && entry.value == id,
      );

      return !assignedToAnotherSpeaker;
    }).toList();
  }

  bool _allSpeakersHaveDifferentCharacters() {
    final selectedIds = <String>[];

    for (var speaker = 1; speaker <= _speakerCount; speaker++) {
      final id = _speakerCharacters[speaker];

      if (id == null || id.isEmpty) {
        return false;
      }

      if (selectedIds.contains(id)) {
        return false;
      }

      selectedIds.add(id);
    }

    return true;
  }

  Future<void> _saveGenerationRequest() async {
    final audio = _audio;

    if (audio == null || audio.path == null) {
      _message('Upload an audio recording first.');
      return;
    }

    if (_characters.isEmpty) {
      _message('Create at least one cartoon character first.');
      return;
    }

    for (var speaker = 1; speaker <= _speakerCount; speaker++) {
      final id = _speakerCharacters[speaker];

      if (id == null || id.isEmpty) {
        _message(
          'Choose a different cartoon character for Speaker $speaker.',
        );
        return;
      }

      final exists = _characters.any(
        (character) => character['id']?.toString() == id,
      );

      if (!exists) {
        _message(
          'The selected character for Speaker $speaker no longer exists.',
        );
        return;
      }
    }

    if (!_allSpeakersHaveDifferentCharacters()) {
      _message(
        'Every speaker must have a different cartoon character.',
      );
      return;
    }

    setState(() => _saving = true);

    try {
      final prefs = await SharedPreferences.getInstance();

      final raw = prefs.getString(_jobsKey);

      final jobs = <Map<String, dynamic>>[];

      if (raw != null) {
        try {
          final decoded = jsonDecode(raw);

          if (decoded is List) {
            for (final item in decoded) {
              if (item is Map) {
                jobs.add(Map<String, dynamic>.from(item));
              }
            }
          }
        } catch (_) {}
      }

      final mapping = <String, dynamic>{};

      for (var speaker = 1; speaker <= _speakerCount; speaker++) {
        final id = _speakerCharacters[speaker]!;

        final character = _characters.firstWhere(
          (item) => item['id']?.toString() == id,
          orElse: () => <String, dynamic>{},
        );

        mapping['speaker$speaker'] = {
          'speakerNumber': speaker,
          'characterId': id,
          'characterName':
              character['name']?.toString() ?? 'Character',
          'characterData': character,
        };
      }

      final now = DateTime.now();

      jobs.insert(0, {
        'id': now.microsecondsSinceEpoch.toString(),
        'audioName': audio.name,
        'audioPath': audio.path,
        'audioSizeBytes': audio.size,
        'speakerCount': _speakerCount,
        'speakerCharacters': mapping,
        'aspectRatio': _aspectRatio,
        'subtitlesEnabled': _subtitles,
        'subtitleLanguage': _subtitleLanguage,
        'createdAt': now.toIso8601String(),
        'status': 'Waiting for AI backend connection',
        'note':
            'Local request only. Audio has not been uploaded or rendered.',
      });

      await prefs.setString(_jobsKey, jsonEncode(jobs));

      _message(
        'Generation request saved. Video rendering is not connected yet.',
      );
    } catch (e) {
      _message('Could not save request: $e');
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  Widget _sectionTitle(String title) {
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

  Widget _speakerPicker(int speaker) {
    final availableCharacters =
        _availableCharactersForSpeaker(speaker);

    final selectedId = _speakerCharacters[speaker];

    // Dropdown value must exist in its available items.
    // This also handles old saved duplicate assignments safely.
    final validSelectedId = availableCharacters.any(
      (character) =>
          character['id']?.toString() == selectedId,
    )
        ? selectedId
        : null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: DropdownButtonFormField<String>(
        value: validSelectedId,
        isExpanded: true,
        decoration: InputDecoration(
          labelText: 'Cartoon character for Speaker $speaker',
          border: const OutlineInputBorder(),
        ),
        items: availableCharacters.map((character) {
          final id = character['id']?.toString() ?? '';

          final name =
              character['name']?.toString() ??
                  'Unnamed character';

          return DropdownMenuItem<String>(
            value: id,
            child: Text(
              name,
              overflow: TextOverflow.ellipsis,
            ),
          );
        }).toList(),
        onChanged: availableCharacters.isEmpty
            ? null
            : (value) {
                setState(() {
                  if (value == null) {
                    _speakerCharacters.remove(speaker);
                  } else {
                    _speakerCharacters[speaker] = value;
                  }
                });
              },
      ),
    );
  }

  Widget _characterAssignmentInfo() {
    final availableCount = _characters.length;

    if (availableCount < _speakerCount) {
      return Card(
        color: Theme.of(context).colorScheme.errorContainer,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(
            'You selected $_speakerCount speakers, but your '
            'library contains only $availableCount different '
            'characters. Create at least '
            '${_speakerCount - availableCount} more character(s) '
            'to give every speaker a different character.',
            style: TextStyle(
              color: Theme.of(context)
                  .colorScheme
                  .onErrorContainer,
              height: 1.4,
            ),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Text(
          'Each speaker must have a unique cartoon character. '
          'A character already assigned to another speaker '
          'will not appear in the other speaker lists.',
          style: const TextStyle(height: 1.4),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('AUDIO-TO-CARTOON VIDEO'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .primaryContainer,
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.graphic_eq, size: 34),
                SizedBox(height: 10),
                Text(
                  'TURN A RECORDING INTO A CARTOON',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 17,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Choose an audio recording, assign cartoon '
                  'characters to the speakers and prepare a '
                  'lip-sync video request.',
                ),
              ],
            ),
          ),

          _sectionTitle('1. UPLOAD AUDIO FROM YOUR PHONE'),

          OutlinedButton.icon(
            onPressed: _pickAudio,
            icon: const Icon(Icons.audio_file),
            label: const Text('CHOOSE AUDIO FILE'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),

          if (_audio != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.music_note),
                title: Text(
                  _audio!.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                subtitle: Text(_formatSize(_audio!.size)),
                trailing: IconButton(
                  tooltip: 'Remove audio',
                  onPressed: () {
                    setState(() => _audio = null);
                  },
                  icon: const Icon(Icons.close),
                ),
              ),
            ),

          const Text(
            'Supported: MP3, WAV, M4A, AAC, OGG and FLAC.',
            style: TextStyle(fontSize: 12),
          ),

          _sectionTitle('2. NUMBER OF SPEAKERS'),

          DropdownButtonFormField<int>(
            value: _speakerCount,
            decoration: const InputDecoration(
              labelText:
                  'How many different speakers are in the audio?',
              border: OutlineInputBorder(),
            ),
            items: List.generate(7, (index) => index + 1)
                .map(
                  (number) => DropdownMenuItem<int>(
                    value: number,
                    child: Text(
                      '$number speaker${number == 1 ? '' : 's'}',
                    ),
                  ),
                )
                .toList(),
            onChanged: (value) {
              setState(() {
                _speakerCount = value ?? 1;

                _speakerCharacters.removeWhere(
                  (key, _) => key > _speakerCount,
                );
              });
            },
          ),

          _sectionTitle('3. ASSIGN CARTOON CHARACTERS'),

          if (_characters.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Your character library is empty. '
                      'Create characters first.',
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonal(
                      onPressed: _loadCharacters,
                      child: const Text(
                        'REFRESH CHARACTER LIBRARY',
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _characterAssignmentInfo(),

            const SizedBox(height: 8),

            for (var speaker = 1;
                speaker <= _speakerCount;
                speaker++)
              _speakerPicker(speaker),

            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: _loadCharacters,
                icon: const Icon(Icons.refresh),
                label: const Text('REFRESH CHARACTER LIBRARY'),
              ),
            ),
          ],

          _sectionTitle('4. VIDEO SETTINGS'),

          DropdownButtonFormField<String>(
            value: _aspectRatio,
            decoration: const InputDecoration(
              labelText: 'Video format',
              border: OutlineInputBorder(),
            ),
            items: const [
              DropdownMenuItem(
                value: '9:16 Portrait',
                child: Text('9:16 Portrait (Reels)'),
              ),
              DropdownMenuItem(
                value: '16:9 Landscape',
                child: Text('16:9 Landscape'),
              ),
              DropdownMenuItem(
                value: '1:1 Square',
                child: Text('1:1 Square'),
              ),
            ],
            onChanged: (value) {
              setState(() {
                _aspectRatio = value ?? '9:16 Portrait';
              });
            },
          ),

          const SizedBox(height: 14),

          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Generate subtitles'),
            value: _subtitles,
            onChanged: (value) {
              setState(() => _subtitles = value);
            },
          ),

          if (_subtitles)
            DropdownButtonFormField<String>(
              value: _subtitleLanguage,
              decoration: const InputDecoration(
                labelText: 'Subtitle language',
                border: OutlineInputBorder(),
              ),
              items: const [
                'English',
                'Hausa',
                'French',
                'Arabic',
                'Spanish',
              ].map((language) {
                return DropdownMenuItem<String>(
                  value: language,
                  child: Text(language),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _subtitleLanguage = value ?? 'English';
                });
              },
            ),

          _sectionTitle('5. GENERATE CARTOON VIDEO'),

          const Card(
            child: Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Important: this screen currently prepares and '
                'saves your request on this phone. Automatic speech '
                'recognition, speaker detection, lip-sync animation, '
                'audio upload and MP4 rendering still need backend '
                'and rendering-service integration. No video is '
                'generated yet.',
                style: TextStyle(height: 1.4),
              ),
            ),
          ),

          const SizedBox(height: 12),

          FilledButton.icon(
            onPressed: _saving ? null : _saveGenerationRequest,
            icon: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Icon(Icons.movie_creation_outlined),
            label: Text(
              _saving
                  ? 'SAVING REQUEST...'
                  : 'PREPARE GENERATE VIDEO REQUEST',
            ),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(54),
            ),
          ),

          const SizedBox(height: 18),
        ],
      ),
    );
  }
}
