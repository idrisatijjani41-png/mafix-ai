import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mafix_ai_video_engine_screen.dart';

/// Cartoon Studio project manager.
/// Project and prompt data are stored locally on this device.
/// Actual cloud generation/publishing must be connected to the backend separately.
class CartoonStudioScreen extends StatefulWidget {
  const CartoonStudioScreen({super.key});

  @override
  State<CartoonStudioScreen> createState() => _CartoonStudioScreenState();
}

class _CartoonStudioScreenState extends State<CartoonStudioScreen> {
  static const String _storageKey = 'mafix_cartoon_projects_v2';
  bool _loading = true;
  List<_CartoonProject> _projects = [];

  @override
  void initState() {
    super.initState();
    _loadProjects();
  }

  List<_CharacterProfile> _defaultCharacters() => [
        _CharacterProfile(
          id: 'smart_boy',
          name: 'Smart Boy',
          role: 'Main character - intelligent student',
          age: '10 years old',
          appearance: 'A charming 10-year-old cartoon boy with a friendly, expressive face, large intelligent eyes and a confident smile.',
          hair: 'Neatly styled dark hair.',
          outfit: 'A consistent colorful school outfit. Keep the same colors and design in every episode.',
          personality: 'Extremely intelligent, curious, confident, respectful and funny.',
          voiceStyle: 'A clear, youthful English boy voice. Friendly, energetic and expressive.',
          voiceId: '',
          catchphrase: 'That is actually a very interesting question!',
          visualPrompt: 'High-quality stylized 3D animated cartoon boy, approximately 10 years old. Friendly expressive face, large intelligent eyes, confident smile, neatly styled dark hair and a consistent colorful school outfit. Maintain exactly the same face, hairstyle, proportions, clothing design and colors in every scene and episode.',
        ),
        _CharacterProfile(
          id: 'teacher',
          name: 'Teacher',
          role: 'Main character - funny school teacher',
          age: 'Approximately 40 years old',
          appearance: 'A friendly adult male cartoon teacher with an expressive face, warm smile and humorous reactions.',
          hair: 'Neatly maintained dark hair.',
          outfit: 'A consistent professional teacher outfit. Keep the same clothing style and colors in every episode.',
          personality: 'Funny, friendly, patient and educational. Often surprised by Smart Boy’s advanced questions.',
          voiceStyle: 'A warm, mature English male voice. Expressive, humorous, clear and natural.',
          voiceId: '',
          catchphrase: 'Wait... how do you know that?',
          visualPrompt: 'High-quality stylized 3D animated male school teacher, approximately 40 years old. Friendly expressive face, warm smile, neatly maintained dark hair and a consistent professional teacher outfit. Maintain exactly the same face, hairstyle, body proportions, clothing design and colors in every scene and episode.',
        ),
      ];

  _CartoonProject _defaultProject() => _CartoonProject(
        id: 'smart_boy_teacher',
        name: 'Smart Boy & The Teacher',
        description: 'Educational comedy cartoon series',
        weeklyPrompt: '',
        language: 'English',
        duration: '1–2 minutes',
        platform: 'Facebook Page',
        postingTime: '18:00',
        timezone: 'Africa/Lagos',
        autoPublish: false,
        status: 'Draft',
        createdAt: DateTime.now().toIso8601String(),
        characters: _defaultCharacters(),
      );

