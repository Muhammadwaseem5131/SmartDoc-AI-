# SmartDoc AI 🤖📄

> **AISeekho 2026 Google Antigravity Hackathon** — Enterprise Data Intelligence Challenge

A powerful Flutter mobile app that lets Pakistani small businesses ask questions about their PDFs, Excel sheets, and scanned documents using **Google Gemini 1.5 Pro** as the AI backbone.

---

## ✨ Features

| Feature | Details |
|---|---|
| 📁 **Document Upload** | PDF, Excel (.xlsx/.xls), CSV, JPG, PNG — up to 20 MB |
| 🧠 **Agentic AI** | Step-by-step reasoning with Gemini 1.5 Pro |
| 💬 **Bilingual Chat** | English + Roman Urdu queries supported |
| 📊 **Confidence Score** | Every answer includes a confidence % |
| 🔍 **Thinking Process** | Expand to see agent's reasoning steps |
| 📄 **PDF Export** | Export any AI answer as a formatted PDF report |
| 🌙 **Dark / Light Mode** | Persistent theme preference |

---

## 🚀 Quick Start

### 1. Prerequisites
- Flutter SDK ≥ 3.1.0
- Dart ≥ 3.1.0
- A [Google Gemini API Key](https://ai.google.dev)

### 2. Install dependencies
```bash
flutter pub get
```

### 3. Add your API key
Open **Settings** inside the app and paste your Gemini API key, **or** set it directly in:
```
lib/core/constants/app_constants.dart
```
```dart
static const String geminiApiKey = 'YOUR_GEMINI_API_KEY_HERE';
```

### 4. Run the app
```bash
flutter run
```

---

## 🏗️ Project Structure

```
lib/
├── main.dart                         # App entry point
├── core/
│   ├── constants/app_constants.dart  # API key, prompts, config
│   ├── theme/app_theme.dart          # Dark/light themes, colors
│   └── utils/pdf_exporter.dart       # PDF export utility
├── models/
│   ├── document_model.dart           # Document data model
│   └── message_model.dart            # Chat message + AgentStep
├── providers/
│   ├── doc_provider.dart             # Document state management
│   ├── chat_provider.dart            # Chat + Gemini state
│   └── theme_provider.dart           # Theme persistence
├── services/
│   ├── gemini_service.dart           # Gemini agentic calls
│   ├── file_parser_service.dart      # PDF/Excel/Image extraction
│   └── storage_service.dart          # SharedPreferences persistence
└── ui/
    ├── screens/
    │   ├── splash_screen.dart        # Animated splash
    │   ├── home_screen.dart          # Document list + upload
    │   ├── chat_screen.dart          # AI chat interface
    │   ├── document_detail_screen.dart # Doc metadata + preview
    │   └── settings_screen.dart      # API key + preferences
    ├── widgets/
    │   ├── chat_bubble.dart          # User/agent message bubble
    │   ├── document_card.dart        # Document list item
    │   ├── agent_thinking_widget.dart# Collapsible reasoning panel
    │   ├── confidence_badge.dart     # Confidence indicator
    │   └── typing_indicator.dart     # Animated dots
    └── components/
        ├── glass_card.dart           # Reusable card
        └── gradient_button.dart      # Gradient CTA button
```

---

## 🤖 How the Agent Works

```
User Query
    │
    ▼
1. DocProvider builds context (extracted text from all docs)
    │
    ▼
2. GeminiService builds multi-modal prompt
   ├── Text: document contents (truncated to 8K chars each)
   └── Images: sent as base64 inline data for Gemini Vision
    │
    ▼
3. Gemini 1.5 Pro reasons step-by-step (chain-of-thought)
    │
    ▼
4. Response parsed as structured JSON:
   ├── thinking_steps[]  ← shown in collapsible panel
   ├── answer            ← shown in chat bubble (Markdown)
   ├── confidence        ← shown as color-coded badge
   ├── documents_used[]  ← shown as source chips
   └── data_points{}     ← included in PDF export
    │
    ▼
5. User can export full report as PDF
```

---

## 📱 Sample Queries

| English | Roman Urdu |
|---|---|
| "Total sales in March?" | "March mein total kitni sales hui?" |
| "Summarize this contract" | "Is contract ka summary do" |
| "What's the pending amount?" | "Kitne paise pending hain?" |
| "Top 5 expenses this quarter" | "Is quarter ke top 5 kharche kya hain?" |
| "Are there any unpaid invoices?" | "Konsa invoice unpaid hai?" |

---

## 🛠️ Tech Stack

- **Flutter** — Cross-platform UI framework
- **Google Gemini 1.5 Pro** — LLM backbone via `google_generative_ai`
- **Provider** — State management
- **syncfusion_flutter_pdf** — PDF text extraction
- **excel** — Excel file parsing
- **pdf + printing** — PDF report generation
- **flutter_animate** — Micro-animations
- **shared_preferences** — Local persistence

---

## 📦 Key Dependencies

```yaml
google_generative_ai: ^0.4.3
provider: ^6.1.1
file_picker: ^8.0.3
syncfusion_flutter_pdf: ^26.1.35
excel: ^4.0.2
pdf: ^3.11.0
printing: ^5.12.0
flutter_animate: ^4.5.0
flutter_markdown: ^0.6.22
google_fonts: ^6.2.1
```

---

## 🏆 Hackathon: AISeekho 2026

**Challenge:** Enterprise Data Intelligence  
**Theme:** Help small businesses in Pakistan leverage AI for document analysis  
**Model:** Google Gemini 1.5 Pro (via Antigravity)

---

## 📄 License

MIT © 2026 SmartDoc AI Team
