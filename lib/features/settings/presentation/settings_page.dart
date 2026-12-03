import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/apps/preferred_apps.dart';
import '../../../core/links/site_links.dart';
import '../../../core/settings/theme_mode_controller.dart';
import '../../../core/update/update_checker.dart';
import '../../../core/widgets/brand_mark.dart';

final _appVersionProvider = FutureProvider<String>((ref) async {
  // Only the version name: the build number Android reports differs per APK
  // architecture (2037 for arm64), which means nothing to the user.
  return (await PackageInfo.fromPlatform()).version;
});

class SettingsPage extends ConsumerStatefulWidget {
  const SettingsPage({super.key});

  @override
  ConsumerState<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends ConsumerState<SettingsPage> {
  static const _channel = MethodChannel('dazdownloader/media');
  String _locationName = 'Downloads/Loady';
  bool _customLocation = false;
  bool _checkingUpdate = false;
  bool _hasPreferredApps = false;

  @override
  void initState() {
    super.initState();
    _loadLocation();
    _loadPreferredApps();
  }

  Future<void> _loadPreferredApps() async {
    final any = await ref.read(preferredAppsProvider).hasAny();
    if (mounted) setState(() => _hasPreferredApps = any);
  }

  Future<void> _forgetPreferredApps() async {
    await ref.read(preferredAppsProvider).forgetAll();
    if (!mounted) return;
    setState(() => _hasPreferredApps = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        const SnackBar(
          content: Text('Loady demandera à nouveau quelle version ouvrir.'),
        ),
      );
  }

  Future<void> _loadLocation() async {
    try {
      final location = await _channel.invokeMapMethod<String, String>(
        'getDownloadLocation',
      );
      if (!mounted || location == null) return;
      setState(() {
        _locationName = location['name'] ?? 'Downloads/Loady';
        _customLocation = (location['uri'] ?? '').isNotEmpty;
      });
    } catch (_) {
      // The default destination remains available on older app installations.
    }
  }

  Future<void> _chooseLocation() async {
    try {
      final location = await _channel.invokeMapMethod<String, String>(
        'chooseDownloadLocation',
      );
      if (!mounted || location == null) return;
      setState(() {
        _locationName = location['name'] ?? 'Dossier choisi';
        _customLocation = (location['uri'] ?? '').isNotEmpty;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Sélection impossible.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Sélection de dossier indisponible.')),
      );
    }
  }

  Future<void> _resetLocation() async {
    try {
      await _channel.invokeMethod<Map>('resetDownloadLocation');
      if (!mounted) return;
      setState(() {
        _locationName = 'Downloads/Loady';
        _customLocation = false;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message ?? 'Modification impossible.')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Modification de dossier indisponible.')),
      );
    }
  }

  Future<void> _openTeamPage(BuildContext context) async {
    final uri = Uri.parse(teamPageUrl);
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir le lien.')),
      );
    }
  }

