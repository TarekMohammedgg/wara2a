import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../models/app_settings.dart';
import '../view_models/settings_cubit.dart';

class SettingsView extends StatelessWidget {
  const SettingsView({super.key});

  static final Uri _privacyUri = Uri.parse(
    'https://tarekmohammedgg.github.io/wara2a/privacy.html',
  );

  Future<void> _openPrivacyPolicy(BuildContext context) async {
    var launched = false;
    try {
      launched = await launchUrl(
        _privacyUri,
        mode: LaunchMode.externalApplication,
      );
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.privacyLaunchFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settings = context.watch<SettingsCubit>().state.settings;
    final controller = context.read<SettingsCubit>();
    final isDark = settings.themeMode == ThemeMode.dark;
    final isArabic = settings.localeCode == 'ar';
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 30),
      children: [
        Text(
          l10n.settingsTitle,
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 22),
        Text(l10n.appearance, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Card(
          child: Column(
            children: [
              SwitchListTile.adaptive(
                value: isDark,
                onChanged: (value) => controller.setThemeMode(
                  value ? ThemeMode.dark : ThemeMode.light,
                ),
                secondary: _SettingsIcon(
                  icon: Icons.dark_mode_outlined,
                  color: AppColors.blue,
                ),
                title: Text(l10n.darkMode),
              ),
              Divider(
                height: 1,
                indent: 72,
                endIndent: 18,
                color: Theme.of(context).dividerColor,
              ),
              ListTile(
                leading: _SettingsIcon(
                  icon: Icons.translate_rounded,
                  color: AppColors.cyan,
                ),
                title: Text(l10n.language),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: SegmentedButton<bool>(
                      segments: [
                        ButtonSegment<bool>(
                          value: true,
                          label: Text(l10n.arabic),
                        ),
                        ButtonSegment<bool>(
                          value: false,
                          label: Text(l10n.english),
                        ),
                      ],
                      selected: {isArabic},
                      onSelectionChanged: (selection) => controller.setLocale(
                        Locale(selection.first ? 'ar' : 'en'),
                      ),
                      style: ButtonStyle(
                        visualDensity: VisualDensity.compact,
                        textStyle: const WidgetStatePropertyAll(
                          TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                        ),
                      ),
                      showSelectedIcon: false,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        Text(l10n.reminders, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        Card(
          child: ListTile(
            leading: _SettingsIcon(
              icon: Icons.notifications_active_outlined,
              color: AppColors.blue,
            ),
            title: Text(l10n.reminderLead),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Align(
                alignment: AlignmentDirectional.centerStart,
                child: SegmentedButton<int>(
                  segments: [
                    for (final days in AppSettings.reminderDayOptions)
                      ButtonSegment<int>(
                        value: days,
                        label: Text(l10n.reminderLeadOption(days)),
                      ),
                  ],
                  selected: {settings.reminderDays},
                  onSelectionChanged: (selection) =>
                      controller.setReminderDays(selection.first),
                  style: const ButtonStyle(
                    visualDensity: VisualDensity.compact,
                    textStyle: WidgetStatePropertyAll(
                      TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                    ),
                  ),
                  showSelectedIcon: false,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 26),
        Text(
          l10n.openRouterApiKeyLabel,
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        _OpenRouterApiKeyCard(
          apiKey: settings.openRouterApiKey,
          onApiKeyChanged: controller.setOpenRouterApiKey,
        ),
        const SizedBox(height: 26),
        Text(l10n.about, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        const _AboutTile(),
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          leading: const Icon(Icons.shield_outlined),
          title: Text(l10n.privacy),
          subtitle: Text(l10n.privacyBody),
          trailing: const Icon(Icons.open_in_new_rounded),
          onTap: () => _openPrivacyPolicy(context),
        ),
      ],
    );
  }
}

class _AboutTile extends StatefulWidget {
  const _AboutTile();

  @override
  State<_AboutTile> createState() => _AboutTileState();
}

class _AboutTileState extends State<_AboutTile> {
  late final Future<PackageInfo> _packageInfoFuture;

  @override
  void initState() {
    super.initState();
    _packageInfoFuture = PackageInfo.fromPlatform();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<PackageInfo>(
      future: _packageInfoFuture,
      builder: (context, snapshot) {
        final info = snapshot.data;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 6),
          leading: const Icon(Icons.info_outline_rounded),
          title: Text(l10n.appName),
          subtitle: info == null
              ? null
              : Text(l10n.appVersion(info.version, info.buildNumber)),
        );
      },
    );
  }
}

class _OpenRouterApiKeyCard extends StatefulWidget {
  const _OpenRouterApiKeyCard({
    required this.apiKey,
    required this.onApiKeyChanged,
  });

  final String? apiKey;
  final ValueChanged<String?> onApiKeyChanged;

  @override
  State<_OpenRouterApiKeyCard> createState() => _OpenRouterApiKeyCardState();
}

class _OpenRouterApiKeyCardState extends State<_OpenRouterApiKeyCard> {
  late final TextEditingController _apiKeyController;
  bool _obscureApiKey = true;
  bool _connecting = false;

  @override
  void initState() {
    super.initState();
    _apiKeyController = TextEditingController(text: widget.apiKey ?? '');
  }

  @override
  void didUpdateWidget(covariant _OpenRouterApiKeyCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    final next = widget.apiKey ?? '';
    if (next != _apiKeyController.text) {
      _apiKeyController.text = next;
    }
  }

  @override
  void dispose() {
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _connect() async {
    setState(() => _connecting = true);
    final result = await context.read<SettingsCubit>().connectOpenRouter();
    if (!mounted) return;
    setState(() => _connecting = false);
    if (result == OpenRouterConnectResult.failed) {
      final l10n = AppLocalizations.of(context);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.openRouterConnectFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final hasKey = (widget.apiKey ?? '').isNotEmpty;
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n.extractionModeCloudDetails,
              style: Theme.of(context).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            if (hasKey)
              Row(
                children: [
                  const Icon(Icons.check_circle_rounded, color: AppColors.mint),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      l10n.openRouterConnected,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                  ),
                  TextButton(
                    onPressed: () =>
                        context.read<SettingsCubit>().disconnectOpenRouter(),
                    child: Text(l10n.openRouterDisconnect),
                  ),
                ],
              )
            else ...[
              Text(
                l10n.cloudProcessingConsentBody,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _connecting ? null : _connect,
                  icon: _connecting
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.link_rounded),
                  label: Text(l10n.openRouterConnect),
                ),
              ),
            ],
            const SizedBox(height: 4),
            ExpansionTile(
              title: Text(l10n.openRouterManualKeyTitle),
              tilePadding: EdgeInsets.zero,
              shape: const Border(),
              collapsedShape: const Border(),
              childrenPadding: const EdgeInsets.only(bottom: 8),
              children: [
                TextField(
                  controller: _apiKeyController,
                  obscureText: _obscureApiKey,
                  autocorrect: false,
                  enableSuggestions: false,
                  decoration: InputDecoration(
                    hintText: l10n.openRouterApiKeyHint,
                    isDense: true,
                    border: const OutlineInputBorder(),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          onPressed: () =>
                              widget.onApiKeyChanged(_apiKeyController.text),
                          icon: const Icon(Icons.check_rounded),
                        ),
                        IconButton(
                          onPressed: () =>
                              setState(() => _obscureApiKey = !_obscureApiKey),
                          icon: Icon(
                            _obscureApiKey
                                ? Icons.visibility_outlined
                                : Icons.visibility_off_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                  onSubmitted: widget.onApiKeyChanged,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              l10n.openRouterExperimentalNote,
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsIcon extends StatelessWidget {
  const _SettingsIcon({required this.icon, required this.color});

  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(icon, color: color),
    );
  }
}
