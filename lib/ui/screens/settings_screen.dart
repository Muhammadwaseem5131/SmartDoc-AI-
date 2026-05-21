import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/chat_provider.dart';
import '../../providers/doc_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/theme_provider.dart';
import '../../services/biometric_service.dart';
import '../../services/storage_service.dart';
import '../../services/tts_service.dart';
import '../components/glass_card.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _apiKeyCtrl = TextEditingController();

  bool _obscure = true;
  bool _savingKey = false;
  bool _biometricAvailable = false;
  bool _biometricEnabled = false;

  double _ttsPitch = 1.0;
  double _ttsRate = 0.5;
  bool _ttsUrdu = false;
  List<TtsVoiceOption> _voices = const [];
  String? _selectedVoice;

  @override
  void initState() {
    super.initState();
    _loadKey();
    _loadBiometric();
    _loadTts();
    TtsService.instance.availableVoices.addListener(_onVoicesChanged);
  }

  @override
  void dispose() {
    TtsService.instance.availableVoices.removeListener(_onVoicesChanged);
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  void _onVoicesChanged() {
    if (!mounted) return;
    setState(() {
      _voices = TtsService.instance.availableVoices.value;
    });
  }

  Future<void> _loadKey() async {
    final key = await StorageService.loadApiKey();
    if (key != null && mounted) {
      setState(() => _apiKeyCtrl.text = key);
    }
  }

  Future<void> _loadBiometric() async {
    final available = await BiometricService.instance.isAvailable();
    final enabled = await BiometricService.instance.isEnabled();
    if (!mounted) return;
    setState(() {
      _biometricAvailable = available;
      _biometricEnabled = enabled;
    });
  }

  Future<void> _toggleBiometric(bool value) async {
    if (value) {
      final ok = await BiometricService.instance.authenticate(
        reason: 'Authenticate to enable biometric lock',
      );
      if (!ok) return;
    }
    await BiometricService.instance.setEnabled(value);
    if (mounted) setState(() => _biometricEnabled = value);
  }

  Future<void> _loadTts() async {
    final svc = TtsService.instance;
    await svc.ensureInitialized();
    final selectedName = svc.selectedVoiceName;
    final selectedLocale = svc.selectedVoiceLocale;
    if (!mounted) return;
    setState(() {
      _ttsPitch = svc.pitch;
      _ttsRate = svc.rate;
      _ttsUrdu = svc.urduMode;
      _voices = svc.availableVoices.value;
      if ((selectedName ?? '').isNotEmpty &&
          (selectedLocale ?? '').isNotEmpty) {
        _selectedVoice = '$selectedName|$selectedLocale';
      }
    });
  }

  Future<void> _saveTts() async {
    String? voiceName;
    String? voiceLocale;
    if ((_selectedVoice ?? '').contains('|')) {
      final parts = _selectedVoice!.split('|');
      voiceName = parts.first;
      voiceLocale = parts.length > 1 ? parts[1] : '';
    }
    await TtsService.instance.saveSettings(
      newPitch: _ttsPitch,
      newRate: _ttsRate,
      newUrduMode: _ttsUrdu,
      newVoiceName: voiceName,
      newVoiceLocale: voiceLocale,
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.t('ttsSaved')),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _saveKey() async {
    setState(() => _savingKey = true);
    await context.read<ChatProvider>().setApiKey(_apiKeyCtrl.text.trim());
    if (!mounted) return;
    setState(() => _savingKey = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.l10n.t('apiKeySaved')),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _clearAll() async {
    final l10n = context.l10n;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(l10n.t('clearAllConfirmTitle')),
        content: Text(l10n.t('clearAllConfirmBody')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.t('cancel')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
            child: Text(l10n.t('clearAllData')),
          ),
        ],
      ),
    );

    if (ok == true && mounted) {
      await StorageService.clearAll();
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isDark = context.watch<ThemeProvider>().isDark;
    final chat = context.watch<ChatProvider>();
    final docProv = context.watch<DocProvider>();
    final localeProvider = context.watch<LocaleProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.t('settings')),
        centerTitle: false,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        physics: const BouncingScrollPhysics(),
        children: [
          _SectionHeader(l10n.t('enterApiKey')),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('getApiKeyAt'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _apiKeyCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    hintText: 'AIza...',
                    prefixIcon: const Icon(Icons.key_rounded),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_rounded
                            : Icons.visibility_off_rounded,
                      ),
                      onPressed: () => setState(() => _obscure = !_obscure),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: _savingKey ? null : _saveKey,
                        icon: _savingKey
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.save_rounded, size: 18),
                        label: Text(
                          _savingKey ? l10n.t('saving') : l10n.t('saveKey'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: (chat.hasApiKey
                                ? AppColors.success
                                : AppColors.error)
                            .withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        chat.hasApiKey
                            ? Icons.check_circle_rounded
                            : Icons.cancel_rounded,
                        color: chat.hasApiKey
                            ? AppColors.success
                            : AppColors.error,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(l10n.t('appearance')),
          const SizedBox(height: 10),
          GlassCard(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Icon(
                      isDark
                          ? Icons.dark_mode_rounded
                          : Icons.light_mode_rounded,
                      color: AppColors.primary,
                    ),
                    const SizedBox(width: 12),
                    Text(
                      isDark ? l10n.t('darkMode') : l10n.t('lightMode'),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
                Switch.adaptive(
                  value: isDark,
                  activeThumbColor: AppColors.primary,
                  onChanged: (_) => context.read<ThemeProvider>().toggleTheme(),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(l10n.t('language')),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.t('languageAutoDetect'),
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<AppLocaleMode>(
                  initialValue: localeProvider.mode,
                  items: [
                    DropdownMenuItem(
                      value: AppLocaleMode.auto,
                      child: Text(
                          '${l10n.t('auto')} (${l10n.t('languageAutoDetect')})'),
                    ),
                    DropdownMenuItem(
                      value: AppLocaleMode.english,
                      child: Text(l10n.t('english')),
                    ),
                    DropdownMenuItem(
                      value: AppLocaleMode.romanUrdu,
                      child: Text(l10n.t('romanUrdu')),
                    ),
                  ],
                  onChanged: (value) {
                    if (value != null) {
                      context.read<LocaleProvider>().setMode(value);
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(l10n.t('biometricLock')),
          const SizedBox(height: 10),
          GlassCard(
            child: _biometricAvailable
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          const Icon(
                            Icons.fingerprint_rounded,
                            color: AppColors.primary,
                          ),
                          const SizedBox(width: 12),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.t('biometricLock'),
                                style: Theme.of(context).textTheme.bodyLarge,
                              ),
                              Text(
                                l10n.t('biometricHelp'),
                                style: Theme.of(context)
                                    .textTheme
                                    .bodySmall
                                    ?.copyWith(
                                      color: AppColors.textDarkSecondary,
                                    ),
                              ),
                            ],
                          ),
                        ],
                      ),
                      Switch.adaptive(
                        value: _biometricEnabled,
                        activeThumbColor: AppColors.primary,
                        onChanged: _toggleBiometric,
                      ),
                    ],
                  )
                : Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.warning,
                        size: 18,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          l10n.t('biometricUnavailable'),
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(l10n.t('voiceSettings')),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${l10n.t('pitch')}: ${_ttsPitch.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                Slider(
                  value: _ttsPitch,
                  min: 0.5,
                  max: 2.0,
                  divisions: 15,
                  activeColor: AppColors.primary,
                  label: _ttsPitch.toStringAsFixed(1),
                  onChanged: (v) => setState(() => _ttsPitch = v),
                ),
                const SizedBox(height: 6),
                Text(
                  '${l10n.t('speechRate')}: ${_ttsRate.toStringAsFixed(1)}',
                  style: Theme.of(context).textTheme.bodyLarge,
                ),
                Slider(
                  value: _ttsRate,
                  min: 0.1,
                  max: 1.0,
                  divisions: 9,
                  activeColor: AppColors.accent,
                  label: _ttsRate.toStringAsFixed(1),
                  onChanged: (v) => setState(() => _ttsRate = v),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.language_rounded,
                          color: AppColors.info,
                          size: 20,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          l10n.t('defaultUrduMode'),
                          style: Theme.of(context).textTheme.bodyLarge,
                        ),
                      ],
                    ),
                    Switch.adaptive(
                      value: _ttsUrdu,
                      activeThumbColor: AppColors.info,
                      onChanged: (v) => setState(() => _ttsUrdu = v),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String?>(
                  initialValue: _selectedVoice,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.record_voice_over_rounded),
                  ),
                  hint: Text(l10n.t('voiceOptional')),
                  items: [
                    DropdownMenuItem<String?>(
                      value: null,
                      child: Text(l10n.t('defaultSystemVoice')),
                    ),
                    ..._voices.map((voice) {
                      final key = '${voice.name}|${voice.locale}';
                      return DropdownMenuItem<String?>(
                        value: key,
                        child: Text('${voice.name} (${voice.locale})'),
                      );
                    }),
                  ],
                  onChanged: (value) => setState(() => _selectedVoice = value),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _saveTts,
                    icon: const Icon(Icons.save_rounded, size: 18),
                    label: Text(l10n.t('saveTtsSettings')),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(l10n.t('storage')),
          const SizedBox(height: 10),
          GlassCard(
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.folder_rounded,
                  label: l10n.t('documents'),
                  value: '${docProv.documents.length}',
                ),
                const Divider(height: 20),
                _InfoTile(
                  icon: Icons.check_circle_rounded,
                  label: l10n.t('ready'),
                  value: '${docProv.processedDocuments.length}',
                  valueColor: AppColors.success,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(l10n.t('about')),
          const SizedBox(height: 10),
          const GlassCard(
            child: Column(
              children: [
                _InfoTile(
                  icon: Icons.auto_awesome_rounded,
                  label: 'App',
                  value: AppConstants.appName,
                ),
                Divider(height: 16),
                _InfoTile(
                  icon: Icons.model_training_rounded,
                  label: 'AI Model',
                  value: 'Gemini 1.5 Pro',
                ),
                Divider(height: 16),
                _InfoTile(
                  icon: Icons.emoji_events_rounded,
                  label: 'Hackathon',
                  value: 'AISeekho 2026',
                ),
                Divider(height: 16),
                _InfoTile(
                  icon: Icons.code_rounded,
                  label: 'Built with',
                  value: 'Flutter + Dart',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          _SectionHeader(l10n.t('dangerZone')),
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: _clearAll,
            icon: const Icon(Icons.delete_forever_rounded,
                color: AppColors.error),
            label: Text(
              l10n.t('clearAllData'),
              style: const TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              minimumSize: const Size(double.infinity, 0),
              backgroundColor: AppColors.error.withValues(alpha: 0.08),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
                side: BorderSide(
                  color: AppColors.error.withValues(alpha: 0.3),
                ),
              ),
            ),
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 15),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({
    required this.icon,
    required this.label,
    required this.value,
    this.valueColor,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.primary, size: 18),
        const SizedBox(width: 12),
        Expanded(
          child: Text(label, style: Theme.of(context).textTheme.bodyLarge),
        ),
        Text(
          value,
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: valueColor,
              ),
        ),
      ],
    );
  }
}
