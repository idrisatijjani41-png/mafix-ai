import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'mafix_automatic_story_generator_screen.dart';
import 'mafix_character_creation_screen.dart';
import 'mafix_scene_creation_screen.dart';
import 'mafix_episode_production_manager_screen.dart';
import 'mafix_audio_to_cartoon_screen.dart';
import 'mafix_complete_video_production_screen.dart';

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
        'Create reusable cartoon characters.',
        'Keep faces, hair, body proportions and clothing consistent.',
        'Support multiple characters in one episode.',
      ],
    ),
    _EngineModule(
      title: 'Animation Engine',
      subtitle: 'Movement, expressions and scene direction',
      icon: Icons.motion_photos_on,
      details: [
        'Walking, running, sitting and talking animations.',
        'Facial expressions and body movement.',
        'Camera positions and scene direction.',
      ],
    ),
    _EngineModule(
      title: 'Voice & Lip-Sync',
      subtitle: 'Dialogue, audio tracks and mouth movement',
      icon: Icons.record_voice_over,
      details: [
        'Reusable character voice profiles.',
        'Dialogue and audio track management.',
        'Synchronize mouth movement with speech.',
      ],
    ),
    _EngineModule(
      title: 'Subtitle Engine',
      subtitle: 'Timed subtitles and language settings',
      icon: Icons.subtitles,
      details: [
        'Create subtitles from episode dialogue.',
        'Synchronize subtitles with voices.',
        'Support English and additional languages.',
      ],
    ),
    _EngineModule(
      title: 'Video Renderer',
      subtitle: 'Assemble scenes and export MP4 videos',
      icon: Icons.video_settings,
      details: [
        'Combine scenes, voices, music and subtitles.',
        'Export social-media video formats.',
        'Connect a rendering worker for actual video processing.',
      ],
    ),
    _EngineModule(
      title: 'Production Pipeline',
      subtitle: 'Turn episode plans into production jobs',
      icon: Icons.account_tree_outlined,
      details: [
        'Receive episode scripts from Cartoon Studio.',
        'Track production stages.',
        'Prepare jobs for video rendering.',
      ],
    ),
  ];

  void _openStoryGenerator() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MafixAutomaticStoryGeneratorScreen(),
      ),
    );
  }

  void _openCharacterCreation() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MafixCharacterCreationScreen(),
      ),
    );
  }

  void _openSceneCreation() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MafixSceneCreationScreen(),
      ),
    );
  }

  void _openAssetLibrary() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MafixAssetLibraryScreen(),
      ),
    );
  }

  void _openEpisodeProductionManager() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MafixEpisodeProductionManagerScreen(),
      ),
    );
  }

  void _openAudioToCartoon() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MafixAudioToCartoonScreen(),
      ),
    );
  }

  void _openCompleteVideoProduction() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const MafixCompleteVideoProductionScreen(),
      ),
    );
  }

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
                  'Build reusable characters, locations, vehicles, '
                  'animations, voices and complete cartoon episodes.',
                  style: TextStyle(
                    color: Colors.white,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 14),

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
                      'Development status: foundation stage. '
                      'The library stores reusable asset profiles. '
                      'Story requests and scene plans are stored locally. '
                      'Actual AI generation and video rendering '
                      'still need backend integration.',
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

          const SizedBox(height: 16),

          FilledButton.icon(
            onPressed: _openStoryGenerator,
            icon: const Icon(Icons.auto_awesome),
            label: const Text('OPEN AUTOMATIC STORY GENERATOR'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(55),
            ),
          ),

          const SizedBox(height: 10),

          FilledButton.icon(
            onPressed: _openCharacterCreation,
            icon: const Icon(Icons.face_retouching_natural),
            label: const Text('OPEN CHARACTER CREATION ENGINE'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(55),
            ),
          ),

          const SizedBox(height: 10),

          FilledButton.icon(
            onPressed: _openAssetLibrary,
            icon: const Icon(Icons.collections_bookmark_outlined),
            label: const Text('OPEN CHARACTER & ASSET LIBRARY'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(55),
            ),
          ),

          const SizedBox(height: 10),

          FilledButton.icon(
            onPressed: _openSceneCreation,
            icon: const Icon(Icons.movie_filter_outlined),
            label: const Text('OPEN SCENE CREATION ENGINE'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(55),
            ),
          ),

          const SizedBox(height: 10),

          FilledButton.icon(
            onPressed: _openEpisodeProductionManager,
            icon: const Icon(Icons.video_collection_outlined),
            label: const Text('OPEN EPISODE PRODUCTION MANAGER'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(55),
            ),
          ),

          const SizedBox(height: 10),

          FilledButton.icon(
            onPressed: _openAudioToCartoon,
            icon: const Icon(Icons.graphic_eq),
            label: const Text('OPEN AUDIO-TO-CARTOON VIDEO ENGINE'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(55),
            ),
          ),

          const SizedBox(height: 10),

          FilledButton.icon(
            onPressed: _openCompleteVideoProduction,
            icon: const Icon(Icons.video_settings),
            label: const Text('OPEN COMPLETE VIDEO PRODUCTION'),
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(55),
            ),
          ),

          const SizedBox(height: 22),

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
                setState(() => _selectedIndex = i);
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

          const _BuildStep(
            number: '1',
            title: 'Character and asset library',
          ),
          const _BuildStep(
            number: '2',
            title: 'Automatic story generator',
          ),
          const _BuildStep(
            number: '3',
            title: 'Scene creation engine',
          ),
          const _BuildStep(
            number: '4',
            title: 'Episode production manager',
          ),
          const _BuildStep(
            number: '5',
            title: 'Audio-to-cartoon video engine',
          ),
          const _BuildStep(
            number: '6',
            title: 'Reusable animations',
          ),
          const _BuildStep(
            number: '7',
            title: 'Voice and lip-sync',
          ),
          const _BuildStep(
            number: '8',
            title: 'Subtitle engine',
          ),
          const _BuildStep(
            number: '9',
            title: 'Video rendering and MP4 export',
          ),
          const _BuildStep(
            number: '10',
            title: 'Connect Cartoon Studio',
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
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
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

// ============================================================
// MAFIX AI CHARACTER & ASSET LIBRARY
// ============================================================

class MafixAssetLibraryScreen extends StatefulWidget {
  const MafixAssetLibraryScreen({super.key});

  @override
  State<MafixAssetLibraryScreen> createState() =>
      _MafixAssetLibraryScreenState();
}

class _MafixAssetLibraryScreenState
    extends State<MafixAssetLibraryScreen> {
  static const String _storageKey =
      'mafix_video_engine_asset_library_v1';

  static const List<String> _categories = [
    'All',
    'Characters',
    'Locations',
    'Vehicles',
    'Props & Objects',
    'Institutions',
  ];

  static const List<List<String>> _starterAssets = [
    ['Smart Boy', 'Characters', 'Main child character. Keep face, hair and clothing consistent.'],
    ['Teacher', 'Characters', 'Recurring teacher character.'],
    ['Student / Friend', 'Characters', 'Fictional school-age supporting character.'],
    ['Parent / Guardian', 'Characters', 'Fictional family character.'],
    ['Shopkeeper', 'Characters', 'Fictional shop owner or market seller.'],
    ['Doctor / Nurse', 'Characters', 'Fictional healthcare professional.'],
    ['Lawyer', 'Characters', 'Fictional legal professional.'],
    ['Judge', 'Characters', 'Fictional judge with consistent courtroom clothing.'],
    ['Defendant / Accused', 'Characters', 'Fictional person facing a court case.'],
    ['Witness', 'Characters', 'Fictional courtroom witness.'],
    ['Thief / Suspect', 'Characters', 'Fictional crime-story character.'],
    ['Police Officer', 'Characters', 'Fictional police character.'],
    ['Police Investigator', 'Characters', 'Fictional investigator.'],
    ['Soldier', 'Characters', 'Fictional military character.'],
    ['Prison Officer', 'Characters', 'Fictional correctional officer.'],
    ['Fictional Politician', 'Characters', 'Invented political character.'],
    ['Fictional Governor', 'Characters', 'Invented governor for civic stories.'],
    ['Fictional Minister', 'Characters', 'Invented government minister.'],
    ['Fictional Legislator', 'Characters', 'Invented assembly member.'],
    ['Anti-Drug Officer', 'Characters', 'Fictional officer in anti-drug awareness stories.'],
    ['Financial Crime Investigator', 'Characters', 'Fictional financial-crime investigator.'],
    ['Courtroom', 'Locations', 'Judge bench, witness stand, lawyer tables and seating.'],
    ['Law Office', 'Locations', 'Lawyer office with desk and case files.'],
    ['Police Station', 'Locations', 'Generic police reception and interview area.'],
    ['Investigation Room', 'Locations', 'Evidence board, desk and interview setting.'],
    ['Prison', 'Locations', 'Fictional correctional facility.'],
    ['Military Barracks', 'Locations', 'Generic military base.'],
    ['Anti-Drug Agency Office', 'Locations', 'Fictional agency office.'],
    ['Financial Investigation Office', 'Locations', 'Fictional investigation office.'],
    ['Government Office', 'Locations', 'Generic public-service office.'],
    ['Assembly / Parliament Hall', 'Locations', 'Legislative chamber.'],
    ['Political Rally Ground', 'Locations', 'Public rally stage and crowd.'],
    ['School', 'Locations', 'Classroom, corridor and playground.'],
    ['Shop / Supermarket', 'Locations', 'Shop or supermarket interior.'],
    ['Market', 'Locations', 'Community market with stalls.'],
    ['Residential Street', 'Locations', 'Neighbourhood street with houses.'],
    ['Asphalt Road', 'Locations', 'Paved road, lane markings and sidewalks.'],
    ['Hospital', 'Locations', 'Hospital reception or ward.'],
    ['Private Car', 'Vehicles', 'Generic passenger car.'],
    ['Taxi', 'Vehicles', 'Generic city taxi.'],
    ['Bus', 'Vehicles', 'Public transport bus.'],
    ['Motorcycle', 'Vehicles', 'Generic motorcycle.'],
    ['Bicycle', 'Vehicles', 'Generic bicycle.'],
    ['Delivery Van', 'Vehicles', 'Generic delivery van.'],
    ['Police Vehicle', 'Vehicles', 'Fictional police vehicle.'],
    ['Military Vehicle', 'Vehicles', 'Generic military transport.'],
    ['Ambulance', 'Vehicles', 'Emergency medical vehicle.'],
    ['Judge Gavel', 'Props & Objects', 'Courtroom gavel and sound block.'],
    ['Court Documents', 'Props & Objects', 'Folders, case files and documents.'],
    ['Handcuffs', 'Props & Objects', 'Non-graphic police prop.'],
    ['Evidence Box', 'Props & Objects', 'Sealed evidence container.'],
    ['Desk & Office Chair', 'Props & Objects', 'Reusable office furniture.'],
    ['Shop Counter', 'Props & Objects', 'Retail counter and shelves.'],
    ['Microphone & Podium', 'Props & Objects', 'Public speech and rally props.'],
    ['School Desk & Chair', 'Props & Objects', 'Classroom furniture.'],
    ['Traffic Sign', 'Props & Objects', 'Road safety sign.'],
    ['Trees & Street Lights', 'Props & Objects', 'Reusable outdoor props.'],
    ['Generic Uniform Set', 'Props & Objects', 'Fictional uniforms without unapproved official insignia.'],
    ['Anti-Drug Awareness Props', 'Props & Objects', 'Educational posters and illustrative evidence props.'],
    ['NDLEA-Inspired Fictional Unit', 'Institutions', 'Anti-drug education stories; fictional styling.'],
    ['EFCC-Inspired Fictional Unit', 'Institutions', 'Financial-crime awareness stories; fictional styling.'],
    ['Generic Police Service', 'Institutions', 'Fictional public-safety institution.'],
    ['Generic Armed Forces', 'Institutions', 'Fictional military institution.'],
    ['Generic Court System', 'Institutions', 'Fictional legal institution.'],
    ['Fictional Government', 'Institutions', 'Invented public administration setting.'],
  ];

  List<_LibraryAsset> _assets = [];
  String _category = 'All';
  String _search = '';
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAssets();
  }

  Future<void> _loadAssets() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_storageKey);

    if (saved == null || saved.isEmpty) {
      _assets = _starterAssets.map((row) {
        return _LibraryAsset(
          id: '${row[1]}_${row[0]}'
              .toLowerCase()
              .replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
          name: row[0],
          category: row[1],
          description: row[2],
          prompt: '',
        );
      }).toList();

      await _saveAssets();
    } else {
      try {
        final decoded = jsonDecode(saved);

        if (decoded is List) {
          _assets = decoded
              .whereType<Map>()
              .map(
                (item) => _LibraryAsset.fromMap(
                  Map<String, dynamic>.from(item),
                ),
              )
              .toList();
        }
      } catch (_) {
        _assets = [];
      }
    }

    if (mounted) {
      setState(() => _loading = false);
    }
  }

  Future<void> _saveAssets() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(
      _storageKey,
      jsonEncode(_assets.map((item) => item.toMap()).toList()),
    );
  }

  List<_LibraryAsset> get _filteredAssets {
    return _assets.where((item) {
      final categoryMatches =
          _category == 'All' || item.category == _category;

      final query = _search.trim().toLowerCase();

      final searchMatches = query.isEmpty ||
          item.name.toLowerCase().contains(query) ||
          item.description.toLowerCase().contains(query) ||
          item.category.toLowerCase().contains(query);

      return categoryMatches && searchMatches;
    }).toList();
  }

  Future<void> _addAsset() async {
    final result = await showDialog<_LibraryAsset>(
      context: context,
      builder: (context) => const _AddLibraryAssetDialog(),
    );

    if (result == null || !mounted) return;

    final duplicate = _assets.any(
      (item) =>
          item.name.toLowerCase() == result.name.toLowerCase() &&
          item.category == result.category,
    );

    if (duplicate) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'This item already exists in this category.',
          ),
        ),
      );
      return;
    }

    setState(() => _assets.insert(0, result));
    await _saveAssets();
  }

  Future<void> _removeAsset(_LibraryAsset asset) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remove asset?'),
        content: Text(
          'Remove "${asset.name}" from your library?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() {
      _assets.removeWhere((item) => item.id == asset.id);
    });

    await _saveAssets();
  }

  IconData _categoryIcon(String category) {
    switch (category) {
      case 'Characters':
        return Icons.face_retouching_natural;
      case 'Locations':
        return Icons.location_city_outlined;
      case 'Vehicles':
        return Icons.directions_car_outlined;
      case 'Institutions':
        return Icons.account_balance_outlined;
      default:
        return Icons.category_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredAssets;

    return Scaffold(
      appBar: AppBar(
        title: const Text('CHARACTER & ASSET LIBRARY'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addAsset,
        icon: const Icon(Icons.add),
        label: const Text('Add asset'),
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              children: [
                Card(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  child: const Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'One reusable library for every cartoon series. '
                      'Add characters, courts, roads, shops, vehicles, '
                      'props and institutions. You can create as many '
                      'characters as each story requires. '
                      'Your library is saved on this device.',
                      style: TextStyle(height: 1.45),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (value) {
                    setState(() => _search = value);
                  },
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText:
                        'Search characters, places, vehicles...',
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 42,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final category in _categories)
                        Padding(
                          padding: const EdgeInsets.only(right: 7),
                          child: ChoiceChip(
                            label: Text(category),
                            selected: _category == category,
                            onSelected: (_) {
                              setState(() => _category = category);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${visible.length} items • ${_assets.length} saved',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 8),
                if (visible.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No matching assets. Use + to add one.',
                      ),
                    ),
                  ),
                for (final asset in visible)
                  Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Icon(_categoryIcon(asset.category)),
                      ),
                      title: Text(asset.name),
                      subtitle: Text(
                        '${asset.category} • ${asset.description}',
                      ),
                      isThreeLine: true,
                      trailing: IconButton(
                        tooltip: 'Remove',
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => _removeAsset(asset),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                const Text(
                  'Note: These are reusable asset profiles and descriptions. '
                  'Actual 3D models and rendered images will be connected '
                  'in a later development stage.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
    );
  }
}

class _LibraryAsset {
  final String id;
  final String name;
  final String category;
  final String description;
  final String prompt;

  const _LibraryAsset({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.prompt,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'description': description,
      'prompt': prompt,
    };
  }

  factory _LibraryAsset.fromMap(Map<String, dynamic> map) {
    return _LibraryAsset(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Untitled',
      category: map['category']?.toString() ?? 'Props & Objects',
      description: map['description']?.toString() ?? '',
      prompt: map['prompt']?.toString() ?? '',
    );
  }
}

class _AddLibraryAssetDialog extends StatefulWidget {
  const _AddLibraryAssetDialog({super.key});

  @override
  State<_AddLibraryAssetDialog> createState() =>
      _AddLibraryAssetDialogState();
}

class _AddLibraryAssetDialogState
    extends State<_AddLibraryAssetDialog> {
  final _formKey = GlobalKey<FormState>();

  final _name = TextEditingController();
  final _description = TextEditingController();
  final _prompt = TextEditingController();

  String _category = 'Characters';

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _prompt.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Add reusable asset'),
      content: SizedBox(
        width: 420,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Name',
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Enter a name.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _category,
                  decoration: const InputDecoration(
                    labelText: 'Category',
                  ),
                  items: const [
                    'Characters',
                    'Locations',
                    'Vehicles',
                    'Props & Objects',
                    'Institutions',
                  ].map((value) {
                    return DropdownMenuItem(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _category = value ?? 'Characters';
                    });
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _description,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Description / identity details',
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _prompt,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Visual prompt (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;

            Navigator.pop(
              context,
              _LibraryAsset(
                id: DateTime.now()
                    .microsecondsSinceEpoch
                    .toString(),
                name: _name.text.trim(),
                category: _category,
                description: _description.text.trim(),
                prompt: _prompt.text.trim(),
              ),
            );
          },
          child: const Text('SAVE ASSET'),
        ),
      ],
    );
  }
}
