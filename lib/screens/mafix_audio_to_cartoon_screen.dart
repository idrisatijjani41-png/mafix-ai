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
final prefs = await SharedPreferences.getInstance();
final raw = prefs.getString(_charactersKey);
final items = <Map<String, dynamic>>[];

if (raw != null) {
  try {
    final decoded = jsonDecode(raw);

    if (decoded is List) {
      for (final item in decoded) {
        if (item is Map) {
          items.add(Map<String, dynamic>.from(item));
        }
      }
    }
  } catch (_) {}
}

if (!mounted) return;

setState(() {
  _characters = items;
  _loading = false;
});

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
    _message('Could not access this audio file. Choose another.');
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
  if ((_speakerCharacters[speaker] ?? '').isEmpty) {
    _message('Choose a cartoon character for Speaker $speaker.');
    return;
  }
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
      'characterId': id,
      'characterName':
          character['name']?.toString() ?? 'Character',
    };
  }

  jobs.insert(0, {
    'id': DateTime.now().microsecondsSinceEpoch.toString(),
    'audioName': audio.name,
    'audioPath': audio.path,
    'audioSizeBytes': audio.size,
    'speakerCount': _speakerCount,
    'speakerCharacters': mapping,
    'aspectRatio': _aspectRatio,
    'subtitlesEnabled': _subtitles,
    'subtitleLanguage': _subtitleLanguage,
    'createdAt': DateTime.now().toIso8601String(),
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
final validId = _speakerCharacters[speaker];

final exists = _characters.any(
  (c) => c['id']?.toString() == validId,
);

return Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: DropdownButtonFormField<String>(
    value: exists ? validId : null,
    isExpanded: true,
    decoration: InputDecoration(
      labelText: 'Cartoon character for Speaker $speaker',
      border: const OutlineInputBorder(),
    ),
    items: _characters.map((character) {
      final id = character['id']?.toString() ?? '';
      final name =
          character['name']?.toString() ?? 'Unnamed character';

      return DropdownMenuItem<String>(
        value: id,
        child: Text(
          name,
          overflow: TextOverflow.ellipsis,
        ),
      );
    }).toList(),
    onChanged: (value) {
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
          color: Theme.of(context).colorScheme.primaryContainer,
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
          labelText: 'How many different speakers are in the audio?',
          border: OutlineInputBorder(),
        ),
        items: List.generate(8, (i) => i + 1)
            .map(
              (n) => DropdownMenuItem(
                value: n,
                child: Text(
                  '$n speaker${n == 1 ? '' : 's'}',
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
      else
        for (var i = 1; i <= _speakerCount; i++)
          _speakerPicker(i),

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
          ].map((v) {
            return DropdownMenuItem(
              value: v,
              child: Text(v),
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
            'Important: this screen currently prepares and saves '
            'your request on this phone. Automatic speech recognition, '
            'speaker detection, lip-sync animation, audio upload and '
            'MP4 rendering still need backend and rendering-service '
            'integration. No video is generated yet.',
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