  Future<void> _loadProjects() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey);

      if (raw == null || raw.isEmpty) {
        _projects = [_defaultProject()];
        await _save(showMessage: false);
      } else {
        final decoded = jsonDecode(raw);

        if (decoded is List) {
          _projects = decoded
              .whereType<Map>()
              .map((e) => _CartoonProject.fromMap(
                    Map<String, dynamic>.from(e),
                    fallbackCharacters: _defaultCharacters(),
                  ))
              .toList();
        }

        if (_projects.isEmpty) {
          _projects = [_defaultProject()];
        }
      }
    } catch (_) {
      _projects = [_defaultProject()];
    }

    if (!mounted) return;

    setState(() => _loading = false);
  }

  Future<bool> _save({bool showMessage = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setString(
        _storageKey,
        jsonEncode(_projects.map((p) => p.toMap()).toList()),
      );

      if (showMessage && mounted) {
        _message('Project saved on this device.');
      }

      return true;
    } catch (_) {
      if (showMessage && mounted) {
        _message('Could not save project.');
      }

      return false;
    }
  }

  void _message(String value) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(value)),
    );
  }

  Future<void> _createProject() async {
    final result = await Navigator.push<_CartoonProject>(
      context,
      MaterialPageRoute(
        builder: (_) => _ProjectEditorScreen(
          characters: _defaultCharacters(),
        ),
      ),
    );

    if (result == null || !mounted) return;

    setState(() => _projects.insert(0, result));

    await _save();
  }

  Future<void> _editProject(_CartoonProject project) async {
    final result = await Navigator.push<_CartoonProject>(
      context,
      MaterialPageRoute(
        builder: (_) => _ProjectEditorScreen(
          project: project,
          characters: project.characters,
        ),
      ),
    );

    if (result == null || !mounted) return;

    final index = _projects.indexWhere((p) => p.id == project.id);

    if (index < 0) return;

    setState(() => _projects[index] = result);

    await _save();
  }

  Future<void> _deleteProject(_CartoonProject project) async {
    if (_projects.length <= 1) {
      _message('Keep at least one project in Cartoon Studio.');
      return;
    }

    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete project?'),
        content: Text(
          'Delete "${project.name}" and its saved prompt and character profiles from this device?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (yes != true || !mounted) return;

    setState(() => _projects.removeWhere((p) => p.id == project.id));

    await _save();
  }

  Future<void> _openProject(_CartoonProject project) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => _ProjectDashboardScreen(
          project: project,
          onChanged: (updated) async {
            final index = _projects.indexWhere((p) => p.id == updated.id);

            if (index >= 0) {
              setState(() => _projects[index] = updated);
              await _save();
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('Cartoon Studio')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cartoon Studio'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _createProject,
        icon: const Icon(Icons.add),
        label: const Text('Create Project'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [
                  scheme.primary,
                  scheme.primary.withOpacity(.72),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.movie_filter_rounded,
                  color: Colors.white,
                  size: 40,
                ),
                SizedBox(height: 14),
                Text(
                  'MAFIX AI CARTOON STUDIO',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Create separate content projects. Add one weekly prompt, then manage the seven-episode production plan from each project.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 22),

          const _Heading('MY PROJECTS'),

          const SizedBox(height: 10),

          for (final project in _projects)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: scheme.primaryContainer,
                          child: Icon(
                            Icons.video_library_outlined,
                            color: scheme.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                project.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                project.description,
                                style: TextStyle(
                                  color: scheme.onSurfaceVariant,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _editProject(project);
                            }

                            if (value == 'delete') {
                              _deleteProject(project);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit project'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete project'),
                            ),
                          ],
                        ),
                      ],
                    ),

                    const SizedBox(height: 12),

                    Wrap(
                      spacing: 7,
                      runSpacing: 7,
                      children: [
                        _Tag(project.status),
                        _Tag(
                          project.weeklyPrompt.trim().isEmpty
                              ? 'Prompt not added'
                              : 'Weekly prompt saved',
                        ),
                        _Tag('${project.characters.length} characters'),
                      ],
                    ),

                    const SizedBox(height: 12),

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () => _openProject(project),
                        icon: const Icon(Icons.settings_rounded),
                        label: const Text('OPEN PROJECT'),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          const SizedBox(height: 12),

          const _Heading('AUTOMATION PIPELINE'),

          const SizedBox(height: 8),

          const _PipelineInfo(
            icon: Icons.edit_note_rounded,
            title: '1. Weekly prompt',
            text: 'You provide one prompt covering seven daily episodes.',
          ),

          const _PipelineInfo(
            icon: Icons.auto_awesome,
            title: '2. Story and scenes',
            text: 'AI plans scripts, dialogue and scene breakdowns for each day.',
          ),

          const _PipelineInfo(
            icon: Icons.record_voice_over,
            title: '3. Consistent voices',
            text: 'Saved character voice IDs and voice settings are reused.',
          ),

          const _PipelineInfo(
            icon: Icons.subtitles,
            title: '4. Video, subtitles and metadata',
            text: 'Generate video, English subtitles, caption and hashtags.',
          ),

          const _PipelineInfo(
            icon: Icons.schedule,
            title: '5. Scheduled publishing',
            text: 'A cloud scheduler and Facebook Page connection are required for unattended posting.',
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.tertiaryContainer.withOpacity(.55),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Text(
              'Important: Projects and prompts are currently saved on this device. This screen does not yet generate videos, run while your phone is offline, or publish to Facebook. Those functions need backend workflow, cloud storage, scheduler, video/voice providers and Meta permissions.',
              style: TextStyle(
                height: 1.5,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectDashboardScreen extends StatefulWidget {
  final _CartoonProject project;
  final Future<void> Function(_CartoonProject) onChanged;

  const _ProjectDashboardScreen({
    required this.project,
    required this.onChanged,
  });

  @override
  State<_ProjectDashboardScreen> createState() =>
      _ProjectDashboardScreenState();
}

class _ProjectDashboardScreenState
    extends State<_ProjectDashboardScreen> {
  late _CartoonProject _project;
  late final TextEditingController _prompt;

  @override
  void initState() {
    super.initState();
    _project = widget.project.copy();
    _prompt = TextEditingController(text: _project.weeklyPrompt);
  }

  @override
  void dispose() {
    _prompt.dispose();
    super.dispose();
  }

  Future<void> _savePrompt() async {
    setState(() {
      _project = _project.copyWith(
        weeklyPrompt: _prompt.text.trim(),
        status: _prompt.text.trim().isEmpty ? 'Draft' : 'Prompt saved',
      );
    });

    await widget.onChanged(_project);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weekly prompt saved.')),
      );
    }
  }

  Future<void> _copyPromptTemplate() async {
    const template = 'Create 7 daily episodes for this series.\n'
        'For each episode provide: title, educational topic, 1–2 minute English script, '
        'dialogue for every character, scene-by-scene visual prompts, voice direction, '
        'English subtitles, Facebook caption and relevant hashtags.\n'
        'Keep character faces, clothing, proportions and voice identities consistent. '
        'Make every episode entertaining, accurate, family-friendly and suitable for an international audience.\n'
        'Do not publish until the video has passed review and the owner has enabled publishing.';

    await Clipboard.setData(const ClipboardData(text: template));

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Weekly prompt template copied.')),
      );
    }
  }

  Future<void> _editCharacters() async {
    final updated = await Navigator.push<List<_CharacterProfile>>(
      context,
      MaterialPageRoute(
        builder: (_) => _CharacterListEditor(
          characters: _project.characters,
        ),
      ),
    );

    if (updated == null || !mounted) return;

    setState(() => _project = _project.copyWith(characters: updated));

    await widget.onChanged(_project);
  }

  void _openVideoEngine() {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => MafixAiVideoEngineScreen(
        projectName: '${_project.name} — MAFIX AI',
        initialPrompt: _project.weeklyPrompt,
      ),
    ),
  );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_project.name),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            _project.description,
            style: TextStyle(color: scheme.onSurfaceVariant),
          ),

          // MAFIX AI VIDEO ENGINE ENTRY
          const SizedBox(height: 18),

          Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.movie_creation_outlined,
                        size: 30,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'MAFIX AI VIDEO ENGINE',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Our own cartoon production engine. Create characters, '
                    'animations, voices, subtitles and finished videos.',
                    style: TextStyle(height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _openVideoEngine,
                      icon: const Icon(Icons.play_circle_outline),
                      label: const Text('OPEN VIDEO ENGINE'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          const _Heading('WEEKLY CONTENT PROMPT'),

          const SizedBox(height: 8),

          const Text(
            'Write the instructions for all seven episodes here. You only need to prepare one weekly prompt for this project.',
            style: TextStyle(height: 1.45),
          ),

          const SizedBox(height: 10),

          TextField(
            controller: _prompt,
            minLines: 8,
            maxLines: 16,
            maxLength: 6000,
            decoration: const InputDecoration(
              hintText: 'Example: Create seven educational comedy episodes about Mathematics and Science...',
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),

          OutlinedButton.icon(
            onPressed: _copyPromptTemplate,
            icon: const Icon(Icons.copy),
            label: const Text('COPY WEEKLY PROMPT TEMPLATE'),
          ),

          const SizedBox(height: 8),

          SizedBox(
            height: 50,
            child: FilledButton.icon(
              onPressed: _savePrompt,
              icon: const Icon(Icons.save),
              label: const Text('SAVE WEEKLY PROMPT'),
            ),
          ),

          const SizedBox(height: 24),

          const _Heading('PROJECT SETTINGS'),

          const SizedBox(height: 8),

          _SettingRow(
            label: 'Language',
            value: _project.language,
          ),

          _SettingRow(
            label: 'Episode duration',
            value: _project.duration,
          ),

          _SettingRow(
            label: 'Publishing platform',
            value: _project.platform,
          ),

          _SettingRow(
            label: 'Daily posting time',
            value: '${_project.postingTime} (${_project.timezone})',
          ),

          _SettingRow(
            label: 'Auto-publish',
            value: _project.autoPublish
                ? 'Enabled (requires backend connection)'
                : 'Disabled',
          ),

          const SizedBox(height: 8),

          OutlinedButton.icon(
            onPressed: () async {
              final updated = await Navigator.push<_CartoonProject>(
                context,
                MaterialPageRoute(
                  builder: (_) => _ProjectEditorScreen(
                    project: _project,
                    characters: _project.characters,
                  ),
                ),
              );

              if (updated == null || !mounted) return;

              setState(() => _project = updated);

              await widget.onChanged(_project);
            },
            icon: const Icon(Icons.tune),
            label: const Text('EDIT PROJECT SETTINGS'),
          ),

          const SizedBox(height: 22),

          const _Heading('CHARACTER CONSISTENCY'),

          const SizedBox(height: 8),

          Text(
            '${_project.characters.length} character profiles belong to this project. Voice IDs and visual descriptions are saved separately for each project.',
          ),

          const SizedBox(height: 8),

          for (final character in _project.characters)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                child: Icon(
                  character.id == 'smart_boy'
                      ? Icons.school
                      : Icons.person,
                ),
              ),
              title: Text(character.name),
              subtitle: Text(
                'Voice ID: ${character.voiceId.isEmpty ? "Not assigned" : character.voiceId}',
              ),
            ),

          OutlinedButton.icon(
            onPressed: _editCharacters,
            icon: const Icon(Icons.people_alt_outlined),
            label: const Text('EDIT CHARACTER PROFILES'),
          ),

          const SizedBox(height: 22),

          const _Heading('SEVEN-DAY PRODUCTION BOARD'),

          const SizedBox(height: 8),

          for (var day = 1; day <= 7; day++)
            Card(
              child: ListTile(
                leading: CircleAvatar(
                  child: Text('$day'),
                ),
                title: Text('Episode $day'),
                subtitle: const Text(
                  'Waiting for cloud production workflow',
                ),
                trailing: const Icon(Icons.hourglass_empty),
              ),
            ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: scheme.secondaryContainer.withOpacity(.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'START AUTOMATION will be enabled after the secure backend workflow is implemented. Saving a prompt here does not yet start AI generation or schedule Facebook posts. This prevents the app from showing a false success status.',
              style: TextStyle(
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProjectEditorScreen extends StatefulWidget {
  final _CartoonProject? project;
  final List<_CharacterProfile> characters;

  const _ProjectEditorScreen({
    this.project,
    required this.characters,
  });

  @override
  State<_ProjectEditorScreen> createState() =>
      _ProjectEditorScreenState();
}

class _ProjectEditorScreenState extends State<_ProjectEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _postingTime;
  late final TextEditingController _timezone;

  late String _language;
  late String _duration;
  late String _platform;
  late bool _autoPublish;

  @override
  void initState() {
    super.initState();

    final p = widget.project;

    _name = TextEditingController(text: p?.name ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _postingTime = TextEditingController(text: p?.postingTime ?? '18:00');
    _timezone = TextEditingController(text: p?.timezone ?? 'Africa/Lagos');

    _language = p?.language ?? 'English';
    _duration = p?.duration ?? '1–2 minutes';
    _platform = p?.platform ?? 'Facebook Page';
    _autoPublish = p?.autoPublish ?? false;
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _postingTime.dispose();
    _timezone.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final old = widget.project;

    Navigator.pop(
      context,
      _CartoonProject(
        id: old?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: _name.text.trim(),
        description: _description.text.trim(),
        weeklyPrompt: old?.weeklyPrompt ?? '',
        language: _language,
        duration: _duration,
        platform: _platform,
        postingTime: _postingTime.text.trim(),
        timezone: _timezone.text.trim(),
        autoPublish: _autoPublish,
        status: old?.status ?? 'Draft',
        createdAt: old?.createdAt ?? DateTime.now().toIso8601String(),
        characters: old?.characters ?? widget.characters,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.project == null ? 'Create Project' : 'Edit Project',
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(
                labelText: 'Project name',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v == null || v.trim().isEmpty
                      ? 'Enter a project name.'
                      : null,
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _description,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Description / content niche',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 16),

            DropdownButtonFormField<String>(
              value: _language,
              decoration: const InputDecoration(
                labelText: 'Audio and subtitle language',
                border: OutlineInputBorder(),
              ),
              items: const [
                'English',
                'Hausa',
                'French',
                'Spanish',
                'Arabic',
              ].map((v) {
                return DropdownMenuItem(
                  value: v,
                  child: Text(v),
                );
              }).toList(),
              onChanged: (v) {
                setState(() => _language = v ?? 'English');
              },
            ),

            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              value: _duration,
              decoration: const InputDecoration(
                labelText: 'Episode duration',
                border: OutlineInputBorder(),
              ),
              items: const [
                '30–60 seconds',
                '1–2 minutes',
                '2–3 minutes',
                '3–5 minutes',
              ].map((v) {
                return DropdownMenuItem(
                  value: v,
                  child: Text(v),
                );
              }).toList(),
              onChanged: (v) {
                setState(() => _duration = v ?? '1–2 minutes');
              },
            ),

            const SizedBox(height: 14),

            DropdownButtonFormField<String>(
              value: _platform,
              decoration: const InputDecoration(
                labelText: 'Publishing platform',
                border: OutlineInputBorder(),
              ),
              items: const [
                'Facebook Page',
                'YouTube',
                'Instagram',
                'TikTok',
                'Multiple platforms',
              ].map((v) {
                return DropdownMenuItem(
                  value: v,
                  child: Text(v),
                );
              }).toList(),
              onChanged: (v) {
                setState(() => _platform = v ?? 'Facebook Page');
              },
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _postingTime,
              decoration: const InputDecoration(
                labelText: 'Daily posting time (24-hour, e.g. 18:00)',
                border: OutlineInputBorder(),
              ),
              validator: (v) =>
                  v == null ||
                          !RegExp(r'^([01]\d|2[0-3]):[0-5]\d$')
                              .hasMatch(v.trim())
                      ? 'Use HH:MM, for example 18:00.'
                      : null,
            ),

            const SizedBox(height: 14),

            TextFormField(
              controller: _timezone,
              decoration: const InputDecoration(
                labelText: 'Time zone',
                hintText: 'Africa/Lagos',
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 8),

            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Enable automatic publishing'),
              subtitle: const Text(
                'Saved as a preference only. Requires connected platform permissions and cloud scheduler.',
              ),
              value: _autoPublish,
              onChanged: (v) {
                setState(() => _autoPublish = v);
              },
            ),

            const SizedBox(height: 18),

            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('SAVE PROJECT'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CharacterListEditor extends StatefulWidget {
  final List<_CharacterProfile> characters;

  const _CharacterListEditor({
    required this.characters,
  });

  @override
  State<_CharacterListEditor> createState() =>
      _CharacterListEditorState();
}

class _CharacterListEditorState extends State<_CharacterListEditor> {
  late List<_CharacterProfile> _items;

  @override
  void initState() {
    super.initState();
    _items = widget.characters.map((c) => c.copy()).toList();
  }

  Future<void> _edit(int index) async {
    final result = await Navigator.push<_CharacterProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => _CharacterEditorScreen(
          character: _items[index],
        ),
      ),
    );

    if (result == null || !mounted) return;

    setState(() => _items[index] = result);
  }

  Future<void> _add() async {
    final profile = _CharacterProfile(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: '',
      role: '',
      age: '',
      appearance: '',
      hair: '',
      outfit: '',
      personality: '',
      voiceStyle: '',
      voiceId: '',
      catchphrase: '',
      visualPrompt: '',
    );

    final result = await Navigator.push<_CharacterProfile>(
      context,
      MaterialPageRoute(
        builder: (_) => _CharacterEditorScreen(
          character: profile,
        ),
      ),
    );

    if (result == null || !mounted) return;

    setState(() => _items.add(result));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Character Profiles'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, _items),
            child: const Text('SAVE'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _add,
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          for (var i = 0; i < _items.length; i++)
            Card(
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.person),
                ),
                title: Text(
                  _items[i].name.isEmpty
                      ? 'New character'
                      : _items[i].name,
                ),
                subtitle: Text(_items[i].role),
                trailing: IconButton(
                  icon: const Icon(Icons.edit),
                  onPressed: () => _edit(i),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _CharacterProfile {
  final String id;
  final String name;
  final String role;
  final String age;
  final String appearance;
  final String hair;
  final String outfit;
  final String personality;
  final String voiceStyle;
  final String voiceId;
  final String catchphrase;
  final String visualPrompt;

  const _CharacterProfile({
    required this.id,
    required this.name,
    required this.role,
    required this.age,
    required this.appearance,
    required this.hair,
    required this.outfit,
    required this.personality,
    required this.voiceStyle,
    required this.voiceId,
    required this.catchphrase,
    required this.visualPrompt,
  });

  _CharacterProfile copy() => _CharacterProfile.fromMap(toMap());

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'role': role,
        'age': age,
        'appearance': appearance,
        'hair': hair,
        'outfit': outfit,
        'personality': personality,
        'voiceStyle': voiceStyle,
        'voiceId': voiceId,
        'catchphrase': catchphrase,
        'visualPrompt': visualPrompt,
      };

  factory _CharacterProfile.fromMap(Map<String, dynamic> m) =>
      _CharacterProfile(
        id: m['id']?.toString() ?? '',
        name: m['name']?.toString() ?? '',
        role: m['role']?.toString() ?? '',
        age: m['age']?.toString() ?? '',
        appearance: m['appearance']?.toString() ?? '',
        hair: m['hair']?.toString() ?? '',
        outfit: m['outfit']?.toString() ?? '',
        personality: m['personality']?.toString() ?? '',
        voiceStyle: m['voiceStyle']?.toString() ?? '',
        voiceId: m['voiceId']?.toString() ?? '',
        catchphrase: m['catchphrase']?.toString() ?? '',
        visualPrompt: m['visualPrompt']?.toString() ?? '',
      );
}

class _CharacterEditorScreen extends StatefulWidget {
  final _CharacterProfile character;

  const _CharacterEditorScreen({
    required this.character,
  });

  @override
  State<_CharacterEditorScreen> createState() =>
      _CharacterEditorScreenState();
}

class _CharacterEditorScreenState
    extends State<_CharacterEditorScreen> {
  final _formKey = GlobalKey<FormState>();

  late final Map<String, TextEditingController> _c;

  @override
  void initState() {
    super.initState();

    final p = widget.character;

    _c = {
      'name': TextEditingController(text: p.name),
      'role': TextEditingController(text: p.role),
      'age': TextEditingController(text: p.age),
      'appearance': TextEditingController(text: p.appearance),
      'hair': TextEditingController(text: p.hair),
      'outfit': TextEditingController(text: p.outfit),
      'personality': TextEditingController(text: p.personality),
      'voiceStyle': TextEditingController(text: p.voiceStyle),
      'voiceId': TextEditingController(text: p.voiceId),
      'catchphrase': TextEditingController(text: p.catchphrase),
      'visualPrompt': TextEditingController(text: p.visualPrompt),
    };
  }

  @override
  void dispose() {
    for (final c in _c.values) {
      c.dispose();
    }

    super.dispose();
  }

  Widget _field(
    String key,
    String label, {
    int lines = 1,
    bool required = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 13),
      child: TextFormField(
        controller: _c[key],
        minLines: lines,
        maxLines: lines > 1 ? 5 : 1,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
          alignLabelWithHint: lines > 1,
        ),
        validator: required
            ? (v) => v == null || v.trim().isEmpty
                ? 'Enter $label.'
                : null
            : null,
      ),
    );
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    String v(String key) => _c[key]!.text.trim();

    Navigator.pop(
      context,
      _CharacterProfile(
        id: widget.character.id,
        name: v('name'),
        role: v('role'),
        age: v('age'),
        appearance: v('appearance'),
        hair: v('hair'),
        outfit: v('outfit'),
        personality: v('personality'),
        voiceStyle: v('voiceStyle'),
        voiceId: v('voiceId'),
        catchphrase: v('catchphrase'),
        visualPrompt: v('visualPrompt'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Edit Character'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _field('name', 'Character name', required: true),
            _field('role', 'Character role'),
            _field('age', 'Age'),

            const _Heading('VISUAL IDENTITY'),

            _field(
              'appearance',
              'Face and appearance',
              lines: 3,
              required: true,
            ),

            _field(
              'hair',
              'Hair style and color',
              lines: 2,
            ),

            _field(
              'outfit',
              'Clothing and outfit',
              lines: 3,
            ),

            const _Heading('PERSONALITY'),

            _field(
              'personality',
              'Personality and behavior',
              lines: 3,
            ),

            _field(
              'catchphrase',
              'Catchphrase',
              lines: 2,
            ),

            const _Heading('VOICE IDENTITY'),

            _field(
              'voiceStyle',
              'Voice style',
              lines: 3,
            ),

            _field(
              'voiceId',
              'Voice provider ID',
            ),

            const _Heading('VISUAL GENERATION'),

            _field(
              'visualPrompt',
              'Character reference prompt',
              lines: 5,
              required: true,
            ),

            const SizedBox(height: 10),

            SizedBox(
              height: 50,
              child: FilledButton.icon(
                onPressed: _save,
                icon: const Icon(Icons.save),
                label: const Text('SAVE CHARACTER'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartoonProject {
  final String id;
  final String name;
  final String description;
  final String weeklyPrompt;
  final String language;
  final String duration;
  final String platform;
  final String postingTime;
  final String timezone;
  final String status;
  final String createdAt;

  final bool autoPublish;

  final List<_CharacterProfile> characters;

  const _CartoonProject({
    required this.id,
    required this.name,
    required this.description,
    required this.weeklyPrompt,
    required this.language,
    required this.duration,
    required this.platform,
    required this.postingTime,
    required this.timezone,
    required this.autoPublish,
    required this.status,
    required this.createdAt,
    required this.characters,
  });

  _CartoonProject copy() => copyWith();

  _CartoonProject copyWith({
    String? weeklyPrompt,
    String? status,
    List<_CharacterProfile>? characters,
  }) =>
      _CartoonProject(
        id: id,
        name: name,
        description: description,
        weeklyPrompt: weeklyPrompt ?? this.weeklyPrompt,
        language: language,
        duration: duration,
        platform: platform,
        postingTime: postingTime,
        timezone: timezone,
        autoPublish: autoPublish,
        status: status ?? this.status,
        createdAt: createdAt,
        characters: characters ?? this.characters,
      );

  Map<String, dynamic> toMap() => {
        'id': id,
        'name': name,
        'description': description,
        'weeklyPrompt': weeklyPrompt,
        'language': language,
        'duration': duration,
        'platform': platform,
        'postingTime': postingTime,
        'timezone': timezone,
        'autoPublish': autoPublish,
        'status': status,
        'createdAt': createdAt,
        'characters': characters.map((c) => c.toMap()).toList(),
      };

  factory _CartoonProject.fromMap(
    Map<String, dynamic> m, {
    required List<_CharacterProfile> fallbackCharacters,
  }) {
    final raw = m['characters'];

    final chars = raw is List
        ? raw
            .whereType<Map>()
            .map(
              (e) => _CharacterProfile.fromMap(
                Map<String, dynamic>.from(e),
              ),
            )
            .toList()
        : fallbackCharacters.map((c) => c.copy()).toList();

    return _CartoonProject(
      id: m['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString(),
      name: m['name']?.toString() ?? 'Untitled Project',
      description: m['description']?.toString() ?? '',
      weeklyPrompt: m['weeklyPrompt']?.toString() ?? '',
      language: m['language']?.toString() ?? 'English',
      duration: m['duration']?.toString() ?? '1–2 minutes',
      platform: m['platform']?.toString() ?? 'Facebook Page',
      postingTime: m['postingTime']?.toString() ?? '18:00',
      timezone: m['timezone']?.toString() ?? 'Africa/Lagos',
      autoPublish: m['autoPublish'] == true,
      status: m['status']?.toString() ?? 'Draft',
      createdAt: m['createdAt']?.toString() ??
          DateTime.now().toIso8601String(),
      characters: chars,
    );
  }
}

class _Heading extends StatelessWidget {
  final String text;

  const _Heading(this.text);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(left: 3, bottom: 6),
        child: Text(
          text,
          style: TextStyle(
            color: Theme.of(context).colorScheme.primary,
            fontSize: 12,
            letterSpacing: 1.1,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
}

class _Tag extends StatelessWidget {
  final String text;

  const _Tag(this.text);

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 9,
          vertical: 5,
        ),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.secondaryContainer,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: const TextStyle(fontSize: 11),
        ),
      );
}

class _PipelineInfo extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;

  const _PipelineInfo({
    required this.icon,
    required this.title,
    required this.text,
  });

  @override
  Widget build(BuildContext context) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(
          icon,
          color: Theme.of(context).colorScheme.primary,
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(text),
      );
}

class _SettingRow extends StatelessWidget {
  final String label;
  final String value;

  const _SettingRow({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Flexible(
              child: Text(
                value,
                textAlign: TextAlign.end,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      );
}
