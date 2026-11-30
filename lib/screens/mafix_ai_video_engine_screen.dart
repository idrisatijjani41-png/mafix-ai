import 'package:flutter/material.dart';

/// MAFIX AI VIDEO ENGINE
///
/// Separate feature module for our own reusable cartoon production engine.
/// This foundation does not modify existing MAFIX AI screens or backend.
///
/// Planned modules:
/// 1. Character Engine
/// 2. Animation Engine
/// 3. Voice & Lip-Sync Engine
/// 4. Subtitle Engine
/// 5. Video Renderer
/// 6. Production Pipeline
///
/// NOTE:
/// This is the first UI foundation. Actual 3D rendering, audio processing,
/// cloud jobs and MP4 export will be implemented in later stages.
class MafixAiVideoEngineScreen extends StatefulWidget {
  const MafixAiVideoEngineScreen({super.key});

  @override
  State<MafixAiVideoEngineScreen> createState() =>
      _MafixAiVideoEngineScreenState();
}

class _MafixAiVideoEngineScreenState
    extends State<MafixAiVideoEngineScreen> {
  int _selectedIndex = 0;

  static const List<_EngineModule> _modules = [
    _EngineModule(
      title: 'Character Engine',
      subtitle: 'Reusable characters and identity profiles',
      icon: Icons.face_retouching_natural,
      details: [
        'Create and manage reusable 3D character assets.',
        'Keep face, body proportions, hair and clothing consistent.',
        'Store character rigs, expressions and reference assets.',
      ],
    ),
    _EngineModule(
      title: 'Animation Engine',
      subtitle: 'Movement, expressions and scene direction',
      icon: Icons.motion_photos_on,
      details: [
        'Reusable actions such as walking, sitting and pointing.',
        'Facial expressions such as happy, confused and surprised.',
        'Scene timelines, camera positions and character blocking.',
      ],
    ),
    _EngineModule(
      title: 'Voice & Lip-Sync',
      subtitle: 'Dialogue, audio tracks and mouth movement',
      icon: Icons.record_voice_over,
      details: [
        'Reusable voice profiles for recurring characters.',
        'Dialogue timing and audio track management.',
        'Synchronize mouth movement to spoken audio.',
      ],
    ),
    _EngineModule(
      title: 'Subtitle Engine',
      subtitle: 'Timed subtitles and language settings',
      icon: Icons.subtitles,
      details: [
        'Create subtitle tracks from episode dialogue.',
        'Time each subtitle to the spoken audio.',
        'Support English first, with additional languages later.',
      ],
    ),
    _EngineModule(
      title: 'Video Renderer',
      subtitle: 'Assemble scenes and export MP4 videos',
      icon: Icons.video_settings,
      details: [
        'Combine rendered scenes, voices, music and subtitles.',
        'Export videos in social-media formats such as 16:9 and 9:16.',
        'Use a separate rendering worker for actual 3D processing.',
      ],
    ),
    _EngineModule(
      title: 'Production Pipeline',
      subtitle: 'Turn episode plans into production jobs',
      icon: Icons.account_tree_outlined,
      details: [
        'Receive episode scripts and scene instructions from Cartoon Studio.',
        'Track each production stage and report failures.',
        'Queue jobs for cloud processing when a suitable worker is connected.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selected = _modules[_selectedIndex];

    return Scaffold(
      appBar: AppBar(
        title: const Text('MAFIX AI VIDEO ENGINE'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: [
                  theme.colorScheme.primary,
                  theme.colorScheme.primary.withOpacity(0.72),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.movie_creation_outlined,
                  color: Colors.white,
                  size: 38,
                ),
                SizedBox(height: 12),
                Text(
                  'OUR OWN CARTOON PRODUCTION ENGINE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'A reusable production system inside MAFIX AI. '
                  'Build characters, direct animation, manage voices '
                  'and subtitles, then render finished videos.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.info_outline,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Development status: foundation only. '
                      'No video is rendered yet. We will connect each '
                      'module in stages. The goal is to avoid per-video '
                      'AI generation API fees; cloud computing and '
                      'storage may still have limits or costs.',
                      style: TextStyle(
                        height: 1.45,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          Text(
            'ENGINE MODULES',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 10),

          for (var i = 0; i < _modules.length; i++)
            _ModuleTile(
              module: _modules[i],
              selected: i == _selectedIndex,
              onTap: () {
                setState(() {
                  _selectedIndex = i;
                });
              },
            ),

          const SizedBox(height: 18),

          _ModuleDetails(module: selected),

          const SizedBox(height: 20),

          Text(
            'BUILD ORDER',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 8),

          const _BuildStep(
            number: '1',
            title: 'Character asset foundation',
          ),
          const _BuildStep(
            number: '2',
            title: 'Reusable rigs and animations',
          ),
          const _BuildStep(
            number: '3',
            title: 'Voice, dialogue and lip-sync',
          ),
          const _BuildStep(
            number: '4',
            title: 'Subtitle timing and composition',
          ),
          const _BuildStep(
            number: '5',
            title: 'Rendering worker and MP4 export',
          ),
          const _BuildStep(
            number: '6',
            title: 'Connect Cartoon Studio production jobs',
          ),
        ],
      ),
    );
  }
}

class _EngineModule {
  final String title;
  final String subtitle;
  final IconData icon;
  final List<String> details;

  const _EngineModule({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.details,
  });
}

class _ModuleTile extends StatelessWidget {
  final _EngineModule module;
  final bool selected;
  final VoidCallback onTap;

  const _ModuleTile({
    required this.module,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      color: selected
          ? theme.colorScheme.secondaryContainer
          : null,
      child: ListTile(
        onTap: onTap,
        leading: CircleAvatar(
          child: Icon(module.icon),
        ),
        title: Text(
          module.title,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
          ),
        ),
        subtitle: Text(module.subtitle),
        trailing: const Chip(
          label: Text('PLANNED'),
          visualDensity: VisualDensity.compact,
        ),
      ),
    );
  }
}

class _ModuleDetails extends StatelessWidget {
  final _EngineModule module;

  const _ModuleDetails({
    required this.module,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              module.title,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 12),
            for (final detail in module.details)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.check_circle_outline,
                      size: 18,
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        detail,
                        style: const TextStyle(height: 1.4),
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

class _BuildStep extends StatelessWidget {
  final String number;
  final String title;

  const _BuildStep({
    required this.number,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 15,
        child: Text(number),
      ),
      title: Text(title),
    );
  }
}
