import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CartoonStudioScreen extends StatefulWidget {
const CartoonStudioScreen({super.key});

@override
State<CartoonStudioScreen> createState() => _CartoonStudioScreenState();
}

class _CartoonStudioScreenState extends State<CartoonStudioScreen> {
static const String _storageKey = 'mafix_cartoon_character_profiles_v1';

bool _loading = true;
List<_CharacterProfile> _characters = [];

@override
void initState() {
super.initState();
_loadCharacters();
}

List<_CharacterProfile> _defaultCharacters() {
return [
_CharacterProfile(
id: 'smart_boy',
name: 'Smart Boy',
role: 'Main character - intelligent student',
age: '10 years old',
appearance:
'A charming 10-year-old cartoon boy with a friendly, '
'expressive face, large intelligent eyes and a confident smile.',
hair: 'Neatly styled dark hair.',
outfit:
'A consistent, smart and colorful school outfit. '
'Keep the same colors and design in every episode.',
personality:
'Extremely intelligent, curious, confident, respectful, '
'funny and always ready to ask challenging questions.',
voiceStyle:
'A clear, youthful English boy voice. Friendly, energetic, '
'confident and expressive. Easy to understand.',
voiceId: '',
catchphrase: 'That is actually a very interesting question!',
visualPrompt:
'Create a high-quality stylized 3D animated cartoon boy, '
'approximately 10 years old. Friendly expressive face, '
'large intelligent eyes, confident smile, neatly styled '
'dark hair and a consistent colorful school outfit. '
'He should look intelligent, curious and charming. '
'Maintain exactly the same face, hairstyle, proportions, '
'clothing design and colors in every scene and episode.',
),
_CharacterProfile(
id: 'teacher',
name: 'Teacher',
role: 'Main character - funny school teacher',
age: 'Approximately 40 years old',
appearance:
'A friendly adult male cartoon teacher with an expressive '
'face, warm smile and humorous reactions.',
hair: 'Neatly maintained dark hair.',
outfit:
'A consistent professional teacher outfit. '
'Keep the same clothing style and colors in every episode.',
personality:
'Funny, friendly, patient and educational. Often surprised '
'by Smart Boy’s advanced questions and clever explanations.',
voiceStyle:
'A warm, mature English male voice. Expressive, humorous, '
'clear and natural. Use funny surprised reactions.',
voiceId: '',
catchphrase: 'Wait... how do you know that?',
visualPrompt:
'Create a high-quality stylized 3D animated male school '
'teacher, approximately 40 years old. Friendly expressive '
'face, warm smile, neatly maintained dark hair and a '
'consistent professional teacher outfit. His expressions '
'should support educational comedy and funny surprise. '
'Maintain exactly the same face, hairstyle, body proportions, '
'clothing design and colors in every scene and episode.',
),
];
}

Future<void> _loadCharacters() async {
try {
final prefs = await SharedPreferences.getInstance();
final saved = prefs.getString(_storageKey);

  if (saved != null && saved.isNotEmpty) {
    final decoded = jsonDecode(saved) as List<dynamic>;

    _characters = decoded
        .map(
          (item) => _CharacterProfile.fromMap(
            Map<String, dynamic>.from(item as Map),
          ),
        )
        .toList();
  } else {
    _characters = _defaultCharacters();
    await _saveCharacters(showMessage: false);
  }
} catch (_) {
  _characters = _defaultCharacters();
}

if (!mounted) return;

setState(() {
  _loading = false;
});

}

Future<bool> _saveCharacters({bool showMessage = true}) async {
try {
final prefs = await SharedPreferences.getInstance();

  await prefs.setString(
    _storageKey,
    jsonEncode(
      _characters.map((character) => character.toMap()).toList(),
    ),
  );

  if (showMessage && mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Character profiles saved successfully.'),
      ),
    );
  }

  return true;
} catch (_) {
  if (showMessage && mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Could not save character profiles.'),
      ),
    );
  }

  return false;
}

}

Future<void> _editCharacter(_CharacterProfile character) async {
final updated = await Navigator.push<_CharacterProfile>(
context,
MaterialPageRoute(
builder: (context) => _CharacterEditorScreen(
character: character,
),
),
);

if (updated == null || !mounted) return;

final index = _characters.indexWhere(
  (item) => item.id == updated.id,
);

if (index == -1) return;

setState(() {
  _characters[index] = updated;
});

await _saveCharacters();

}

