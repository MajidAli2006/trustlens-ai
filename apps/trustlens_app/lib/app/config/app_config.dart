/// Compile-time application configuration, supplied via `--dart-define`.
///
/// Demo mode is the default: with no defines the app runs entirely on-device
/// against the deterministic engine, needing no backend, accounts or keys. Set
/// `TRUSTLENS_USE_BACKEND=true` (and optionally `TRUSTLENS_API_BASE_URL`) to
/// route analysis through the FastAPI backend instead.
///
/// ```bash
/// flutter run --dart-define=TRUSTLENS_USE_BACKEND=true \
///             --dart-define=TRUSTLENS_API_BASE_URL=http://localhost:8000 \
///             --dart-define=TRUSTLENS_API_KEY=your-key
/// ```
class AppConfig {
  const AppConfig({
    required this.useBackend,
    required this.apiBaseUrl,
    this.apiKey = '',
  });

  /// Reads configuration from the compile-time environment.
  factory AppConfig.fromEnvironment() => const AppConfig(
    useBackend: bool.fromEnvironment('TRUSTLENS_USE_BACKEND'),
    apiBaseUrl: String.fromEnvironment(
      'TRUSTLENS_API_BASE_URL',
      defaultValue: 'http://localhost:8000',
    ),
    apiKey: String.fromEnvironment('TRUSTLENS_API_KEY'),
  );

  /// When true, analysis is delegated to the remote backend; otherwise the
  /// on-device engine is used.
  final bool useBackend;

  /// Origin of the TrustLens API, e.g. `http://localhost:8000`. The `/api/v1`
  /// prefix is appended by the provider.
  final String apiBaseUrl;

  /// Optional API key. When the backend is configured to require one, it is
  /// sent in the `X-API-Key` header. Empty means the backend is open.
  final String apiKey;
}
