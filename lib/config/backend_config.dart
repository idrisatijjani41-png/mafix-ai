/// Shared endpoint configuration for the Mafix AI Cloudflare Worker.
class BackendConfig {
  BackendConfig._();

  static const String baseUrl =
      'https://mafix-ai-backend.idrisatijjani9.workers.dev';

  static Uri endpoint(String path) =>
      Uri.parse('$baseUrl/${path.replaceFirst(RegExp(r'^/+'), '')}');

  static Uri get chatStream => endpoint('chat/stream');
  static Uri get stop => endpoint('stop');
  static Uri get imageGenerate => endpoint('chat/image-generate');
  static Uri get imageEdit => endpoint('chat/image-edit');
  static Uri get attachment => endpoint('chat/attachment');
  static Uri get video => endpoint('chat/video');
  static Uri get research => endpoint('chat/search');
  static Uri get pdfCreate => endpoint('chat/pdf-create');
  static Uri get memories => endpoint('memory');
  static Uri get liveWebSocket => Uri.parse(
        baseUrl.replaceFirst('https://', 'wss://') + '/live',
      );
}