Future<void> _copyConsistencyPrompt() async {
final buffer = StringBuffer();

buffer.writeln('MAFIX AI - CHARACTER CONSISTENCY GUIDE');
buffer.writeln('Series: SMART BOY & THE TEACHER');
buffer.writeln();
buffer.writeln(
  'IMPORTANT: Keep all recurring characters visually consistent '
  'throughout every episode and scene.',
);
buffer.writeln(
  'Do not randomly change faces, hairstyles, clothing, colors, '
  'body proportions or character identities.',
);
buffer.writeln();

for (final character in _characters) {
  buffer.writeln('CHARACTER: ${character.name}');
  buffer.writeln('Role: ${character.role}');
  buffer.writeln('Age: ${character.age}');
  buffer.writeln('Appearance: ${character.appearance}');
  buffer.writeln('Hair: ${character.hair}');
  buffer.writeln('Outfit: ${character.outfit}');
  buffer.writeln('Personality: ${character.personality}');
  buffer.writeln('Voice style: ${character.voiceStyle}');
  buffer.writeln('Voice ID: ${character.voiceId}');
  buffer.writeln('Catchphrase: ${character.catchphrase}');
  buffer.writeln('Visual prompt: ${character.visualPrompt}');
  buffer.writeln();
}

buffer.writeln(
  'Keep the same character identity in every generated image, '
  'animation, video scene and episode.',
);

await Clipboard.setData(
  ClipboardData(text: buffer.toString()),
);

if (!mounted) return;

ScaffoldMessenger.of(context).showSnackBar(
  const SnackBar(
    content: Text('Character consistency prompt copied.'),
  ),
);

}

Future<void> _restoreDefaults() async {
final confirmed = await showDialog<bool>(
context: context,
builder: (context) => AlertDialog(
title: const Text('Restore default profiles?'),
content: const Text(
'This will replace your current character profiles '
'with the original Smart Boy and Teacher profiles.',
),
actions: [
TextButton(
onPressed: () => Navigator.pop(context, false),
child: const Text('Cancel'),
),
FilledButton(
onPressed: () => Navigator.pop(context, true),
child: const Text('Restore'),
),
],
),
);

if (confirmed != true || !mounted) return;

setState(() {
  _characters = _defaultCharacters();
});

await _saveCharacters();

}

@override
Widget build(BuildContext context) {
final theme = Theme.of(context);
final primary = theme.colorScheme.primary;

if (_loading) {
  return Scaffold(
    appBar: AppBar(
      title: const Text('Cartoon Studio'),
    ),
    body: const Center(
      child: CircularProgressIndicator(),
    ),
  );
}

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
              primary.withOpacity(0.70),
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

      const _SectionHeading(
        title: 'YOUR CARTOON PROJECT',
      ),

      const SizedBox(height: 12),

      Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.people_alt_rounded,
                    color: primary,
                    size: 27,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'Character Profiles',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.check_circle,
                    color: Colors.green,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Manage character appearance, personality, '
                'clothing and voice settings.',
                style: TextStyle(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 14),

              for (final character in _characters)
                _CharacterCard(
                  character: character,
                  onEdit: () => _editCharacter(character),
                ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _copyConsistencyPrompt,
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text(
                    'COPY CHARACTER CONSISTENCY PROMPT',
                  ),
                ),
              ),

              const SizedBox(height: 8),

              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: _restoreDefaults,
                  icon: const Icon(Icons.restart_alt_rounded),
                  label: const Text('Restore Default Profiles'),
                ),
              ),
            ],
          ),
        ),
      ),

      const SizedBox(height: 22),

      const _SectionHeading(
        title: 'MORE CREATION TOOLS',
      ),

      const SizedBox(height: 12),

      const _StudioFeatureTile(
        icon: Icons.menu_book_outlined,
        title: 'Episode Creator',
        description:
            'Create educational comedy stories and episode scripts.',
        status: 'Coming soon',
      ),

      const _StudioFeatureTile(
        icon: Icons.record_voice_over_outlined,
        title: 'AI Voice & Subtitles',
        description:
            'Generate English character voices and subtitles.',
        status: 'Coming soon',
      ),

      const _StudioFeatureTile(
        icon: Icons.video_camera_back_outlined,
        title: 'AI Video Generation',
        description:
            'Turn your cartoon stories into animated video scenes.',
        status: 'Coming soon',
      ),

      const _StudioFeatureTile(
        icon: Icons.facebook_outlined,
        title: 'Facebook Publishing',
        description:
            'Prepare episodes for automatic Facebook Page publishing.',
        status: 'Coming soon',
      ),

      const SizedBox(height: 16),

      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant,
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
                'Character profiles are stored on this device. '
                'AI image generation, voice generation, video '
                'production and Facebook publishing still require '
                'their respective service integrations.',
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

