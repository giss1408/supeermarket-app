/// A build-time server address. The web build is given a path (`/`, `/auth`):
/// it is resolved against the address the page was served from, so one build
/// works on any host. Phone builds give a full address, returned unchanged.
String resolveBase(String configured, {Uri? page}) {
  if (!configured.startsWith('/')) return configured;
  final path = configured.replaceFirst(RegExp(r'/+$'), '');
  return '${(page ?? Uri.base).origin}$path';
}
