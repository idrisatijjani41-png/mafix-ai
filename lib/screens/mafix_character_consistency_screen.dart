import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class MafixCharacterConsistencyScreen extends StatefulWidget {
  final Map<String, dynamic> character;

  const MafixCharacterConsistencyScreen({
    super.key,
    required this.character,
  });

  @override
  State<MafixCharacterConsistencyScreen> createState() =>
      _MafixCharacterConsistencyScreenState();
}

class _MafixCharacterConsistencyScreenState
    extends State<MafixCharacterConsistencyScreen> {
  late String _identityPrompt;

  @override
  void initState() {
    super.initState();
    _identityPrompt = _generatePrompt();
  }

  String _value(String key) {
    return widget.character[key]?.toString().trim() ?? '';
  }

  String _generatePrompt() {
    final name = _value('name');
    final type = _value('type');
    final gender = _value('gender');
    final age = _value('age');
    final height = _value('height');
    final skin = _value('skinColor');
    final appearance = _value('appearance');
    final hair = _value('hair');
    final clothing = _value('clothing');
    final personality = _value('personality');
    final voice = _value('voice');
    final description = _value('description');

    return '''
MAFIX AI - CHARACTER IDENTITY PROFILE

CHARACTER NAME:
$name

CHARACTER TYPE:
$type

GENDER:
$gender

AGE:
$age

HEIGHT AND BODY:
$height

SKIN COLOR:
$skin

FACE AND PHYSICAL APPEARANCE:
$appearance

HAIRSTYLE:
$hair

CLOTHING AND COLORS:
$clothing

PERSONALITY:
$personality

VOICE STYLE:
$voice

ADDITIONAL DETAILS:
$description

VISUAL CONSISTENCY RULES:

1. Keep exactly the same character identity in every scene.
2. Never randomly change the face shape.
3. Never randomly change the hairstyle or hair color.
4. Keep the same skin tone.
5. Keep the same body proportions and height.
6. Keep clothing design and colors consistent unless the story explicitly requires a costume change.
7. Keep the character's recognizable facial features.
8. Do not create a different person with the same name.
9. Maintain consistent 3D cartoon design and rendering quality.
10. Use this identity profile as the permanent reference for future episodes.

CHARACTER GENERATION STYLE:

High-quality cinematic 3D animated cartoon character.
Professional character modeling.
Detailed facial expressions.
Natural body proportions.
Clean textures.
Consistent lighting.
Production-quality animation design.

IMPORTANT:
This character must remain visually recognizable
throughout the entire cartoon series.
''';
  }

  Future<void> _copyPrompt() async {
    await Clipboard.setData(
      ClipboardData(text: _identityPrompt),
    );

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Character identity prompt copied!'),
      ),
    );
  }

  void _refreshPrompt() {
    setState(() {
      _identityPrompt = _generatePrompt();
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = _value('name');

    return Scaffold(
      appBar: AppBar(
        title: const Text('CHARACTER CONSISTENCY'),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.verified_user_outlined,
                  size: 38,
                ),
                const SizedBox(height: 12),
                const Text(
                  'PERMANENT CHARACTER IDENTITY',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Create a consistent identity reference for $name '
                  'to reuse across different scenes and episodes.',
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'CHARACTER DETAILS',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 10),

          _detail('Name', _value('name')),
          _detail('Type', _value('type')),
          _detail('Gender', _value('gender')),
          _detail('Age', _value('age')),
          _detail('Appearance', _value('appearance')),
          _detail('Hair', _value('hair')),
          _detail('Clothing', _value('clothing')),

          const SizedBox(height: 20),

          const Text(
            'GENERATED IDENTITY PROMPT',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),

          const SizedBox(height: 10),

          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              border: Border.all(
                color: Theme.of(context).dividerColor,
              ),
              borderRadius: BorderRadius.circular(14),
            ),
            child: SelectableText(
              _identityPrompt,
              style: const TextStyle(
                height: 1.5,
                fontSize: 13,
              ),
            ),
          ),

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _copyPrompt,
            icon: const Icon(Icons.copy),
            label: const Text('COPY IDENTITY PROMPT'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
          ),

          const SizedBox(height: 10),

          OutlinedButton.icon(
            onPressed: _refreshPrompt,
            icon: const Icon(Icons.refresh),
            label: const Text('REGENERATE PROMPT'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Note: This creates a reusable text identity reference. '
            'Actual image recognition and automatic visual matching '
            'will require connection to the image generation system.',
            style: TextStyle(
              fontSize: 12,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _detail(String label, String value) {
    if (value.isEmpty) return const SizedBox.shrink();

    return Card(
      child: ListTile(
        title: Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        subtitle: Text(value),
      ),
    );
  }
}