Map<String, dynamic> toMap() {
return {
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
}

factory _CharacterProfile.fromMap(Map<String, dynamic> map) {
final defaults = map['id'] == 'teacher'
? _CharacterProfile(
id: 'teacher',
name: 'Teacher',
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
)
: _CharacterProfile(
id: 'smart_boy',
name: 'Smart Boy',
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

return _CharacterProfile(
  id: map['id']?.toString() ?? defaults.id,
  name: map['name']?.toString() ?? defaults.name,
  role: map['role']?.toString() ?? defaults.role,
  age: map['age']?.toString() ?? defaults.age,
  appearance:
      map['appearance']?.toString() ?? defaults.appearance,
  hair: map['hair']?.toString() ?? defaults.hair,
  outfit: map['outfit']?.toString() ?? defaults.outfit,
  personality:
      map['personality']?.toString() ?? defaults.personality,
  voiceStyle:
      map['voiceStyle']?.toString() ?? defaults.voiceStyle,
  voiceId: map['voiceId']?.toString() ?? defaults.voiceId,
  catchphrase:
      map['catchphrase']?.toString() ?? defaults.catchphrase,
  visualPrompt:
      map['visualPrompt']?.toString() ?? defaults.visualPrompt,
);

}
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

late final TextEditingController _name;
late final TextEditingController _role;
late final TextEditingController _age;
late final TextEditingController _appearance;
late final TextEditingController _hair;
late final TextEditingController _outfit;
late final TextEditingController _personality;
late final TextEditingController _voiceStyle;
late final TextEditingController _voiceId;
late final TextEditingController _catchphrase;
late final TextEditingController _visualPrompt;

@override
void initState() {
super.initState();

final character = widget.character;

_name = TextEditingController(text: character.name);
_role = TextEditingController(text: character.role);
_age = TextEditingController(text: character.age);
_appearance =
    TextEditingController(text: character.appearance);
_hair = TextEditingController(text: character.hair);
_outfit = TextEditingController(text: character.outfit);
_personality =
    TextEditingController(text: character.personality);
_voiceStyle =
    TextEditingController(text: character.voiceStyle);
_voiceId = TextEditingController(text: character.voiceId);
_catchphrase =
    TextEditingController(text: character.catchphrase);
_visualPrompt =
    TextEditingController(text: character.visualPrompt);

}

@override
void dispose() {
_name.dispose();
_role.dispose();
_age.dispose();
_appearance.dispose();
_hair.dispose();
_outfit.dispose();
_personality.dispose();
_voiceStyle.dispose();
_voiceId.dispose();
_catchphrase.dispose();
_visualPrompt.dispose();
super.dispose();
}

Widget _field({
required String label,
required TextEditingController controller,
String? hint,
int lines = 1,
bool requiredField = false,
}) {
return Padding(
padding: const EdgeInsets.only(bottom: 16),
child: TextFormField(
controller: controller,
minLines: lines,
maxLines: lines > 1 ? 5 : 1,
decoration: InputDecoration(
labelText: label,
hintText: hint,
border: const OutlineInputBorder(),
alignLabelWithHint: lines > 1,
),
validator: requiredField
? (value) {
if (value == null || value.trim().isEmpty) {
return 'Please enter $label.';
}
return null;
}
: null,
),
);
}

void _save() {
if (!_formKey.currentState!.validate()) return;

final updated = _CharacterProfile(
  id: widget.character.id,
  name: _name.text.trim(),
  role: _role.text.trim(),
  age: _age.text.trim(),
  appearance: _appearance.text.trim(),
  hair: _hair.text.trim(),
  outfit: _outfit.text.trim(),
  personality: _personality.text.trim(),
  voiceStyle: _voiceStyle.text.trim(),
  voiceId: _voiceId.text.trim(),
  catchphrase: _catchphrase.text.trim(),
  visualPrompt: _visualPrompt.text.trim(),
);

Navigator.pop(context, updated);

}

@override
Widget build(BuildContext context) {
final character = widget.character;

return Scaffold(
  appBar: AppBar(
    title: Text('Edit ${character.name}'),
    actions: [
      IconButton(
        onPressed: _save,
        tooltip: 'Save profile',
        icon: const Icon(Icons.save_rounded),
      ),
    ],
  ),
  body: Form(
    key: _formKey,
    child: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          margin: const EdgeInsets.only(bottom: 22),
          decoration: BoxDecoration(
            color: Theme.of(context)
                .colorScheme
                .primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Text(
            'Keep these details consistent. They will be used '
            'as the character reference when preparing future '
            'AI image, voice and video generation.',
            style: TextStyle(height: 1.5),
          ),
        ),

        const _SectionHeading(title: 'BASIC INFORMATION'),

        _field(
          label: 'Character name',
          controller: _name,
          requiredField: true,
        ),

        _field(
          label: 'Character role',
          controller: _role,
        ),

        _field(
          label: 'Age',
          controller: _age,
        ),

        const SizedBox(height: 8),

        const _SectionHeading(title: 'VISUAL APPEARANCE'),

        _field(
          label: 'Face and appearance',
          controller: _appearance,
          lines: 3,
          requiredField: true,
        ),

        _field(
          label: 'Hair style and color',
          controller: _hair,
          lines: 2,
        ),

        _field(
          label: 'Clothing and outfit',
          controller: _outfit,
          lines: 3,
        ),

        const SizedBox(height: 8),

        const _SectionHeading(title: 'PERSONALITY'),

        _field(
          label: 'Personality and behavior',
          controller: _personality,
          lines: 3,
        ),

        _field(
          label: 'Catchphrase',
          controller: _catchphrase,
          lines: 2,
        ),

        const SizedBox(height: 8),

        const _SectionHeading(title: 'VOICE SETTINGS'),

        _field(
          label: 'Voice style',
          controller: _voiceStyle,
          lines: 3,
        ),

        _field(
          label: 'Voice ID (optional)',
          controller: _voiceId,
          hint: 'Enter the voice ID from your future voice provider.',
        ),

        const SizedBox(height: 8),

        const _SectionHeading(title: 'AI VISUAL REFERENCE'),

        _field(
          label: 'Character image prompt',
          controller: _visualPrompt,
          lines: 6,
          requiredField: true,
        ),

        const SizedBox(height: 12),

        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: _save,
            icon: const Icon(Icons.save_rounded),
            label: const Text('SAVE CHARACTER PROFILE'),
          ),
        ),

        const SizedBox(height: 20),
      ],
    ),
  ),
);

}
}

