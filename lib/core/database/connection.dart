/// Opens the app's database: a file on mobile, browser storage on the web.
library;

export 'connection_native.dart'
    if (dart.library.js_interop) 'connection_web.dart';
