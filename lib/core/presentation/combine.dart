import 'package:stream_transform/stream_transform.dart';

/// The latest value of every stream, each time any of them emits, once all
/// have emitted. For cubits that build one state from several queries.
Stream<List<Object?>> combineLatest(List<Stream<Object?>> streams) =>
    streams.first.combineLatestAll(streams.skip(1));
