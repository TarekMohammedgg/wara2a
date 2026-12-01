import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:go_router/go_router.dart';

import 'core/app_dependencies.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'core/widgets/app_bloc_observer.dart';
import 'features/invoice_capture/repositories/image_picker_invoice_image_repository.dart';
import 'features/invoice_capture/repositories/invoice_image_repository.dart';
import 'features/invoice_capture/view_models/invoice_capture_cubit.dart';
import 'features/invoice_details/models/invoice.dart';
import 'features/reminders/warranty_reminder_scheduler.dart';
import 'features/reminders/warranty_reminders.dart';
import 'features/settings/view_models/settings_cubit.dart';
import 'l10n/app_localizations.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  Bloc.observer = const AppBlocObserver();
  final dependencies = await AppDependencies.production();
  final settings = await dependencies.settings.load();
  final reminders = WarrantyReminderScheduler();
  int? launchInvoiceId;
  try {
    launchInvoiceId = await reminders.initialize();
  } on Object catch (error) {
    debugPrint('Warranty reminders unavailable: $error');
  }
  runApp(
    Wara2aApp(
      dependencies: dependencies,
      reminders: reminders,
      initialLocation: !settings.onboardingCompleted
          ? '/welcome'
          : launchInvoiceId != null
          ? '/details/$launchInvoiceId'
          : '/',
    ),
  );
}

class Wara2aApp extends StatefulWidget {
  const Wara2aApp({
    required this.dependencies,
    super.key,
    this.imageRepository,
    this.reminders,
    this.initialLocation = '/welcome',
  });

  final AppDependencies dependencies;
  final WarrantyReminderScheduler? reminders;
  final InvoiceImageRepository? imageRepository;
  final String initialLocation;

  @override
  State<Wara2aApp> createState() => _Wara2aAppState();
}

class _Wara2aAppState extends State<Wara2aApp> with WidgetsBindingObserver {
  late final GoRouter _router;
  late final InvoiceCaptureCubit _captureCubit;
  late final SettingsCubit _settingsCubit;
  final _warrantyAlerts = WarrantyAlerts();
  StreamSubscription<List<Invoice>>? _invoicesSubscription;
  StreamSubscription<int>? _reminderTaps;
  StreamSubscription<(int, String)>? _reminderSettings;
  List<Invoice> _invoices = const [];
  bool _askedNotificationPermission = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _captureCubit = InvoiceCaptureCubit(
      widget.imageRepository ?? ImagePickerInvoiceImageRepository(),
    );
    _captureCubit.recoverLostData();
    _settingsCubit = SettingsCubit(widget.dependencies.settings)..load();
    _router = buildAppRouter(
      widget.dependencies,
      initialLocation: widget.initialLocation,
    );
    _invoicesSubscription = widget.dependencies.invoices.watchAll().listen((
      invoices,
    ) {
      _invoices = invoices;
      _refreshReminders();
    });
    // Lead time and language change what gets scheduled and how it reads.
    _reminderSettings = _settingsCubit.stream
        .map(
          (state) => (state.settings.reminderDays, state.settings.localeCode),
        )
        .distinct()
        .listen((_) => _refreshReminders());
    _reminderTaps = widget.reminders?.taps.listen(
      (id) => _router.go('/details/$id'),
    );
    // Quietly catch up any invoices that still need semantic vectors.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.dependencies.syncPendingEmbeddingsInBackground();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_invoicesSubscription?.cancel());
    unawaited(_reminderTaps?.cancel());
    unawaited(_reminderSettings?.cancel());
    _warrantyAlerts.alerts.dispose();
    _captureCubit.close();
    _settingsCubit.close();
    _router.dispose();
    unawaited(widget.dependencies.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.dependencies.syncPendingEmbeddingsInBackground();
      _refreshReminders(); // "days left" moves with the calendar.
      return;
    }
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      unawaited(widget.dependencies.embeddingEngine.unload());
    }
  }

  /// Keeps the bell list and the scheduled system reminders in step with the
  /// saved invoices (add, edit and delete all land here).
  void _refreshReminders() {
    final now = DateTime.now();
    final settings = _settingsCubit.state.settings;
    final leadDays = settings.reminderDays;
    _warrantyAlerts.alerts.value = warrantyAlerts(
      _invoices,
      now,
      leadDays: leadDays,
    );
    final reminders = widget.reminders;
    if (reminders == null) return;
    final l10n = AppLocalizations(Locale(settings.localeCode));
    final hasUpcoming = _invoices.any(
      (invoice) =>
          invoice.warrantyEndDate != null &&
          warrantyReminderTime(
                invoice.warrantyEndDate!,
                now,
                leadDays: leadDays,
              ) !=
              null,
    );
    unawaited(() async {
      // Ask only once there is something to remind about, once per session.
      if (hasUpcoming && !_askedNotificationPermission) {
        _askedNotificationPermission = true;
        await reminders.requestPermission();
      }
      await reminders.sync(_invoices, (
        channelName: l10n.warrantyReminderChannel,
        title: l10n.warrantyReminderTitle,
        body: (invoice) => l10n.warrantyReminderBody(
          invoice.merchant?.trim().isNotEmpty == true
              ? invoice.merchant!.trim()
              : l10n.appName,
          invoice.warrantyEndDate!,
        ),
      ), leadDays: leadDays);
    }());
  }

  @override
  void didHaveMemoryPressure() {
    unawaited(widget.dependencies.embeddingEngine.unload());
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider.value(value: _captureCubit),
        BlocProvider.value(value: _settingsCubit),
        RepositoryProvider<WarrantyAlerts>.value(value: _warrantyAlerts),
      ],
      child: BlocBuilder<SettingsCubit, SettingsState>(
        builder: (context, state) {
          return MaterialApp.router(
            title: 'Wara2a',
            debugShowCheckedModeBanner: false,
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: state.settings.themeMode,
            locale: Locale(state.settings.localeCode),
            supportedLocales: const [Locale('ar'), Locale('en')],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            routerConfig: _router,
          );
        },
      ),
    );
  }
}