  Future<void> _openSitePage(String url, String failure) async {
    final launched = await launchUrl(
      Uri.parse(url),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!launched && mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(failure)));
    }
  }

  Future<void> _checkForUpdate() async {
    if (_checkingUpdate) return;
    setState(() => _checkingUpdate = true);
    final result = await ref.read(updateCheckerProvider).check(force: true);
    if (!mounted) return;
    setState(() => _checkingUpdate = false);
    final messenger = ScaffoldMessenger.of(context)..hideCurrentSnackBar();
    messenger.showSnackBar(
      switch (result.outcome) {
        UpdateCheckOutcome.available => SnackBar(
          content: Text('Loady ${result.version} est disponible.'),
          action: SnackBarAction(
            label: 'Télécharger',
            onPressed: _downloadUpdate,
          ),
        ),
        UpdateCheckOutcome.upToDate => const SnackBar(
          content: Text('Loady est à jour.'),
        ),
        UpdateCheckOutcome.failed => const SnackBar(
          content: Text(
            'Vérification impossible. Vérifie ta connexion et réessaie.',
          ),
        ),
        UpdateCheckOutcome.unsupported => const SnackBar(
          content: Text('Disponible dans l’application Android.'),
        ),
      },
    );
  }

  Future<void> _downloadUpdate() async {
    final launched = await launchUrl(
      updateDownloadUri(),
      mode: LaunchMode.externalApplication,
    ).catchError((_) => false);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d’ouvrir le lien.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final themeMode = ref.watch(themeModeProvider);
    final appVersion = ref.watch(_appVersionProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Réglages')),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          20, 12, 20, 32 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Text(
            'Préférences',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.palette_outlined),
                          const SizedBox(width: 16),
                          Text('Thème', style: theme.textTheme.titleMedium),
                        ],
                      ),
                      const SizedBox(height: 12),
                      // A switch could only say on or off. "Système" is the
                      // choice the old subtitle described and the app never
                      // offered.
                      SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        // Equal segments across the whole card width, with
                        // tighter padding so "Système" fits beside its icon.
                        expandedInsets: EdgeInsets.zero,
                        style: SegmentedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          iconSize: 18,
                          visualDensity: VisualDensity.compact,
                        ),
                        segments: const [
                          ButtonSegment(
                            value: ThemeMode.light,
                            icon: Icon(Icons.light_mode_outlined),
                            label: _SegmentLabel('Clair'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            icon: Icon(Icons.dark_mode_outlined),
                            label: _SegmentLabel('Sombre'),
                          ),
                          ButtonSegment(
                            value: ThemeMode.system,
                            icon: Icon(Icons.brightness_auto_outlined),
                            label: _SegmentLabel('Système'),
                          ),
                        ],
                        selected: {themeMode},
                        onSelectionChanged: (selection) => ref
                            .read(themeModeProvider.notifier)
                            .setMode(selection.first),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.download_outlined),
                  title: const Text('Emplacement de téléchargement'),
                  subtitle: Text(_locationName),
                  onTap: _chooseLocation,
                  trailing: _customLocation
                      ? IconButton(
                          tooltip: 'Rétablir le dossier Loady',
                          onPressed: _resetLocation,
                          icon: const Icon(Icons.settings_backup_restore),
                        )
                      : const Icon(Icons.chevron_right),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.apps_outlined),
                  title: const Text('Versions des apps'),
                  subtitle: Text(
                    _hasPreferredApps
                        ? 'Oublier les choix « Toujours » (Lite ou normale).'
                        : 'Aucun choix « Toujours » enregistré.',
                  ),
                  enabled: _hasPreferredApps,
                  onTap: _forgetPreferredApps,
                  trailing: _hasPreferredApps
                      ? const Icon(Icons.settings_backup_restore)
                      : null,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'À propos',
            style: theme.textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: const BrandMark(size: 30),
                  title: const Text('Loady'),
                  subtitle: Text(
                    appVersion.when(
                      data: (v) => 'Version $v · Android',
                      loading: () => 'Chargement…',
                      error: (_, _) => 'Version inconnue · Android',
                    ),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.system_update_outlined),
                  title: const Text('Rechercher une mise à jour'),
                  trailing: _checkingUpdate
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : null,
                  onTap: _checkForUpdate,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.shield_outlined),
                  title: const Text('Politique de confidentialité'),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openSitePage(
                    privacyPolicyUrl,
                    'Impossible d’ouvrir la politique.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.gavel_outlined),
                  title: const Text('Conditions d’utilisation'),
                  subtitle: const Text(
                    'Droits d’auteur et bon usage de Loady.',
                  ),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openSitePage(
                    termsOfUseUrl,
                    'Impossible d’ouvrir les conditions.',
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.work_outline_rounded),
                  title: const Text('L’équipe Loady'),
                  subtitle: const Text(
                    'Découvrir qui développe l’application.',
                  ),
                  trailing: const Icon(Icons.open_in_new, size: 18),
                  onTap: () => _openTeamPage(context),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// One line only: on a narrow phone or with a large system font the label
/// shrinks slightly instead of wrapping its last letter onto a second line.
class _SegmentLabel extends StatelessWidget {
  const _SegmentLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => FittedBox(
    fit: BoxFit.scaleDown,
    child: Text(text, maxLines: 1, softWrap: false),
  );
}
