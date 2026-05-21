import 'package:flutter/material.dart';

enum AppLocaleMode { auto, english, romanUrdu }

class AppLocalizations {
  AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = <Locale>[
    Locale('en'),
    Locale('ur'),
  ];

  static AppLocalizations of(BuildContext context) {
    final value = Localizations.of<AppLocalizations>(context, AppLocalizations);
    return value ?? AppLocalizations(const Locale('en'));
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const Map<String, Map<String, String>> _localizedValues = {
    'en': {
      'appName': 'SmartDoc AI',
      'tagline': 'Enterprise Data Intelligence',
      'hackathon': 'AISeekho 2026 Hackathon',
      'poweredByGemini': 'Powered by Google Gemini',
      'settings': 'Settings',
      'documents': 'Documents',
      'uploadDocument': 'Upload Document',
      'processing': 'Processing...',
      'max20mb': 'Max 20 MB',
      'askAi': 'Ask AI',
      'askAboutDocuments': 'Ask AI About Your Documents',
      'yourDocuments': 'Your Documents',
      'noDocuments': 'No documents yet',
      'uploadToStart':
          'Upload a PDF, Excel, or image to start asking questions.',
      'chatTitle': 'SmartDoc AI',
      'exportFullChat': 'Export full chat',
      'clearChat': 'Clear chat',
      'askAnything': 'Ask Anything About Your Documents',
      'languageHint': 'English • Roman Urdu • Both',
      'listening': 'Listening...',
      'askPlaceholder': 'Ask in English or Roman Urdu...',
      'touchToAuthenticate': 'Touch to authenticate',
      'authDocsMessage': 'Authenticate to access your documents.',
      'verifying': 'Verifying...',
      'authFailed': 'Authentication failed. Tap to retry.',
      'securedWithBiometrics': 'Secured with biometrics',
      'biometricLock': 'Biometric Lock',
      'biometricHelp': 'Lock app with fingerprint / face',
      'biometricUnavailable': 'Biometric not available on this device.',
      'voiceSettings': 'Voice & TTS Settings',
      'pitch': 'Pitch',
      'speechRate': 'Speech Rate',
      'defaultUrduMode': 'Default Urdu Mode',
      'saveTtsSettings': 'Save TTS Settings',
      'voiceOptional': 'Voice (optional)',
      'defaultSystemVoice': 'Default system voice',
      'ttsSaved': 'TTS settings saved!',
      'appearance': 'Appearance',
      'darkMode': 'Dark Mode',
      'lightMode': 'Light Mode',
      'storage': 'Storage',
      'about': 'About',
      'dangerZone': 'Danger Zone',
      'clearAllData': 'Clear All Data & Documents',
      'clearAllConfirmTitle': 'Clear All Data?',
      'clearAllConfirmBody':
          'This will delete all documents and settings. Are you sure?',
      'cancel': 'Cancel',
      'save': 'Save',
      'delete': 'Delete',
      'deleteDocument': 'Delete Document?',
      'removeDocumentQ': 'Remove "{name}"?',
      'fileInfo': 'File Info',
      'type': 'Type',
      'size': 'Size',
      'uploaded': 'Uploaded',
      'status': 'Status',
      'ready': 'Ready',
      'extractedPreview': 'Extracted Content Preview',
      'askAboutThisDoc': 'Ask AI About This Document',
      'visualAnalysis': 'Visual Analysis',
      'value': 'Value',
      'share': 'Share',
      'rawData': 'Raw Data',
      'close': 'Close',
      'copy': 'Copy',
      'listen': 'Listen',
      'stop': 'Stop',
      'exportPdf': 'Export PDF',
      'copied': 'Copied to clipboard',
      'language': 'Language',
      'languageMode': 'Language Mode',
      'auto': 'Auto',
      'english': 'English',
      'romanUrdu': 'Roman Urdu',
      'recentVoiceInputs': 'Recent voice inputs',
      'loadOlderMessages': 'Load older messages',
      'apiKeySaved': 'API key saved!',
      'enterApiKey': 'Enter Gemini API Key',
      'getApiKeyAt': 'Get your free key at ai.google.dev',
      'saveKey': 'Save Key',
      'saving': 'Saving...',
      'chatExported': 'Chat exported: {path}',
      'pdfSaved': 'PDF saved: {path}',
      'exportFailed': 'Export failed: {error}',
      'print': 'Print',
      'exportAs': 'Export As',
      'exportPdfOption': 'PDF Report',
      'exportHtmlOption': 'HTML Report',
      'htmlSaved': 'HTML report saved: {path}',
      'reportSummary': 'Report Summary',
      'fullConversation': 'Full Conversation',
      'languageAutoDetect': 'Auto-detect from device',
      'documentsLoaded': '{count} doc(s) loaded',
    },
    'ur': {
      'appName': 'SmartDoc AI',
      'tagline': 'Business Data Intelligence',
      'hackathon': 'AISeekho 2026 Hackathon',
      'poweredByGemini': 'Google Gemini se powered',
      'settings': 'Settings',
      'documents': 'Documents',
      'uploadDocument': 'Document Upload karein',
      'processing': 'Process ho raha hai...',
      'max20mb': 'Max 20 MB',
      'askAi': 'AI se poochein',
      'askAboutDocuments': 'Apne documents par AI se sawal karein',
      'yourDocuments': 'Aap ke Documents',
      'noDocuments': 'Abhi koi document nahi',
      'uploadToStart':
          'PDF, Excel ya image upload karein aur sawal shuru karein.',
      'chatTitle': 'SmartDoc AI',
      'exportFullChat': 'Poori chat export karein',
      'clearChat': 'Chat saaf karein',
      'askAnything': 'Apne documents ke bare mein kuch bhi poochein',
      'languageHint': 'English • Roman Urdu • Dono',
      'listening': 'Sun raha hoon...',
      'askPlaceholder': 'English ya Roman Urdu mein poochein...',
      'touchToAuthenticate': 'Authenticate karne ke liye tap karein',
      'authDocsMessage': 'Documents access ke liye authenticate karein.',
      'verifying': 'Verify ho raha hai...',
      'authFailed': 'Authentication fail hui. Dobara tap karein.',
      'securedWithBiometrics': 'Biometrics se secure',
      'biometricLock': 'Biometric Lock',
      'biometricHelp': 'Fingerprint / face se app lock karein',
      'biometricUnavailable': 'Is device par biometric available nahi.',
      'voiceSettings': 'Voice aur TTS Settings',
      'pitch': 'Pitch',
      'speechRate': 'Bolne ki speed',
      'defaultUrduMode': 'Default Urdu Mode',
      'saveTtsSettings': 'TTS settings save karein',
      'voiceOptional': 'Voice (optional)',
      'defaultSystemVoice': 'Default system voice',
      'ttsSaved': 'TTS settings save ho gayi!',
      'appearance': 'Appearance',
      'darkMode': 'Dark Mode',
      'lightMode': 'Light Mode',
      'storage': 'Storage',
      'about': 'About',
      'dangerZone': 'Danger Zone',
      'clearAllData': 'Saara data aur documents delete karein',
      'clearAllConfirmTitle': 'Saara data clear karein?',
      'clearAllConfirmBody':
          'Is se saare documents aur settings delete ho jayenge. Confirm?',
      'cancel': 'Cancel',
      'save': 'Save',
      'delete': 'Delete',
      'deleteDocument': 'Document delete karein?',
      'removeDocumentQ': '"{name}" hatana hai?',
      'fileInfo': 'File Info',
      'type': 'Type',
      'size': 'Size',
      'uploaded': 'Upload time',
      'status': 'Status',
      'ready': 'Ready',
      'extractedPreview': 'Extracted content preview',
      'askAboutThisDoc': 'Is document par AI se poochein',
      'visualAnalysis': 'Visual Analysis',
      'value': 'Value',
      'share': 'Hissa',
      'rawData': 'Raw Data',
      'close': 'Band',
      'copy': 'Copy',
      'listen': 'Sunein',
      'stop': 'Stop',
      'exportPdf': 'PDF Export',
      'copied': 'Clipboard mein copy ho gaya',
      'language': 'Zabaan',
      'languageMode': 'Language Mode',
      'auto': 'Auto',
      'english': 'English',
      'romanUrdu': 'Roman Urdu',
      'recentVoiceInputs': 'Recent voice inputs',
      'loadOlderMessages': 'Purane messages load karein',
      'apiKeySaved': 'API key save ho gayi!',
      'enterApiKey': 'Gemini API Key daalein',
      'getApiKeyAt': 'Free key ai.google.dev se lein',
      'saveKey': 'Key save karein',
      'saving': 'Save ho raha hai...',
      'chatExported': 'Chat export ho gayi: {path}',
      'pdfSaved': 'PDF save ho gayi: {path}',
      'exportFailed': 'Export fail hua: {error}',
      'print': 'Print',
      'exportAs': 'Export format',
      'exportPdfOption': 'PDF Report',
      'exportHtmlOption': 'HTML Report',
      'htmlSaved': 'HTML report save hui: {path}',
      'reportSummary': 'Report Summary',
      'fullConversation': 'Puri Conversation',
      'languageAutoDetect': 'Device se auto-detect',
      'documentsLoaded': '{count} doc(s) load hue',
    },
  };

  String t(String key, {Map<String, String> params = const {}}) {
    final lang = locale.languageCode.toLowerCase();
    final values = _localizedValues[lang] ?? _localizedValues['en']!;
    var text = values[key] ?? _localizedValues['en']![key] ?? key;
    for (final entry in params.entries) {
      text = text.replaceAll('{${entry.key}}', entry.value);
    }
    return text;
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) => AppLocalizations.supportedLocales
      .map((e) => e.languageCode)
      .contains(locale.languageCode);

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension LocalizationX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