class _CharacterCard extends StatelessWidget {
final _CharacterProfile character;
final VoidCallback onEdit;

const _CharacterCard({
required this.character,
required this.onEdit,
});

@override
Widget build(BuildContext context) {
final theme = Theme.of(context);

return Container(
  margin: const EdgeInsets.only(top: 12),
  padding: const EdgeInsets.all(14),
  decoration: BoxDecoration(
    borderRadius: BorderRadius.circular(14),
    border: Border.all(
      color: theme.dividerColor.withOpacity(0.5),
    ),
  ),
  child: Row(
    children: [
      CircleAvatar(
        radius: 25,
        backgroundColor: theme.colorScheme.primaryContainer,
        child: Icon(
          character.id == 'smart_boy'
              ? Icons.school_rounded
              : Icons.person_rounded,
          color: theme.colorScheme.primary,
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              character.name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              character.role,
              style: TextStyle(
                fontSize: 12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              character.age,
              style: TextStyle(
                fontSize: 11,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
      IconButton(
        onPressed: onEdit,
        tooltip: 'Edit character',
        icon: const Icon(Icons.edit_outlined),
      ),
    ],
  ),
);

}
}

class _SectionHeading extends StatelessWidget {
final String title;

const _SectionHeading({
required this.title,
});

@override
Widget build(BuildContext context) {
return Padding(
padding: const EdgeInsets.only(
left: 4,
bottom: 10,
),
child: Text(
title,
style: TextStyle(
fontSize: 12,
letterSpacing: 1.1,
fontWeight: FontWeight.bold,
color: Theme.of(context).colorScheme.primary,
),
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
color: Colors.white.withOpacity(0.18),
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
