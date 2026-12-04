import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'cross_tab.dart';
import 'cross_tab_io.dart' if (dart.library.js_interop) 'cross_tab_web.dart';

export 'cross_tab_io.dart' if (dart.library.js_interop) 'cross_tab_web.dart';

final crossTabProvider = Provider<CrossTab>((ref) => createCrossTab());
