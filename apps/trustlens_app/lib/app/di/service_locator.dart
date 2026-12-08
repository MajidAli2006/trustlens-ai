import 'package:core/core.dart';
import 'package:get_it/get_it.dart';

import '../../features/activity/domain/activity_feed.dart';
import '../../features/analysis/data/analysis_history_store.dart';
import '../../features/analysis/data/in_memory_analysis_repository.dart';
import '../../features/analysis/data/local_analysis_provider.dart';
import '../../features/analysis/data/remote_analysis_provider.dart';
import '../../features/analysis/domain/analysis_provider.dart';
import '../../features/analysis/domain/engine/analysis_engine.dart';
import '../../features/analysis/domain/repositories/analysis_repository.dart';
import '../../features/capture/data/image_picker_service.dart';
import '../../features/capture/data/qr_scanner.dart';
import '../../features/capture/data/text_recognizer_factory.dart';
import '../../features/capture/data/text_scanner.dart';
import '../../features/capture/data/zxing_qr_decoder.dart';
import '../../features/demo/demo_scenarios.dart';
import '../../features/invoice/data/in_memory_invoice_repository.dart';
import '../../features/invoice/data/in_memory_supplier_repository.dart';
import '../../features/invoice/data/invoice_history_store.dart';
import '../../features/invoice/data/supplier_store.dart';
import '../../features/invoice/demo/invoice_demos.dart';
import '../../features/invoice/domain/engine/invoice_verifier.dart';
import '../../features/invoice/domain/repositories/invoice_repository.dart';
import '../../features/invoice/domain/repositories/supplier_repository.dart';
import '../config/app_config.dart';
import '../persistence/shared_preferences_store.dart';
import '../theme/theme_cubit.dart';

/// The application's dependency container.
final GetIt sl = GetIt.instance;

/// Wires up singletons. In demo mode (the default) the analysis provider is the
/// on-device deterministic engine; with `TRUSTLENS_USE_BACKEND=true` it is the
/// remote backend instead.
///
/// History persists across restarts through a [KeyValueStore]. On the very
/// first launch nothing is stored, so the dashboard is seeded with clearly
/// labelled synthetic demos; on later launches the user's own history is
/// restored exactly — including an empty history they chose to clear.
///
/// Tests can inject a fake [store] (e.g. [InMemoryKeyValueStore]) to stay
/// hermetic and avoid platform channels.
Future<void> configureDependencies({
  AppConfig? config,
  KeyValueStore? store,
}) async {
  final cfg = config ?? AppConfig.fromEnvironment();
  final engine = AnalysisEngine();
  final invoiceVerifier = InvoiceVerifier();

  final keyValueStore = store ?? await SharedPreferencesStore.open();
  final scanHistoryStore = AnalysisHistoryStore(keyValueStore);
  final invoiceHistoryStore = InvoiceHistoryStore(keyValueStore);
  final supplierStore = SupplierStore(keyValueStore);

  // The trusted-supplier directory is user-editable and persisted. Seed the
  // demo suppliers on first launch; afterwards restore the user's own.
  final savedSuppliers = await supplierStore.load();
  final supplierSeed = savedSuppliers ?? InvoiceDemos.suppliers;
  final supplierRepository = InMemorySupplierRepository(
    suppliers: supplierSeed,
  );
  supplierRepository.watch().listen(supplierStore.save);
  if (savedSuppliers == null) await supplierStore.save(supplierSeed);

  final savedScans = await scanHistoryStore.load();
  final savedInvoices = await invoiceHistoryStore.load();
  final scanSeed = savedScans ?? DemoScenarios.seedRecords(engine);
  final invoiceSeed =
      savedInvoices ??
      InvoiceDemos.seedRecords(invoiceVerifier, supplierRepository);

  final analysisProvider = cfg.useBackend
      ? RemoteAnalysisProvider(baseUrl: cfg.apiBaseUrl, apiKey: cfg.apiKey)
      : LocalAnalysisProvider(engine: engine);
  final analysisRepository = InMemoryAnalysisRepository(
    provider: analysisProvider,
    seed: scanSeed,
  );
  final invoiceRepository = InMemoryInvoiceRepository(
    verifier: invoiceVerifier,
    suppliers: supplierRepository,
    seed: invoiceSeed,
  );

  // Persist on every change. The repositories stay persistence-agnostic: they
  // simply emit their history, and we write it through.
  analysisRepository.watchHistory().listen(scanHistoryStore.save);
  invoiceRepository.watchHistory().listen(invoiceHistoryStore.save);
  // Persist the first-launch seed so it is restored (not re-seeded) next time.
  if (savedScans == null) await scanHistoryStore.save(scanSeed);
  if (savedInvoices == null) await invoiceHistoryStore.save(invoiceSeed);

  sl
    ..registerSingleton<AppConfig>(cfg)
    ..registerSingleton<KeyValueStore>(keyValueStore)
    ..registerSingleton<AnalysisEngine>(engine)
    ..registerSingleton<AnalysisProvider>(analysisProvider)
    ..registerSingleton<AnalysisRepository>(analysisRepository)
    ..registerSingleton<SupplierRepository>(supplierRepository)
    ..registerSingleton<InvoiceVerifier>(invoiceVerifier)
    ..registerSingleton<InvoiceRepository>(invoiceRepository)
    // On-device QR-image decoding: pure Dart, so it works on every platform
    // (web included) and never fetches or follows the decoded content.
    ..registerLazySingleton<QrScanner>(
      () => QrScanner(
        picker: ImagePickerService(),
        decoder: const ZxingQrDecoder(),
      ),
    )
    // On-device OCR for screenshots / letters. The engine is platform-gated
    // (mobile only); the scanner hides the affordance where it is unsupported.
    ..registerLazySingleton<TextScanner>(
      () => TextScanner(
        picker: ImagePickerService(),
        recognizer: createTextRecognizer(),
      ),
    )
    // The unified activity feed composes both histories into one timeline that
    // the dashboard and history list consume.
    ..registerSingleton<ActivityFeed>(
      ActivityFeed(scans: analysisRepository, invoices: invoiceRepository),
    )
    ..registerLazySingleton<ThemeCubit>(ThemeCubit.new);
}
