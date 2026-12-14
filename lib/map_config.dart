/// The MapTiler key, passed in at build time:
///   flutter run --dart-define-from-file=.env
/// It is never written in the code, so it never reaches Git.
/// Tests run without it, so the map simply has no tiles there.
const mapTilerKey = String.fromEnvironment('MAPTILER_KEY');
