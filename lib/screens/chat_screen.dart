import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image/image.dart' as img;
import 'package:file_saver/file_saver.dart';

import 'subscription_screen.dart';
import 'chat_history_screen.dart';
import 'profile_screen.dart';
import 'settings_screen.dart';
import 'voice_chat_screen.dart';
import '../services/chat_history_storage.dart';
import '../services/pdf_export_service.dart';
import '../config/backend_config.dart';

class ChatScreen extends StatefulWidget {
  final String mode;

  const ChatScreen({
    super.key,
    required this.mode,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<_ChatMessage> _messages = [];

  static final Uri _streamUrl = BackendConfig.chatStream;

  String _conversationId = '';
  DateTime _conversationCreated = DateTime.now();

  bool _isLoading = false;
  bool _isSaving = false;
  bool _isListening = false;
  bool _speechReady = false;
  bool _manuallyStopped = false;

  String _generationStatus = 'thinking';
  late String _selectedMode;

  // Server request ID may be updated by the Worker. The local ID is kept
  // separately so an old stream cannot modify or finish a newer request.
  String _activeRequestId = '';
  String _activeLocalRequestId = '';

  http.Client? _streamClient;

  final stt.SpeechToText _speech = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final ImagePicker _imagePicker = ImagePicker();

  String? _attachmentName;
  String? _attachmentMime;
  String? _attachmentBase64;
  String? _attachmentText;

  Uint8List? _attachmentPreviewBytes;

  bool _attachmentIsVideo = false;
  String _attachmentAction = 'analyze';

  @override
  void initState() {
    super.initState();

    _conversationId =
        DateTime.now().microsecondsSinceEpoch.toString();

    _selectedMode = _normalizeMode(widget.mode);

    _controller.addListener(_onComposerChanged);

    _initializeSpeech();
  }

  @override
  void dispose() {
    _controller.removeListener(_onComposerChanged);
    _controller.dispose();
    _scrollController.dispose();

    final client = _streamClient;
    _streamClient = null;
    if (client != null) {
      try {
        client.close();
      } catch (_) {}
    }

    _speech.cancel();
    _tts.stop();

    super.dispose();
  }

  void _closeStreamClient(http.Client client) {
    if (!identical(_streamClient, client)) return;

    _streamClient = null;
    try {
      client.close();
    } catch (_) {}
  }

  void _onComposerChanged() {
    if (mounted) setState(() {});
  }

  void _openVoiceConversation() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const VoiceChatScreen(),
      ),
    );
  }

  Future<SharedPreferences> get _prefs async {
    return SharedPreferences.getInstance();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;

      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  String? _compactImageForHistory(String? encoded) {
    if (encoded == null || encoded.isEmpty) return null;
    try {
      final decoded = img.decodeImage(base64Decode(encoded));
      if (decoded == null) return null;
      final resized = img.copyResize(
        decoded,
        width: decoded.width >= decoded.height ? 640 : null,
        height: decoded.height > decoded.width ? 640 : null,
      );
      return base64Encode(img.encodeJpg(resized, quality: 68));
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _conversationToJson() {
    final validMessages = _messages
        .where((message) => !message.isError)
        .map((message) => {
              'text': message.text,
              'isUser': message.isUser,
              'imageBase64': _compactImageForHistory(message.imageBase64),
              'imageMime': message.imageBase64 != null
                  ? 'image/jpeg'
                  : message.imageMime,
              'attachmentName': message.attachmentName,
              'attachmentMime': message.attachmentMime,
            })
        .toList();

    final firstUserMessage = _messages.firstWhere(
      (message) => message.isUser && !message.isError,
      orElse: () => _ChatMessage(
        text: 'New chat',
        isUser: true,
      ),
    );

    return {
      'id': _conversationId,
      'title': firstUserMessage.text.length > 60
          ? '${firstUserMessage.text.substring(0, 60)}...'
          : firstUserMessage.text,
      'createdAt': _conversationCreated.toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
      'messages': validMessages,
    };
  }

  Future<void> _saveConversation() async {
    final prefs = await _prefs;

    final saveHistory =
        prefs.getBool('mafix_save_chat_history') ?? true;

    if (!saveHistory) return;

    if (_messages.where((m) => !m.isError).isEmpty) return;

    while (_isSaving) {
      await Future<void>.delayed(
        const Duration(milliseconds: 50),
      );
    }

    _isSaving = true;

    try {
      final historyKey = await mafixChatHistoryKey();
      final raw = prefs.getString(historyKey);

      List<dynamic> conversations = [];

      if (raw != null && raw.isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);

          if (decoded is List) {
            conversations = decoded;
          }
        } catch (_) {
          conversations = [];
        }
      }

      final current = _conversationToJson();

      final index = conversations.indexWhere(
        (item) =>
            item is Map &&
            item['id']?.toString() == _conversationId,
      );

      if (index >= 0) {
        conversations[index] = current;
      } else {
        conversations.insert(0, current);
      }

      conversations.sort((a, b) {
        final dateA = a is Map
            ? DateTime.tryParse(
                a['updatedAt']?.toString() ?? '',
              )
            : null;

        final dateB = b is Map
            ? DateTime.tryParse(
                b['updatedAt']?.toString() ?? '',
              )
            : null;

        return (dateB ?? DateTime(2000))
            .compareTo(dateA ?? DateTime(2000));
      });

      if (conversations.length > 100) {
        conversations = conversations.take(100).toList();
      }

      await prefs.setString(
        historyKey,
        jsonEncode(conversations),
      );
    } catch (e) {
      debugPrint('Mafix AI save error: $e');
    } finally {
      _isSaving = false;
    }
  }

  Future<void> _loadConversationData(
    Map<dynamic, dynamic> conversation,
  ) async {
    final storedMessages = conversation['messages'];

    if (storedMessages is! List) return;

    final restored = <_ChatMessage>[];

    for (final item in storedMessages) {
      if (item is! Map) continue;

      final text = item['text']?.toString() ?? '';

      if (text.trim().isEmpty) continue;

      restored.add(
        _ChatMessage(
          text: text,
          isUser: item['isUser'] == true,
          imageBase64: item['imageBase64']?.toString(),
          imageMime: item['imageMime']?.toString(),
          attachmentName: item['attachmentName']?.toString(),
          attachmentMime: item['attachmentMime']?.toString(),
        ),
      );
    }

    if (!mounted) return;

    setState(() {
      _messages
        ..clear()
        ..addAll(restored);

      _conversationId =
          conversation['id']?.toString() ??
          DateTime.now().microsecondsSinceEpoch.toString();

      _conversationCreated = DateTime.tryParse(
            conversation['createdAt']?.toString() ?? '',
          ) ??
          DateTime.now();
    });

    _scrollToBottom();
  }

  Future<void> _openConversation(
    ChatHistoryItem item,
  ) async {
    try {
      final prefs = await _prefs;
      final historyKey = await mafixChatHistoryKey();
      final raw = prefs.getString(historyKey);

      if (raw == null || raw.isEmpty) {
        _showSnack('No saved conversations were found.');
        return;
      }

      final decoded = jsonDecode(raw);

      if (decoded is! List) {
        _showSnack('The saved history could not be read.');
        return;
      }

      Map<dynamic, dynamic>? selected;

      for (final entry in decoded) {
        if (entry is Map &&
            entry['id']?.toString() == item.id) {
          selected = entry;
          break;
        }
      }

      if (selected == null) {
        _showSnack('This conversation no longer exists.');
        return;
      }

      await _loadConversationData(selected);
    } catch (e) {
      _showSnack('Could not open this conversation.');
      debugPrint('Mafix AI open history error: $e');
    }
  }

  Future<void> _deleteConversation(ChatHistoryItem item) async {
    try {
      final prefs = await _prefs;
      final historyKey = await mafixChatHistoryKey();
      final raw = prefs.getString(historyKey);

      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw);

        if (decoded is List) {
          decoded.removeWhere(
            (entry) =>
                entry is Map &&
                entry['id']?.toString() == item.id,
          );

          await prefs.setString(
            historyKey,
            jsonEncode(decoded),
          );
        }
      }

      if (_conversationId == item.id && mounted) {
        setState(() {
          _messages.clear();

          _conversationId =
              DateTime.now().microsecondsSinceEpoch.toString();

          _conversationCreated = DateTime.now();
        });
      }
    } catch (e) {
      debugPrint('Mafix AI delete history error: $e');
      _showSnack('Could not delete this conversation.');
    }
  }

  Future<void> _startNewChat() async {
    if (_isLoading) return;

    await _saveConversation();

    if (!mounted) return;

    setState(() {
      _messages.clear();
      _controller.clear();

      _conversationId =
          DateTime.now().microsecondsSinceEpoch.toString();

      _conversationCreated = DateTime.now();
    });

    FocusScope.of(context).unfocus();
  }

  Future<void> _initializeSpeech() async {
    try {
      _speechReady = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;

          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (error) {
          if (!mounted) return;

          setState(() => _isListening = false);

          _showSnack('Microphone: ${error.errorMsg}');
        },
      );
    } catch (e) {
      debugPrint('Speech initialization error: $e');
    }
  }

  Future<void> _toggleSpeechToText() async {
    if (_isListening) {
      await _speech.stop();

      if (mounted) {
        setState(() => _isListening = false);
      }

      return;
    }

    if (!_speechReady) {
      await _initializeSpeech();
    }

    if (!_speechReady) {
      _showSnack(
        'Speech recognition is unavailable. Check microphone permission.',
      );
      return;
    }

    await _speech.listen(
      onResult: (result) {
        if (!mounted) return;

        setState(() {
          _controller.text = result.recognizedWords;

          _controller.selection = TextSelection.collapsed(
            offset: _controller.text.length,
          );
        });
      },
      listenFor: const Duration(seconds: 60),
      pauseFor: const Duration(seconds: 4),
    );

    if (mounted) {
      setState(() => _isListening = true);
    }
  }

  Future<void> _stopGeneration() async {
    if (!_isLoading || _manuallyStopped) return;

    _manuallyStopped = true;

    final serverRequestId = _activeRequestId;
    final localRequestId = _activeLocalRequestId;
    final client = _streamClient;

    if (mounted) {
      setState(() {
        _generationStatus = 'stopped';
      });
    }

    // If Stop is pressed while the conversation is still being saved,
    // there is not yet a stream client. Invalidate the local request so
    // _sendMessage exits before opening a network connection.
    if (client == null) {
      if (_activeLocalRequestId == localRequestId) {
        _activeLocalRequestId = '';
        _activeRequestId = '';
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
      return;
    }

    // Notify the Worker before closing the HTTP stream.
    if (serverRequestId.isNotEmpty) {
      try {
        await http.post(
          BackendConfig.stop,
          headers: await _authenticatedHeaders(json: true),
          body: jsonEncode({
            'request_id': serverRequestId,
          }),
        ).timeout(const Duration(seconds: 4));
      } catch (_) {}
    }

    // Close only the client belonging to this request. Never close a
    // newer request's client if the user has already started another one.
    if (_activeLocalRequestId == localRequestId) {
      _closeStreamClient(client);
    }

    if (mounted &&
        _activeLocalRequestId == localRequestId) {
      setState(() {
        _generationStatus = 'stopped';
      });
    }
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      final image = await _imagePicker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 2048,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (bytes.length > 8 * 1024 * 1024) {
        _showSnack('Please choose an image smaller than 8 MB.');
        return;
      }

      final ext = image.name.toLowerCase().split('.').last;

      final mime = ext == 'png'
          ? 'image/png'
          : ext == 'webp'
              ? 'image/webp'
              : 'image/jpeg';

      setState(() {
        _attachmentName = image.name;
        _attachmentMime = mime;
        _attachmentBase64 = base64Encode(bytes);
        _attachmentText = null;
        _attachmentPreviewBytes = bytes;
        _attachmentIsVideo = false;
        _attachmentAction = 'analyze';
      });
    } catch (e) {
      _showSnack('Could not open image: $e');
    }
  }

  Future<void> _pickDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'txt', 'md', 'csv'],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;

      if (bytes == null) {
        _showSnack(
          'Could not read the selected file. Please try again.',
        );
        return;
      }

      if (bytes.length > 8 * 1024 * 1024) {
        _showSnack('Please choose a file smaller than 8 MB.');
        return;
      }

      final ext = (file.extension ?? '').toLowerCase();

      if (ext == 'pdf') {
        setState(() {
          _attachmentName = file.name;
          _attachmentMime = 'application/pdf';
          _attachmentBase64 = base64Encode(bytes);
          _attachmentText = null;
          _attachmentPreviewBytes = null;
          _attachmentIsVideo = false;
          _attachmentAction = 'analyze';
        });
      } else {
        final content = utf8.decode(
          bytes,
          allowMalformed: true,
        );

        setState(() {
          _attachmentName = file.name;
          _attachmentMime = 'text/plain';
          _attachmentBase64 = null;
          _attachmentText = content;
          _attachmentPreviewBytes = null;
          _attachmentIsVideo = false;
          _attachmentAction = 'analyze';
        });
      }
    } catch (e) {
      _showSnack('Could not open file: $e');
    }
  }

  Future<void> _pickVideo() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: [
          'mp4',
          'mov',
          'webm',
          'avi',
          'mkv',
        ],
        withData: true,
      );

      if (result == null || result.files.isEmpty) return;

      final file = result.files.single;
      final bytes = file.bytes;

      if (bytes == null) {
        _showSnack('Ba a iya karanta video ɗin ba.');
        return;
      }

      if (bytes.length > 16 * 1024 * 1024) {
        _showSnack('Video ya wuce 16 MB. Zaɓi ƙarami.');
        return;
      }

      final ext = (file.extension ?? 'mp4').toLowerCase();

      final mime = {
            'mp4': 'video/mp4',
            'mov': 'video/quicktime',
            'webm': 'video/webm',
            'avi': 'video/x-msvideo',
            'mkv': 'video/x-matroska',
          }[ext] ??
          'video/mp4';

      setState(() {
        _attachmentName = file.name;
        _attachmentMime = mime;
        _attachmentBase64 = base64Encode(bytes);
        _attachmentText = null;
        _attachmentPreviewBytes = null;
        _attachmentIsVideo = true;
        _attachmentAction = 'video';
      });
    } catch (e) {
      _showSnack('An kasa zaɓen video: $e');
    }
  }

  Future<void> _runImageAction({
    required bool generate,
  }) async {
    if (_isLoading) return;

    final prompt = _controller.text.trim();

    if (prompt.isEmpty) {
      _showSnack(
        generate
            ? 'Rubuta bayanin hoton da kake so.'
            : 'Bayyana yadda kake son a gyara hoton.',
      );
      return;
    }

    if (!generate &&
        (_attachmentBase64 == null ||
            !(_attachmentMime?.startsWith('image/') ?? false))) {
      _showSnack('Da farko zaɓi hoton da kake son gyarawa.');
      return;
    }

    final url = generate
        ? BackendConfig.imageGenerate
        : BackendConfig.imageEdit;

    final assistantIndex = _messages.length + 1;

    String? imageB64 = _attachmentBase64;
    String? imageMime = _attachmentMime;

    if (!generate && imageB64 != null) {
      try {
        final decoded = img.decodeImage(
          base64Decode(imageB64),
        );

        if (decoded == null) {
          throw Exception('Ba a iya karanta hoton ba.');
        }

        final resized = img.copyResize(
          decoded,
          width: decoded.width >= decoded.height ? 511 : null,
          height: decoded.height > decoded.width ? 511 : null,
        );

        imageB64 = base64Encode(img.encodePng(resized));
        imageMime = 'image/png';
      } catch (e) {
        _showSnack('Could not prepare the image for editing: $e');
        return;
      }
    }

    final imageFileName = _attachmentName;

    setState(() {
      _messages.add(
        _ChatMessage(
          text: prompt,
          isUser: true,
          imageBase64: generate ? null : _attachmentBase64,
          imageMime: generate ? null : _attachmentMime,
        ),
      );

      _messages.add(
        _ChatMessage(
          text: generate
              ? 'Mafix AI is creating your image…'
              : 'Mafix AI is editing your image…',
          isUser: false,
        ),
      );

      _controller.clear();
      _isLoading = true;

      _generationStatus = generate
          ? 'creating_image'
          : 'editing_image';

      _clearAttachmentFields();
    });

    _scrollToBottom();
    await _saveConversation();

    try {
      final response = await http.post(
        url,
        headers: await _authenticatedHeaders(json: true),
        body: jsonEncode({
          'prompt': prompt,
          'message': prompt,
          'image_base64': imageB64,
          'file_base64': imageB64,
          'mime_type': imageMime,
          'file_name': imageFileName,
          'mode': _selectedMode,
        }),
      ).timeout(const Duration(seconds: 180));

      dynamic data;

      try {
        data = jsonDecode(response.body);
      } catch (_) {
        throw Exception('Invalid response from image server.');
      }

      if (response.statusCode != 200 || data is! Map) {
        throw Exception(
          data is Map
              ? data['error'] ?? 'Image request failed'
              : 'HTTP ${response.statusCode}',
        );
      }

      final reply = (
        data['reply'] ??
        data['message'] ??
        (generate ? 'Image created.' : 'Image edited.')
      ).toString();

      final out = data['image_base64'] ??
          data['image'] ??
          data['output_base64'];

      final clean = out is String && out.trim().isNotEmpty
          ? out.replaceFirst(
              RegExp(r'^data:image/[^;]+;base64,'),
              '',
            )
          : null;

      if (clean == null) {
        throw Exception('The image service returned no image data.');
      }

      if (!mounted) return;

      setState(() {
        _messages[assistantIndex] = _ChatMessage(
          text: reply,
          isUser: false,
          imageBase64: clean,
          imageMime: (
            data['image_mime_type'] ??
            data['mime_type'] ??
            'image/png'
          ).toString(),
        );
      });

      await _saveConversation();
    } catch (e) {
      if (mounted) {
        setState(() {
          _messages[assistantIndex] = _ChatMessage(
            text:
                'Image ${generate ? 'generation' : 'editing'} failed: $e',
            isUser: false,
            isError: true,
          );
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _generationStatus = 'thinking';
        });
      }
    }
  }

  void _clearAttachmentFields() {
    _attachmentName = null;
    _attachmentMime = null;
    _attachmentBase64 = null;
    _attachmentText = null;
    _attachmentPreviewBytes = null;
    _attachmentIsVideo = false;
    _attachmentAction = 'analyze';
  }

  void _clearAttachment() {
    setState(() {
      _clearAttachmentFields();
    });
  }

  Future<void> _sendAttachmentMessage(
    String prompt,
    int assistantIndex,
    String fileName,
    String? mimeType,
    String? fileBase64,
    String? fileText,
  ) async {
    final uri = mimeType?.startsWith('video/') == true
        ? BackendConfig.video
        : BackendConfig.attachment;

    final response = await http.post(
      uri,
      headers: await _authenticatedHeaders(json: true),
      body: jsonEncode({
        'message': prompt,
        'file_name': fileName,
        'mime_type': mimeType,
        'file_base64': fileBase64,
        'file_text': fileText,
        'mode': _selectedMode,
        'prompt': prompt,
      }),
    ).timeout(const Duration(seconds: 90));

    dynamic data;

    try {
      data = jsonDecode(response.body);
    } catch (_) {}

    if (response.statusCode != 200 ||
        data is! Map ||
        data['reply'] == null) {
      throw Exception(
        data is Map
            ? data['error'] ?? 'Attachment analysis failed'
            : 'HTTP ${response.statusCode}',
      );
    }

    if (!mounted) return;

    setState(() {
      _messages[assistantIndex] = _ChatMessage(
        text: data['reply'].toString(),
        isUser: false,
      );
    });

    await _saveConversation();
  }

  Future<String?> _firebaseMemoryToken() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) return null;
      final token = await user.getIdToken();
      if (token == null || token.trim().isEmpty) return null;
      return token;
    } catch (error) {
      debugPrint('MAFIX memory token error: $error');
      return null;
    }
  }

  Future<Map<String, String>> _authenticatedHeaders({
    required bool json,
    bool eventStream = false,
  }) async {
    final headers = <String, String>{
      'Accept': eventStream ? 'text/event-stream' : 'application/json',
      if (json) 'Content-Type': 'application/json',
      if (eventStream) 'Cache-Control': 'no-cache',
    };
    final token = await _firebaseMemoryToken();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    return headers;
  }

  Future<void> _exportConversationPdf() async {
    if (_isLoading) {
      _showSnack('Wait until the current response finishes before exporting.');
      return;
    }

    final exportMessages = <ConversationPdfMessage>[];
    for (final message in _messages) {
      if (message.isError) continue;

      var content = message.text.trim();
      if (message.imageBase64 != null && message.imageBase64!.isNotEmpty) {
        final label = message.attachmentName?.trim();
        content = [
          if (content.isNotEmpty) content,
          '[Image${label == null || label.isEmpty ? '' : ': $label'}]',
        ].join('\n');
      }
      if (content.isEmpty) continue;

      exportMessages.add(
        ConversationPdfMessage(
          role: message.isUser ? 'You' : 'Mafix AI',
          content: content,
        ),
      );
    }

    if (exportMessages.isEmpty) {
      _showSnack('There is no conversation content to export yet.');
      return;
    }

    try {
      final firstUserMessage = _messages.firstWhere(
        (message) => message.isUser && !message.isError,
        orElse: () => _ChatMessage(text: 'Mafix AI Conversation', isUser: true),
      );
      final rawTitle = firstUserMessage.text.trim();
      final title = rawTitle.isEmpty
          ? 'Mafix AI Conversation'
          : rawTitle.length > 90
              ? '${rawTitle.substring(0, 90)}...'
              : rawTitle;

      final bytes = await PdfExportService.createConversation(
        title: title,
        messages: exportMessages,
      );

      final savedPath = await FileSaver.instance.saveFile(
        name: 'mafix_ai_conversation_${DateTime.now().millisecondsSinceEpoch}',
        bytes: bytes,
        fileExtension: 'pdf',
        mimeType: MimeType.pdf,
      );

      if (!mounted) return;
      if (savedPath.trim().isEmpty) {
        _showSnack('PDF was not saved. Please try again.');
      } else {
        _showSnack('Conversation PDF saved successfully.');
      }
    } catch (error) {
      debugPrint('MAFIX PDF export error: $error');
      if (mounted) _showSnack('Could not create the PDF: $error');
    }
  }

  String? _explicitMemoryContent(String message) {
    final value = message.trim();
    if (value.isEmpty) return null;

    final patterns = <RegExp>[
      RegExp(
        r'^(?:please\s+)?remember(?:\s+that|\s+this)?\s*[:,-]?\s*(.+)$',
        caseSensitive: false,
        dotAll: true,
      ),
      RegExp(
        r'^(?:ka\s+tuna|ki\s+tuna|a\s+tuna|ka\s+rike|ki\s+rike|a\s+rike|ka\s+riƙe|ki\s+riƙe|a\s+riƙe)\s+(?:cewa\s+)?(.+)$',
        caseSensitive: false,
        dotAll: true,
      ),
    ];

    for (final pattern in patterns) {
      final match = pattern.firstMatch(value);
      final content = match?.group(1)?.trim();
      if (content != null && content.isNotEmpty) {
        return content.length > 5000 ? content.substring(0, 5000) : content;
      }
    }
    return null;
  }

  Future<Map<String, dynamic>?> _saveExplicitMemoryIfRequested(
    String message,
  ) async {
    final content = _explicitMemoryContent(message);
    if (content == null) return null;

    try {
      final token = await _firebaseMemoryToken();
      if (token == null) return null;

      final response = await http.post(
        BackendConfig.memories,
        headers: {
          'Authorization': 'Bearer $token',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'content': content,
          'category': 'explicit',
        }),
      ).timeout(const Duration(seconds: 3));

      if (response.statusCode != 201) {
        debugPrint('MAFIX memory save failed: HTTP ${response.statusCode}');
        return null;
      }

      final decoded = jsonDecode(response.body);
      if (decoded is Map && decoded['memory'] is Map) {
        _showSnack('Saved to Mafix memory.');
        return Map<String, dynamic>.from(decoded['memory'] as Map);
      }
    } catch (error) {
      debugPrint('MAFIX memory save skipped: $error');
    }
    return null;
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();

    if ((text.isEmpty && _attachmentName == null) || _isLoading) {
      return;
    }

    // Handle explicit image creation/editing requests through the
    // dedicated Cloudflare image endpoints. Other chat and file requests
    // continue through their existing paths.
    final hasImageAttachment =
        _attachmentBase64 != null &&
        (_attachmentMime?.startsWith('image/') ?? false);

    if (hasImageAttachment && _isImageEditRequest(text)) {
      await _runImageAction(generate: false);
      return;
    }

    if (!hasImageAttachment && _isImageGenerationRequest(text)) {
      await _runImageAction(generate: true);
      return;
    }

    final attachmentName = _attachmentName;
    final attachmentMime = _attachmentMime;
    final attachmentBase64 = _attachmentBase64;
    final attachmentText = _attachmentText;
    final attachmentAction = _attachmentAction;

    final prompt = text.isEmpty
        ? 'Please analyze the attached file.'
        : text;

    final previousMessages = List<_ChatMessage>.from(_messages);

    final requestId =
        DateTime.now().microsecondsSinceEpoch.toString();

    final assistantIndex = _messages.length + 1;

    _manuallyStopped = false;
    _activeLocalRequestId = requestId;
    _activeRequestId = requestId;

    setState(() {
      _messages.add(
        _ChatMessage(
          text: attachmentName == null
              ? prompt
              : '$prompt\n\n📎 $attachmentName',
          isUser: true,
          imageBase64: attachmentMime?.startsWith('image/') == true
              ? attachmentBase64
              : null,
          imageMime: attachmentMime,
          attachmentName: attachmentName,
          attachmentMime: attachmentMime,
        ),
      );

      _messages.add(
        const _ChatMessage(
          text: '',
          isUser: false,
        ),
      );

      _controller.clear();

      _clearAttachmentFields();

      _isLoading = true;
      _generationStatus = 'thinking';
    });

    FocusScope.of(context).unfocus();
    _scrollToBottom();

    http.Client? client;
    var receivedToken = false;
    var streamCompleted = false;
    var serverStopped = false;

    // Text received from SSE is revealed progressively in the chat UI.
    // This also handles providers that send a large text block as one token.
    var pendingAssistantText = '';
    Timer? revealTimer;
    Completer<void>? revealCompleter;

    bool isCurrentRequest() {
      return mounted &&
          _activeLocalRequestId == requestId &&
          !_manuallyStopped;
    }

    void appendAssistantText(String chunk) {
      if (!mounted ||
          _activeLocalRequestId != requestId ||
          assistantIndex >= _messages.length ||
          chunk.isEmpty) {
        return;
      }

      final old = _messages[assistantIndex];

      _messages[assistantIndex] = _ChatMessage(
        text: old.text + chunk,
        isUser: false,
      );

      setState(() {});
      _scrollToBottom();
    }

    void finishRevealQueue() {
      revealTimer?.cancel();
      revealTimer = null;

      final completer = revealCompleter;
      revealCompleter = null;

      if (completer != null && !completer.isCompleted) {
        completer.complete();
      }
    }

    void startRevealTimer() {
      if (revealTimer?.isActive == true) return;

      revealTimer = Timer.periodic(
        const Duration(milliseconds: 24),
        (timer) {
          if (!mounted || _activeLocalRequestId != requestId) {
            pendingAssistantText = '';
            finishRevealQueue();
            return;
          }

          if (pendingAssistantText.isEmpty) {
            finishRevealQueue();
            return;
          }

          // Reveal one word at a time. Very long words are split into
          // short pieces so the UI never appears frozen on a long token.
          final whitespace = RegExp(r'\s').firstMatch(
            pendingAssistantText,
          );

          final int revealLength;
          if (whitespace != null) {
            revealLength = whitespace.end;
          } else if (pendingAssistantText.length > 24) {
            revealLength = 24;
          } else {
            revealLength = pendingAssistantText.length;
          }

          final visible = pendingAssistantText.substring(
            0,
            revealLength,
          );

          pendingAssistantText = pendingAssistantText.substring(
            revealLength,
          );

          appendAssistantText(visible);

          if (pendingAssistantText.isEmpty) {
            finishRevealQueue();
          }
        },
      );
    }

    void updateAssistant(String chunk) {
      if (!isCurrentRequest() ||
          assistantIndex >= _messages.length ||
          chunk.isEmpty) {
        return;
      }

      pendingAssistantText += chunk;
      startRevealTimer();
    }

    Future<void> waitForRevealQueue() {
      if (pendingAssistantText.isEmpty) {
        return Future<void>.value();
      }

      final completer = revealCompleter ??= Completer<void>();
      startRevealTimer();
      return completer.future;
    }

    try {
      // Save history in the background. Waiting for local storage here
      // delayed the first network request and made Chat feel slow to start.
      unawaited(_saveConversation());

      // Save explicit memory requests first. The Worker then retrieves the
      // semantically relevant memories from BGE-M3 + Vectorize for this query.
      await _saveExplicitMemoryIfRequested(text);
      final messageWithMemory = prompt;

      if (!mounted ||
          _activeLocalRequestId != requestId ||
          _manuallyStopped) {
        return;
      }

      if (attachmentAction == 'video' &&
          attachmentName != null) {
        await _sendAttachmentMessage(
          messageWithMemory.isEmpty
              ? 'Summarize this video and let me ask questions about its contents and timestamps.'
              : messageWithMemory,
          assistantIndex,
          attachmentName,
          attachmentMime,
          attachmentBase64,
          attachmentText,
        );
        return;
      }

      if (attachmentName != null) {
        await _sendAttachmentMessage(
          messageWithMemory,
          assistantIndex,
          attachmentName,
          attachmentMime,
          attachmentBase64,
          attachmentText,
        );
        return;
      }

      client = http.Client();
      _streamClient = client;

      final request = http.Request(
        'POST',
        _streamUrl,
      )
        ..headers.addAll(
          await _authenticatedHeaders(json: true, eventStream: true),
        )
        ..body = jsonEncode({
          'message': messageWithMemory,
          'mode': _selectedMode,
          'request_id': requestId,
          'history': previousMessages
              .where((m) => !m.isError)
              .map((m) => {
                    'role': m.isUser ? 'user' : 'assistant',
                    'text': m.text,
                  })
              .toList(),
        });

      final response = await client.send(request).timeout(
        const Duration(seconds: 75),
      );

      if (!isCurrentRequest()) return;

      if (response.statusCode != 200) {
        final errorBody = await response.stream.bytesToString();

        dynamic decoded;

        try {
          decoded = jsonDecode(errorBody);
        } catch (_) {}

        throw Exception(
          decoded is Map
              ? decoded['error'] ?? 'HTTP ${response.statusCode}'
              : 'HTTP ${response.statusCode}',
        );
      }

      var buffer = '';

      void processSseEvent(String event) {
        if (!isCurrentRequest() || streamCompleted) return;

        for (final line in event.split('\n')) {
          if (!line.startsWith('data:')) continue;

          final raw = line.substring(5).trim();

          if (raw.isEmpty || raw == '[DONE]') continue;

          dynamic payload;

          try {
            payload = jsonDecode(raw);
          } catch (_) {
            continue;
          }

          if (payload is! Map) continue;

          final returnedRequestId =
              payload['request_id'] ?? payload['requestId'];

          if (returnedRequestId != null &&
              returnedRequestId.toString().isNotEmpty &&
              _activeLocalRequestId == requestId) {
            _activeRequestId = returnedRequestId.toString();
          }

          switch (payload['type']) {
            case 'status':
              if (isCurrentRequest()) {
                setState(() {
                  _generationStatus =
                      payload['status']?.toString() ?? 'thinking';
                });
              }
              break;

            case 'token':
              final token = payload['text']?.toString() ?? '';

              if (token.isNotEmpty) {
                receivedToken = true;
                updateAssistant(token);
              }
              break;

            case 'error':
              streamCompleted = true;
              throw Exception(
                payload['error'] ?? 'AI stream failed',
              );

            case 'done':
              streamCompleted = true;

              if (payload['image_base64'] != null) {
                receivedToken = true;

                final imageB64 =
                    payload['image_base64'].toString();

                final answer =
                    payload['answer']?.toString() ??
                    'Here is the image you requested.';

                final mimeType =
                    payload['mime_type']?.toString() ??
                    payload['image_mime_type']?.toString() ??
                    'image/png';

                if (isCurrentRequest() &&
                    assistantIndex < _messages.length) {
                  setState(() {
                    _messages[assistantIndex] = _ChatMessage(
                      text: answer,
                      isUser: false,
                      imageBase64: imageB64,
                      imageMime: mimeType,
                    );
                  });
                  _scrollToBottom();
                }
              } else if (!receivedToken &&
                  payload['answer'] != null &&
                  payload['answer'].toString().isNotEmpty) {
                receivedToken = true;
                updateAssistant(payload['answer'].toString());
              }
              break;

            case 'stopped':
              streamCompleted = true;
              serverStopped = true;
              if (mounted && _activeLocalRequestId == requestId) {
                setState(() {
                  _generationStatus = 'stopped';
                });
              }
              break;
          }
        }
      }

      await for (final bytes
          in response.stream.transform(utf8.decoder)) {
        if (!isCurrentRequest()) break;

        buffer += bytes.replaceAll('\r\n', '\n');

        while (buffer.contains('\n\n')) {
          if (!isCurrentRequest()) break;

          final boundary = buffer.indexOf('\n\n');
          final event = buffer.substring(0, boundary);
          buffer = buffer.substring(boundary + 2);

          processSseEvent(event);

          if (streamCompleted || !isCurrentRequest()) break;
        }

        if (streamCompleted || !isCurrentRequest()) break;
      }

      if (isCurrentRequest() &&
          !streamCompleted &&
          buffer.trim().isNotEmpty) {
        processSseEvent(buffer);
      }

      // Let any text already received from SSE finish appearing before
      // the loading indicator is removed and the final history is saved.
      await waitForRevealQueue();

      if (isCurrentRequest() &&
          !receivedToken &&
          !serverStopped) {
        throw Exception(
          streamCompleted
              ? 'AI returned an empty response.'
              : 'The connection ended before Mafix AI replied.',
        );
      }

      if (_activeLocalRequestId == requestId) {
        await _saveConversation();
      }
    } catch (e) {
      if (mounted &&
          _activeLocalRequestId == requestId &&
          !_manuallyStopped &&
          !receivedToken) {
        setState(() {
          if (assistantIndex < _messages.length) {
            _messages[assistantIndex] = _ChatMessage(
              text: 'Mafix AI error:\n${e.toString()}',
              isUser: false,
              isError: true,
            );
          }
        });
      } else if (mounted &&
          _activeLocalRequestId == requestId &&
          !_manuallyStopped &&
          receivedToken) {
        _showSnack(
          'Connection ended. The received answer was kept.',
        );
      }
    } finally {
      // If the stream ended with an error or Stop was pressed, preserve
      // and finish displaying the text that had already arrived.
      await waitForRevealQueue();
      finishRevealQueue();

      if (client != null) {
        _closeStreamClient(client);
      }

      // An older request must never reset the loading state or IDs of
      // a newer request started after the previous one was stopped.
      if (mounted &&
          _activeLocalRequestId == requestId) {
        setState(() {
          _isLoading = false;
          _activeRequestId = '';
          _activeLocalRequestId = '';
          _generationStatus =
              (_manuallyStopped || serverStopped)
                  ? 'stopped'
                  : 'thinking';
        });

        _scrollToBottom();
        await _saveConversation();
      }
    }
  }

  bool _isImageGenerationRequest(String value) {
    final text = value
        .toLowerCase()
        .replaceAll('ƙ', 'k')
        .replaceAll('ɓ', 'b')
        .replaceAll('ɗ', 'd');

    final directEnglish = RegExp(
      r'\b(create|generate|draw|make|produce|render)\b'
      r'.{0,80}\b(image|picture|photo|illustration|drawing|artwork)\b',
    );

    final directHausa = RegExp(
      r'\b(kirkira|samar|zana|zana|yi)\b'
      r'.{0,60}\b(hoto|hoton|zane)\b',
    );

    final requestEnglish = RegExp(
      r'\b(i want|i need|please make|please create|please draw|'
      r'can you create|can you generate|make me|draw me)\b'
      r'.{0,100}\b(image|picture|photo|illustration|artwork)\b',
    );

    final requestHausa = RegExp(
      r'\b(ina so|ina bukatar|ina bukata|ka kirkira|ki kirkira|'
      r'kirkira min|yi min|zana min|samar min)\b'
      r'.{0,100}\b(hoto|hoton|zane)\b',
    );

    return directEnglish.hasMatch(text) ||
        directHausa.hasMatch(text) ||
        requestEnglish.hasMatch(text) ||
        requestHausa.hasMatch(text);
  }

  bool _isImageEditRequest(String value) {
    final text = value
        .toLowerCase()
        .replaceAll('ƙ', 'k')
        .replaceAll('ɓ', 'b')
        .replaceAll('ɗ', 'd');

    return RegExp(
      r'\b(edit|modify|retouch|change|replace|remove|erase|'
      r'fix|improve|enhance|gyara|gyara min|canza|sauya|cire)\b',
    ).hasMatch(text);
  }

  String _normalizeMode(String value) {
    final mode = value.toLowerCase().trim();

    if (mode == 'deep research' ||
        mode == 'deep_research') {
      return 'deep research';
    }

    if (mode == 'web search') return 'research';

    if ([
      'thinking',
      'analyze',
      'research',
      'study',
      'coding',
    ].contains(mode)) {
      return mode;
    }

    return 'instant';
  }

  void _showImagePreview(_ChatMessage message) {
    if (message.imageBase64 == null) return;
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: const Color(0xFF101326),
        insetPadding: const EdgeInsets.all(12),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton(
                  tooltip: 'Close preview',
                  onPressed: () => Navigator.pop(dialogContext),
                  icon: const Icon(Icons.close, color: Colors.white),
                ),
              ),
              SizedBox(
                height: MediaQuery.of(dialogContext).size.height * 0.68,
                width: double.infinity,
                child: InteractiveViewer(
                  minScale: 0.5,
                  maxScale: 5,
                  child: Image.memory(
                    base64Decode(message.imageBase64!),
                    fit: BoxFit.contain,
                    errorBuilder: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(24),
                      child: Text('Unable to display this image.'),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _downloadGeneratedImage(message);
                  },
                  icon: const Icon(Icons.download_rounded),
                  label: const Text('Save image to device'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _downloadGeneratedImage(
    _ChatMessage message,
  ) async {
    if (message.imageBase64 == null) return;

    try {
      final bytes = base64Decode(message.imageBase64!);

      final mime =
          (message.imageMime ?? 'image/png').toLowerCase();

      final ext = mime.contains('jpeg') || mime.contains('jpg')
          ? 'jpg'
          : mime.contains('webp')
              ? 'webp'
              : 'png';

      final savedPath = await FileSaver.instance.saveFile(
        name: 'mafix_ai_${DateTime.now().millisecondsSinceEpoch}',
        bytes: bytes,
        fileExtension: ext,
        mimeType: mime.contains('jpeg')
            ? MimeType.jpeg
            : mime.contains('webp')
                ? MimeType.webp
                : MimeType.png,
      );

      if (savedPath == null || savedPath.trim().isEmpty) {
        _showSnack('The image could not be saved. Please try again.');
      } else {
        _showSnack('Image saved to your device.');
      }
    } catch (e) {
      _showSnack('Image download failed: $e');
    }
  }

  Future<void> _copyMessage(String text) async {
    await Clipboard.setData(
      ClipboardData(text: text),
    );

    _showSnack('Copied to clipboard');
  }

  Future<void> _readMessageAloud(String text) async {
    try {
      await _tts.stop();
      await _tts.setSpeechRate(0.48);
      await _tts.speak(text);
    } catch (e) {
      _showSnack('Could not read this answer aloud.');
      debugPrint('TTS error: $e');
    }
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'creating_image':
        return 'Mafix AI is creating an image…';

      case 'editing_image':
        return 'Mafix AI is editing your image…';

      case 'searching':
        return 'Searching the web...';

      case 'analyzing':
        return 'Analyzing information...';

      case 'preparing_answer':
        return 'Preparing answer...';

      case 'stopped':
        return 'Generation stopped';

      default:
        return 'Mafix AI is thinking...';
    }
  }

  void _showSnack(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showNotice(String title, String message) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: const Color(0xFF171D42),
        title: Text(
          title,
          style: const TextStyle(color: Colors.white),
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _openPage(Widget page) {
    Navigator.pop(context);

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => page,
      ),
    );
  }

  Widget _buildDrawer(BuildContext context) {
    return Drawer(
      backgroundColor: const Color(0xFF10142F),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 20),
              child: Row(
                children: [
                  CircleAvatar(
                    backgroundColor: Color(0xFF6C63FF),
                    child: Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(width: 12),
                  Text(
                    'Mafix AI',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: OutlinedButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await _startNewChat();
                },
                icon: const Icon(Icons.add),
                label: const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('New chat'),
                ),
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  foregroundColor: Colors.white,
                  side: const BorderSide(color: Colors.white24),
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Padding(
              padding: EdgeInsets.fromLTRB(18, 8, 18, 4),
              child: Text(
                'YOUR SPACE',
                style: TextStyle(
                  color: Colors.white54,
                  fontSize: 11,
                  letterSpacing: 1.2,
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.forum_outlined),
              title: const Text('Chat history'),
              onTap: () {
                Navigator.pop(context);

                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ChatHistoryScreen(
                      onOpenConversation: (item) async {
                        Navigator.of(context).pop();
                        await _openConversation(item);
                      },
                      onDeleteConversation: _deleteConversation,
                    ),
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.graphic_eq_rounded),
              title: const Text('Voice conversation'),
              onTap: () => _openPage(
                const VoiceChatScreen(),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Profile'),
              onTap: () => _openPage(
                const ProfileScreen(),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.settings_outlined),
              title: const Text('Settings'),
              onTap: () => _openPage(
                const SettingsScreen(),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.workspace_premium_outlined),
              title: const Text('Upgrade to Pro'),
              onTap: () => _openPage(
                const SubscriptionScreen(),
              ),
            ),
            const Spacer(),
            const Divider(color: Colors.white12),
            ListTile(
              leading: const Icon(Icons.person_outline),
              title: const Text('Profile & account'),
              onTap: () => _openPage(const ProfileScreen()),
            ),
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'Mafix AI • Your smart assistant',
                style: TextStyle(
                  color: Colors.white38,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final hintText =
        _messages.isEmpty ? 'Ask Mafix AI' : 'Reply to Mafix AI';

    return Scaffold(
      drawer: _buildDrawer(context),
      appBar: AppBar(
        elevation: 0,
        leading: Builder(
          builder: (context) => IconButton(
            tooltip: 'Open menu',
            icon: const Icon(Icons.menu_rounded),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [
                    Color(0xFF6C63FF),
                    Color(0xFF39DDFF),
                  ],
                ),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Mafix AI',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                  Text(
                    'Your Smart Assistant',
                    style: TextStyle(
                      color: Colors.white60,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Choose response mode',
            initialValue: _selectedMode,
            onSelected: (value) {
              if (value == 'export_pdf') {
                _exportConversationPdf();
                return;
              }
              setState(() => _selectedMode = value);
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'instant',
                child: Text('Instant'),
              ),
              PopupMenuItem(
                value: 'thinking',
                child: Text('Thinking'),
              ),
              PopupMenuItem(
                value: 'analyze',
                child: Text('Analyze'),
              ),
              PopupMenuItem(
                value: 'research',
                child: Text('Web research'),
              ),
              PopupMenuItem(
                value: 'deep research',
                child: Text('Deep research'),
              ),
              PopupMenuItem(
                value: 'study',
                child: Text('Study mode'),
              ),
              PopupMenuItem(
                value: 'coding',
                child: Text('Coding mode'),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'export_pdf',
                child: Row(
                  children: [
                    Icon(Icons.picture_as_pdf_outlined, size: 19),
                    SizedBox(width: 10),
                    Text('Export conversation as PDF'),
                  ],
                ),
              ),
            ],
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Icon(Icons.tune_rounded),
            ),
          ),
          IconButton(
            tooltip: 'Upgrade plan',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const SubscriptionScreen(),
                ),
              );
            },
            icon: const Icon(Icons.workspace_premium_outlined),
          ),
          IconButton(
            tooltip: 'Account',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ProfileScreen()),
            ),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'New chat',
            onPressed: _isLoading ? null : _startNewChat,
            icon: const Icon(Icons.add_comment_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: _messages.isEmpty
                  ? Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: 76,
                              height: 76,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    Color(0xFF6C63FF),
                                    Color(0xFF39DDFF),
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(26),
                              ),
                              child: const Icon(
                                Icons.auto_awesome,
                                size: 42,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(height: 24),
                            const Text(
                              'What can I help you with?',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'Ask questions, learn something new, '
                              'translate Hausa and English, or get help '
                              'with your assignments.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white60,
                                height: 1.5,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 28),
                            Wrap(
                              alignment: WrapAlignment.center,
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                _SuggestionChip(
                                  label: 'Study help',
                                  icon: Icons.school_outlined,
                                  onTap: () {
                                    _controller.text =
                                        'Help me with my studies';
                                  },
                                ),
                                _SuggestionChip(
                                  label: 'Translate',
                                  icon: Icons.translate,
                                  onTap: () {
                                    _controller.text =
                                        'Translate this into Hausa';
                                  },
                                ),
                                _SuggestionChip(
                                  label: 'Writing',
                                  icon: Icons.edit_note,
                                  onTap: () {
                                    _controller.text =
                                        'Help me write a message';
                                  },
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.all(16),
                      itemCount: _messages.length + (_isLoading ? 1 : 0),
                      itemBuilder: (context, index) {
                        if (_isLoading &&
                            index == _messages.length) {
                          return Align(
                            alignment: Alignment.centerLeft,
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    _statusLabel(_generationStatus),
                                    style: const TextStyle(
                                      color: Colors.white70,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  TextButton(
                                    onPressed: _stopGeneration,
                                    child: const Text('Stop'),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        final message = _messages[index];

                        return Align(
                          alignment: message.isUser
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Container(
                            constraints: BoxConstraints(
                              maxWidth:
                                  MediaQuery.of(context).size.width * 0.82,
                            ),
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: message.isUser
                                  ? const Color(0xFF5148D8)
                                  : const Color(0xFF171D42),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (message.imageBase64 != null)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 8),
                                    child: GestureDetector(
                                      onTap: () => _showImagePreview(message),
                                      child: ClipRRect(
                                        borderRadius: BorderRadius.circular(12),
                                        child: Image.memory(
                                          base64Decode(message.imageBase64!),
                                          fit: BoxFit.contain,
                                          width: double.infinity,
                                          errorBuilder: (_, __, ___) =>
                                              const Icon(Icons.broken_image_outlined, size: 54),
                                        ),
                                      ),
                                    ),
                                  ),
                                if (message.attachmentName != null &&
                                    !(message.imageMime?.startsWith('image/') ?? false))
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 8),
                                    padding: const EdgeInsets.all(10),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(.07),
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          message.attachmentMime?.startsWith('video/') == true
                                              ? Icons.video_file_outlined
                                              : Icons.insert_drive_file_outlined,
                                          color: const Color(0xFF39DDFF),
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            message.attachmentName!,
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                SelectableText(
                                  message.text,
                                  style: TextStyle(
                                    height: 1.45,
                                    color: message.isError
                                        ? Colors.orangeAccent
                                        : Colors.white,
                                  ),
                                ),
                                if (!message.isUser &&
                                    !message.isError &&
                                    message.text.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        IconButton(
                                          visualDensity:
                                              VisualDensity.compact,
                                          tooltip: 'Copy answer',
                                          onPressed: () =>
                                              _copyMessage(message.text),
                                          icon: const Icon(
                                            Icons.copy_rounded,
                                            size: 17,
                                            color: Colors.white60,
                                          ),
                                        ),
                                        if (message.imageBase64 != null)
                                          IconButton(
                                            visualDensity:
                                                VisualDensity.compact,
                                            tooltip: 'Download image',
                                            onPressed: () =>
                                                _downloadGeneratedImage(message),
                                            icon: const Icon(
                                              Icons.download_rounded,
                                              size: 19,
                                              color: Colors.white60,
                                            ),
                                          ),
                                        IconButton(
                                          visualDensity:
                                              VisualDensity.compact,
                                          tooltip: 'Read aloud',
                                          onPressed: () =>
                                              _readMessageAloud(message.text),
                                          icon: const Icon(
                                            Icons.volume_up_outlined,
                                            size: 19,
                                            color: Colors.white60,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            if (_attachmentName != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
                child: Row(
                  children: [
                    if (_attachmentPreviewBytes != null)
                      ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.memory(
                          _attachmentPreviewBytes!,
                          width: 64,
                          height: 54,
                          fit: BoxFit.cover,
                        ),
                      )
                    else
                      Icon(
                        _attachmentIsVideo
                            ? Icons.video_file_outlined
                            : Icons.attach_file,
                        color: const Color(0xFF39DDFF),
                        size: 28,
                      ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _attachmentName!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                        ),
                      ),
                    ),
                    if (!_attachmentIsVideo &&
                        (_attachmentMime?.startsWith('image/') ?? false))
                      IconButton(
                        tooltip: 'Edit image',
                        onPressed: () =>
                            _runImageAction(generate: false),
                        icon: const Icon(
                          Icons.auto_fix_high,
                          color: Color(0xFF39DDFF),
                        ),
                      ),
                    IconButton(
                      onPressed: _clearAttachment,
                      icon: const Icon(
                        Icons.close,
                        color: Colors.white70,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ),

            Container(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              decoration: const BoxDecoration(
                color: Color(0xFF0D102B),
                border: Border(
                  top: BorderSide(color: Colors.white10),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    tooltip: 'More actions / camera',
                    onPressed: () => showModalBottomSheet<void>(
                      context: context,
                      backgroundColor: const Color(0xFF171D42),
                      builder: (sheetContext) => SafeArea(
                        child: Wrap(
                          children: [
                            ListTile(
                              leading: const Icon(
                                Icons.photo_camera_outlined,
                                color: Color(0xFF39DDFF),
                              ),
                              title: const Text('Take a photo'),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _pickImage(ImageSource.camera);
                              },
                            ),
                            ListTile(
                              leading: const Icon(
                                Icons.image_outlined,
                                color: Color(0xFF39DDFF),
                              ),
                              title: const Text('Choose image'),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _pickImage(ImageSource.gallery);
                              },
                            ),
                            ListTile(
                              leading: const Icon(
                                Icons.video_library_outlined,
                                color: Color(0xFF39DDFF),
                              ),
                              title: const Text('Choose video'),
                              subtitle: const Text(
                                'Analyze, summarize, and ask about timestamps (max 16 MB)',
                              ),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _pickVideo();
                              },
                            ),
                            ListTile(
                              leading: const Icon(
                                Icons.auto_awesome,
                                color: Color(0xFF39DDFF),
                              ),
                              title: const Text('Generate a new image'),
                              subtitle: const Text(
                                'Describe the image in the message box first',
                              ),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _runImageAction(generate: true);
                              },
                            ),
                            ListTile(
                              leading: const Icon(
                                Icons.picture_as_pdf_outlined,
                                color: Color(0xFF39DDFF),
                              ),
                              title: const Text('Choose PDF or text file'),
                              subtitle: const Text('PDF, TXT, MD, CSV'),
                              onTap: () {
                                Navigator.pop(sheetContext);
                                _pickDocument();
                              },
                            ),
                          ],
                        ),
                      ),
                    ),
                    icon: const Icon(
                      Icons.add_circle_outline,
                      color: Color(0xFF39DDFF),
                      size: 27,
                    ),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _controller,
                      minLines: 1,
                      maxLines: 5,
                      textInputAction: TextInputAction.send,
                      onSubmitted: (_) => _sendMessage(),
                      decoration: InputDecoration(
                        hintText: hintText,
                        filled: true,
                        fillColor: const Color(0xFF171D42),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 13,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    tooltip: _isListening
                        ? 'Stop speech-to-text'
                        : 'Speech-to-text',
                    onPressed:
                        _isLoading ? null : _toggleSpeechToText,
                    icon: Icon(
                      _isListening
                          ? Icons.stop_circle
                          : Icons.mic_none_rounded,
                      color: _isListening
                          ? Colors.redAccent
                          : const Color(0xFF39DDFF),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Live voice conversation',
                    onPressed:
                        _isLoading ? null : _openVoiceConversation,
                    icon: const Icon(
                      Icons.graphic_eq_rounded,
                      color: Color(0xFF39DDFF),
                    ),
                  ),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed: _isLoading ||
                            (_controller.text.trim().isEmpty &&
                                _attachmentName == null)
                        ? null
                        : _sendMessage,
                    style: IconButton.styleFrom(
                      backgroundColor: const Color(0xFF6C63FF),
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.arrow_upward),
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

class _ChatMessage {
  final String text;
  final bool isUser;
  final bool isError;
  final String? imageBase64;
  final String? imageMime;
  final String? attachmentName;
  final String? attachmentMime;

  const _ChatMessage({
    required this.text,
    required this.isUser,
    this.isError = false,
    this.imageBase64,
    this.imageMime,
    this.attachmentName,
    this.attachmentMime,
  });
}

class _SuggestionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;

  const _SuggestionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      onPressed: onTap,
      avatar: Icon(
        icon,
        size: 18,
        color: const Color(0xFF9B94FF),
      ),
      label: Text(label),
      backgroundColor: const Color(0xFF171D42),
      side: const BorderSide(color: Colors.white12),
    );
  }
}
