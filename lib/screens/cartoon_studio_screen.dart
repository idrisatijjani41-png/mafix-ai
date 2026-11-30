import 'package:flutter/material.dart';

class CartoonStudioScreen extends StatelessWidget {
  const CartoonStudioScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primary = theme.colorScheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Cartoon Studio'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              gradient: LinearGradient(
                colors: [
                  primary,
                  primary.withValues(alpha: 0.70),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.movie_filter_rounded,
                  color: Colors.white,
                  size: 42,
                ),

                const SizedBox(height: 18),

                const Text(
                  'SMART BOY & THE TEACHER',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Create entertaining educational cartoon episodes '
                  'with AI.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    height: 1.5,
                  ),
                ),

                const SizedBox(height: 18),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [
                    _InfoChip(label: 'English Audio'),
                    _InfoChip(label: 'English Subtitles'),
                    _InfoChip(label: '1–2 Minutes'),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          const Text(
            'YOUR CARTOON PROJECT',
            style: TextStyle(
              fontSize: 12,
              letterSpacing: 1.1,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          _StudioFeatureTile(
            icon: Icons.people_alt_outlined,
            title: 'Character Profiles',
            description:
                'Create and maintain consistent characters and voices.',
            status: 'Coming soon',
          ),

          _StudioFeatureTile(
            icon: Icons.menu_book_outlined,
            title: 'Episode Creator',
            description:
                'Create educational comedy stories and episode scripts.',
            status: 'Coming soon',
          ),

          _StudioFeatureTile(
            icon: Icons.record_voice_over_outlined,
            title: 'AI Voice & Subtitles',
            description:
                'Generate English character voices and subtitles.',
            status: 'Coming soon',
          ),

          _StudioFeatureTile(
            icon: Icons.video_camera_back_outlined,
            title: 'AI Video Generation',
            description:
                'Turn your cartoon stories into animated video scenes.',
            status: 'Coming soon',
          ),

          _StudioFeatureTile(
            icon: Icons.facebook_outlined,
            title: 'Facebook Publishing',
            description:
                'Prepare episodes for automatic Facebook Page publishing.',
            status: 'Coming soon',
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  color: primary,
                ),

                const SizedBox(width: 12),

                const Expanded(
                  child: Text(
                    'Cartoon Studio is currently being developed. '
                    'Video generation, character creation and publishing '
                    'will be connected in future development stages.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StudioFeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final String status;

  const _StudioFeatureTile({
    required this.icon,
    required this.title,
    required this.description,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.all(14),
        leading: Icon(
          icon,
          size: 28,
          color: theme.colorScheme.primary,
        ),
        title: Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 5),
          child: Text(
            '$description\n$status',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        isThreeLine: true,
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;

  const _InfoChip({
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.18),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
