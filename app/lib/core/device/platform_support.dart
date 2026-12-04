import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// What a browser cannot do, so the screen says what to do instead. Providers, so tests can play the browser.
final canBoostBrightnessProvider = Provider<bool>((_) => !kIsWeb);
final canOpenSettingsProvider = Provider<bool>((_) => !kIsWeb);
