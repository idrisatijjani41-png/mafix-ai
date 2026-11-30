import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class MafixAiVideoEngineScreen extends StatefulWidget {
  final String projectName;
  final String initialPrompt;

  const MafixAiVideoEngineScreen({
    super.key,
    this.projectName = 'MAFIX AI VIDEO ENGINE',
    this.initialPrompt = '',
  });

  @override
  State<MafixAiVideoEngineScreen> createState() =>
      _MafixAiVideoEngineScreenState();
}

class _MafixAiVideoEngineScreenState
    extends State<MafixAiVideoEngineScreen> {
  static const String _jobsKey = 'mafix_unified_video_jobs_v1';

  final TextEditingController _promptController =
      TextEditingController();

  PlatformFile? _audioFile;

  List<Map<String, dynamic>> _jobs = [];

  bool _loading = true;
  bool _savingPrompt = false;
  bool _savingAudio = false;

  @override
  void initState() {
    super.initState();

    // Load the weekly prompt from the selected Cartoon Studio project.
    _promptController.text = widget.initialPrompt;

    _loadJobs();
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _loadJobs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_jobsKey);

      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);

        if (decoded is List) {
          _jobs = decoded
              .whereType<Map>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList();
        }
      }
    } catch (_) {
      _jobs = [];
    }

    if (!mounted) return;

    setState(() => _loading = false);
  }

  Future<void> _saveJobs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_jobsKey, jsonEncode(_jobs));
  }

  void _message(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  String _newId() =>
      DateTime.now().microsecondsSinceEpoch.toString();

  Future<void> _generateFromPrompt() async {
    final prompt = _promptController.text.trim();

    if (prompt.isEmpty) {
      _message('Please write your video prompt first.');
      return;
    }

    setState(() => _savingPrompt = true);

    try {
      final job = <String, dynamic>{
        'id': _newId(),
        'type': 'prompt',
        'projectName': widget.projectName,
        'prompt': prompt,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Saved locally — backend connection required',
        'progress': null,
        'videoUrl': null,
      };

      _jobs.insert(0, job);
      await _saveJobs();

      _promptController.clear();

      _message(
        'Prompt saved. AI processing will start after backend integration.',
      );
    } catch (e) {
      _message('Could not save prompt: $e');
    } finally {
      if (mounted) {
        setState(() => _savingPrompt = false);
      }
    }
  }

  Future<void> _pickAudio() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.audio,
        allowMultiple: false,
        withData: false,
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

  Future<void> _sendAudio() async {
    final audio = _audioFile;

    if (audio == null || audio.path == null) {
      _message('Please upload an audio file first.');
      return;
    }

    setState(() => _savingAudio = true);

    try {
      final job = <String, dynamic>{
        'id': _newId(),
        'type': 'audio',
        'projectName': widget.projectName,
        'audioName': audio.name,
        'audioPath': audio.path,
        'audioSizeBytes': audio.size,
        'createdAt': DateTime.now().toIso8601String(),
        'status': 'Saved locally — audio upload backend required',
        'progress': null,
        'videoUrl': null,
      };

      _jobs.insert(0, job);
      await _saveJobs();

      setState(() => _audioFile = null);

      _message(
        'Audio request saved. It has not yet been uploaded to an AI server.',
      );
    } catch (e) {
      _message('Could not save audio request: $e');
    } finally {
      if (mounted) {
        setState(() => _savingAudio = false);
      }
    }
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';

    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }

    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  String _formatDate(dynamic value) {
    try {
      final date = DateTime.parse(value.toString()).toLocal();

      return '${date.day}/${date.month}/${date.year} '
          '${date.hour.toString().padLeft(2, '0')}:'
          '${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Date unavailable';
    }
  }

  Widget _sectionCard({
    required IconData icon,
    required String title,
    required String description,
    required Widget child,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 18),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  backgroundColor:
                      theme.colorScheme.primaryContainer,
                  child: Icon(
                    icon,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              description,
              style: theme.textTheme.bodyMedium?.copyWith(
                height: 1.5,
              ),
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }

  Widget _promptSection() {
    return _sectionCard(
      icon: Icons.auto_awesome,
      title: 'WRITE YOUR PROMPT',
      description:
          'Describe the cartoon or video you want MAFIX AI to create. '
          'AI production will handle the story, characters, scenes, '
          'dialogue, voices and subtitles after backend integration.',
      child: Column(
        children: [
          TextField(
            controller: _promptController,
            minLines: 5,
            maxLines: 9,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText:
                  'Describe your cartoon video here...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed:
                  _savingPrompt ? null : _generateFromPrompt,
              icon: _savingPrompt
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.movie_creation),
              label: Text(
                _savingPrompt ? 'SAVING...' : 'GENERATE',
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _audioSection() {
    return _sectionCard(
      icon: Icons.graphic_eq,
      title: 'UPLOAD YOUR AUDIO',
      description:
          'Upload your recording. The planned AI workflow will '
          'identify speakers, assign cartoon characters, create '
          'lip-sync and prepare subtitles automatically.',
      child: Column(
        children: [
          OutlinedButton.icon(
            onPressed: _savingAudio ? null : _pickAudio,
            icon: const Icon(Icons.audio_file),
            label: const Text('CHOOSE AUDIO FILE'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),
          if (_audioFile != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.music_note),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Text(
                          _audioFile!.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(_formatSize(_audioFile!.size)),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () {
                      setState(() => _audioFile = null);
                    },
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _savingAudio || _audioFile == null
                  ? null
                  : _sendAudio,
              icon: _savingAudio
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                      ),
                    )
                  : const Icon(Icons.send),
              label: Text(
                _savingAudio ? 'SAVING...' : 'SEND AUDIO',
              ),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Supported audio formats depend on the phone file picker.',
            style: TextStyle(fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _statusSection() {
    return Card(
      margin: const EdgeInsets.only(bottom: 18),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.info_outline),
                SizedBox(width: 8),
                Text(
                  'PRODUCTION STATUS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'Requests are currently saved on this device. '
              'Live AI processing, real progress percentages, '
              'estimated completion time and video rendering '
              'will appear here after the production backend '
              'is connected.',
              style: TextStyle(height: 1.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _jobCard(Map<String, dynamic> job) {
    final isAudio = job['type'] == 'audio';

    final title = isAudio
        ? job['audioName']?.toString() ?? 'Audio request'
        : 'Video prompt';

    final status = job['status']?.toString() ??
        'Status unavailable';

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isAudio ? Icons.audiotrack : Icons.movie,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (!isAudio)
              Text(
                job['prompt']?.toString() ?? '',
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
              ),
            Text(
              'Created: ${_formatDate(job['createdAt'])}',
              style: const TextStyle(fontSize: 11),
            ),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Theme.of(context)
                    .colorScheme
                    .secondaryContainer,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                status,
                style: const TextStyle(fontSize: 12),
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
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.projectName),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).colorScheme.primary,
                  Theme.of(context)
                      .colorScheme
                      .primary
                      .withOpacity(0.72),
                ],
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.movie_creation_outlined,
                  color: Colors.white,
                  size: 42,
                ),
                SizedBox(height: 12),
                Text(
                  'YOUR AUTOMATIC CARTOON STUDIO',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Create cartoon videos from a simple prompt '
                  'or your own audio. MAFIX AI is designed to '
                  'handle the production workflow automatically.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          _promptSection(),
          _audioSection(),
          _statusSection(),
          Text(
            'YOUR REQUESTS',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1,
                ),
          ),
          const SizedBox(height: 10),
          if (_jobs.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Center(
                  child: Text('No production requests yet.'),
                ),
              ),
            )
          else
            ..._jobs.map(_jobCard),
          const SizedBox(height: 30),
        ],
      ),
    );
  }
}
