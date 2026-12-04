import 'dart:js_interop';

@JS('window.open')
external void _windowOpen(JSString url, JSString target, JSString features);

/// Abre uma URL HTTP/HTTPS em uma nova aba no navegador Web.
bool openUrlInNewTab(String url) {
  final trimmed = url.trim();
  if (trimmed.isEmpty) return false;
  final uri = Uri.tryParse(trimmed);
  if (uri == null || (uri.scheme != 'https' && uri.scheme != 'http')) {
    return false;
  }
  _windowOpen(trimmed.toJS, '_blank'.toJS, 'noopener,noreferrer'.toJS);
  return true;
}
