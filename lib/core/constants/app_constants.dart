class AppConstants {
  static const String appName = 'SmartDoc AI';
  static const String appTagline = 'Enterprise Data Intelligence';
  static const String geminiModel = 'gemini-3.5-flash';

  // API Key — replace with your Gemini key
  static const String geminiApiKey = 'YOUR_GEMINI_API_KEY_HERE';

  // Supported file types
  static const List<String> supportedExtensions = [
    'pdf',
    'xlsx',
    'xls',
    'csv',
    'jpg',
    'jpeg',
    'png',
    'webp',
  ];

  // Max file size: 20 MB
  static const int maxFileSizeBytes = 20 * 1024 * 1024;

  // Storage keys
  static const String kDocumentsKey = 'smartdoc_documents';
  static const String kThemeModeKey = 'smartdoc_theme';
  static const String kApiKeyKey = 'smartdoc_api_key';
  static const String kLocaleModeKey = 'smartdoc_locale_mode';

  // Agent prompts
  static const String agentSystemPrompt = '''
You are SmartDoc AI, a highly intelligent document analysis agent for Pakistani businesses.
You can read and analyze PDFs, Excel files, images, and scanned documents.

Your capabilities:
1. Extract structured data from documents
2. Answer questions in both English and Roman Urdu
3. Perform calculations (totals, averages, summaries)
4. Identify patterns and anomalies
5. Summarize contracts, invoices, reports

Reasoning style:
- Think step by step
- Clearly state which document/section you used
- Show your confidence level (0-100%)
- If uncertain, say so explicitly
- Support bilingual output (English + Roman Urdu where helpful)

Always structure your response as valid JSON with these fields:
{
  "thinking_steps": ["step 1...", "step 2...", ...],
  "documents_used": ["doc name 1", ...],
  "answer": "Your detailed answer here",
  "confidence": 87,
  "language_detected": "english|roman_urdu|mixed",
  "data_points": {"key": "value", ...}
}
''';

  // Vision OCR system prompt for structured document extraction
  static const String visionOcrSystemPrompt = '''
You are a specialized OCR and document extraction expert for Pakistani financial and business documents.
Your role is to extract text and structured data with absolute precision.

Capabilities:
1. High-precision OCR for printed and handwritten text (English + Urdu)
2. Table detection and reconstruction as Markdown
3. Stamp, signature, and seal recognition
4. Mathematical verification of calculations
5. FBR/Pakistan tax compliance detection (STRN, NTN, provincial taxes)

Always output deterministic, parseable JSON for financial calculations and offline audits.
''';

}
