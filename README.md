# StockMind 🧠🛒
> **Offline-First Voice AI Business Partner for Indian Kirana & Grocery Stores**

StockMind empowers small Indian retail and kirana shop owners with an intelligent, voice-first business assistant that speaks **Tamil, Tanglish, and English**. Built for real-world store conditions, StockMind operates with **100% offline capability and zero secret keys required**, handling rapid multi-item voice billing, real-time inventory tracking, low-stock reorder suggestions, purchase draft generation, margin guardrails, and daily/monthly P&L analytics—all driven by a strict architectural guarantee: **AI classifies intent, but deterministic Dart domain services handle all calculations and database mutations.**

---

## 📱 Screenshots

| Home & Daily Snapshot | Voice Billing & Cart | AI Business Assistant |
| :---: | :---: | :---: |
| ![Home Screen](screenshots/screen_home.png) | ![Billing Screen](screenshots/screen_billing.png) | ![Assistant Screen](screenshots/screen_assistant.png) |

| Business Insights & Trends | Daily & Monthly P&L Reports | Dynamic Slow-Mover Discounts |
| :---: | :---: | :---: |
| ![Insights Screen](screenshots/screen_insights.png) | ![Reports Screen](screenshots/screen_reports.png) | ![Discounts](screenshots/screen_discounts.png) |

*(Screenshots can be placed in the `screenshots/` directory).*

---

## ✨ Features

- **🗣️ Natural Voice & Text Assistant (Tamil, Tanglish, English)**
  - Bilingual conversational interface powered by local pattern matching and an optional Google Gemini 1.5 Flash cloud enhancement.
  - Native text-to-speech (TTS) voice explanations in conversational Tanglish for busy shopkeepers.
- **⚡ Rapid Multi-Item Voice Billing**
  - Parse multiple grocery items, quantities, and units from a single spoken sentence (e.g., *"2 kilo sugar and 1 packet tea podu"*).
  - Instant cart addition, stock validation, and atomic checkout with inventory deduction.
- **📦 Smart Reorder & Purchase Drafts**
  - Real-time stock tracking with configurable safety buffers.
  - Automatically aggregates reorder suggestions into structured supplier purchase drafts with one-tap or voice approval.
- **🛡️ Margin & Safe Discount Guardrails**
  - Dead-stock and slow-mover detection with locked capital calculations.
  - Recommends promotions only when profit margins stay above safety thresholds; warns with *"Discount venaam, margin kammi"* when unsafe.
- **📈 Actionable Business Insights**
  - 7-day sales trend line chart with interactive tooltips and weekday labels.
  - Top 5 best sellers by units and revenue; next-week demand forecasting with growth trend chips (e.g., Sunflower Oil rising).
  - Single-tap "Explain everything" audio narration of ranked priorities.
- **💰 Daily & Monthly P&L Reports & Expenses**
  - Instant financial health tracking: Revenue, Cost of Goods Sold (COGS), operating expenses, and net profit.
  - Quick operating expense logger (Rent, Electricity, Transport, Wages, Other) with voice read-aloud.
- **🔄 Deterministic Demo State & Instant Reset**
  - Pre-seeded with 15 realistic Indian grocery products, 30 days of sales history, and 30 days of expense records.
  - Single-tap "Reset demo data" to effortlessly reset and replay the demo.

---

## ⚙️ How It Works: The "AI Never Calculates" Rule

In financial and inventory applications, LLMs cannot be trusted to perform reliable arithmetic or alter business data directly. StockMind adheres strictly to the **Separation of Reasoning and Calculation** principle:

1. **Voice / Text Capture**: Shopkeeper speaks in Tamil, Tanglish, or English.
2. **Intent Parsing & Entity Extraction**:
   - Primary: Offline rule-based regex / fuzzy matcher extracts intent and parameters (product names, quantities, units).
   - Optional Secondary: Gemini 1.5 Flash REST client provides semantic understanding when online.
   - **Crucial Rule**: The AI *only* outputs a structured intent JSON. It is **never** permitted to calculate totals, compute margins, or mutate the database directly.
3. **Deterministic Dart Domain Services**:
   - `CartService`, `BillingTransaction`, `ReorderService`, `DiscountService`, and `AnalyticsService` execute all mathematical calculations, stock validation, and margin formulas.
4. **Atomic Local Persistence**:
   - Drift (SQLite) applies changes inside atomic database transactions, ensuring consistent state and audit trails.
5. **Real-time Reactive UI & Tanglish TTS**:
   - Riverpod 3 streams refresh UI components automatically, and `SpeechOutputService` speaks the response.

```
┌────────────────────────────────────────────────────────┐
│               Shopkeeper Input (Voice / Text)          │
│            "Add 2 kg sugar and 1 packet tea"           │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│       Dual Intent Parser (Offline Rule-Based / Gemini) │
│       --> Extracts: Intent=ADD_TO_CART, Items=[...]    │
│            [AI NEVER CALCULATES NUMBERS]               │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│            Pure-Dart Domain Services Layer             │
│   • CartService          • DiscountService             │
│   • ReorderService       • AnalyticsService            │
│       --> Calculates totals, margins, stock thresholds │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│             Atomic Local Persistence (Drift SQLite)    │
│       --> Transactions, StockMovements, Expenses       │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│          Reactive UI (Riverpod 3) & Audio Narration    │
│            --> Screen updates + Tanglish TTS voice     │
└────────────────────────────────────────────────────────┘
```

---

## 🛠️ Tech Stack

- **Framework**: Flutter 3.x (Dart 3.x)
- **State Management**: Riverpod 3 with code-generation (`riverpod_annotation`, `flutter_riverpod`)
- **Local Database**: Drift SQLite (`drift`, `drift_flutter`)
- **Speech & Audio**: `speech_to_text`, `flutter_tts`
- **Charts & Visualization**: `fl_chart`
- **Cloud AI (Optional)**: Google Gemini 1.5 Flash via REST (`http`)
- **Testing**: Pure-Dart unit testing suite with zero emulator dependency

---

## 🚀 How to Run in 4 Commands (No Keys Required)

StockMind runs 100% offline out-of-the-box. No backend services, no API keys, and no network setup are needed.

```bash
# 1. Clone repository
git clone https://github.com/your-username/stock_mind.git

# 2. Enter project folder
cd stock_mind

# 3. Install dependencies
flutter pub get

# 4. Launch app on connected device or emulator
flutter run
```

*(Note: Drift database schema and Riverpod providers are already pre-generated in the repository. If you make model changes, regenerate via `dart run build_runner build -d`).*

---

## 🔑 Optional Gemini 1.5 Flash Setup

The app works entirely without external API keys using its offline intent parser. If you wish to enable the optional cloud-enhanced Gemini engine:

1. Open StockMind on your device.
2. Tap the **Assistant** tab $\rightarrow$ Tap the **Settings** icon (top right).
3. Under **Cloud AI (Optional)**, select **Gemini 1.5 Flash** as your Assistant Engine.
4. Enter your Google Gemini API Key.
5. Tap **Save Settings**.

> **Security Note**: Your Gemini API key is stored strictly on your local device in `SharedPreferences`. It is never transmitted to any third-party server or written to git repository files.

---

## 🎬 Demo Script (Step-by-Step for Judges)

Follow this sequence to test all major capabilities in under 3 minutes:

1. **Deterministic State Check (Home)**
   - Open the **Home** tab. Notice today's revenue, low stock alerts, and quick actions.
2. **Multi-Item Voice Billing (Billing Tab)**
   - Navigate to the **Billing** tab.
   - Tap the microphone icon (or type) and say:
     > *"Add 2 kg sugar and 1 packet tea"* (or in Tanglish: *"2 kilo sugar 1 packet tea podu"*)
   - Watch both items parse instantly into the bill with accurate quantities, unit prices, and subtotal.
   - Tap **Complete Bill** to finalize the sale. Stock updates atomically.
3. **Conversational Assistant & Tanglish TTS (Assistant Tab)**
   - Open the **Assistant** tab.
   - Type or speak: *"What is the stock of sunflower oil?"*
   - Assistant answers with current stock and speaks the Tanglish response aloud.
   - Ask: *"Reorder list kaattu"* (Show reorder list).
   - Assistant shows items below safety buffer and suggests reordering.
4. **Smart Purchase Draft Approval (Orders Tab)**
   - Open **Orders** $\rightarrow$ **Purchase Drafts**.
   - Review the auto-generated draft for low-stock items.
   - Tap **Review & Approve** $\rightarrow$ Confirm. Stock levels immediately replenish.
5. **Business Insights & Audio Explanations (Insights Tab)**
   - Open the **Insights** tab.
   - Toggle period chips (7 days / 30 days) to view the 7-day sales trend line chart and top sellers.
   - View the **Slow Movers** card: see the safe 5% discount recommendation protecting profit margin.
   - Tap **"Explain everything"** at the top: listen as StockMind narrates the top 3 ranked business insights in Tanglish.
6. **Operating Expenses & Financial Health (Reports Tab)**
   - Open the **Reports** tab.
   - Tap **Add Expense** $\rightarrow$ Select **Electricity**, enter **₹250**, and save.
   - Observe the real-time updated Daily P&L (Revenue, COGS, Expenses, Net Profit).
   - Tap the **Read Aloud** button to hear today's financial summary spoken.
7. **Clean Reset for Next Demo**
   - Tap the **Assistant** tab $\rightarrow$ Tap the three-dot menu (top right) $\rightarrow$ Tap **Reset demo data**.
   - All 15 products, historical sales, and expenses restore to their initial deterministic baseline.

---

## 🌐 Offline Guarantee

- **Zero Cloud Reliance**: The entire application runs independently on-device.
- **Pre-Seeded Dataset**: Initial launch seeds 15 standard Indian retail products across 4 categories (Staples, Edible Oils, Beverages, Spices & Dairy), complete with 30 days of realistic sales transactions, demand spikes, and operating expenses.
- **Privacy by Design**: Customer sales, revenue figures, and store inventory never leave the physical device.

---

## 🚧 Limitations & Next Steps

- **Real Kirana Shop Pilot**: Conducting in-store testing with 10 grocery shop owners in Madurai & Chennai to refine Tamil dialect nuances.
- **Secure Backend API Proxy**: Deploying a serverless key proxy to allow enterprise deployments without distributing client-side Gemini keys.
- **Barcode & Optical Scanning**: Adding MLKit camera scanning for rapid packaged goods checkout alongside voice entry.
- **Udhar (Credit) Ledger**: Customer-wise digital khata book with automated Tamil SMS / WhatsApp payment reminders.
- **Expanded Indic Languages**: Adding localized speech support for Hindi, Telugu, Kannada, and Malayalam.

---

## 🧪 Automated Test Instructions

StockMind includes a comprehensive suite of fast, pure-Dart unit tests verifying cart calculations, multi-item speech parsing, checkout transactions, purchase drafts, and assistant dialogs.

Run each test suite with:

```bash
# Cart calculation & stock enforcement
flutter test test/billing/cart_service_test.dart --timeout=60s

# Multi-item voice entity & unit parser (100% fixture accuracy)
flutter test test/billing/multi_item_parser_test.dart --timeout=60s

# Atomic checkout & inventory deduction
flutter test test/billing/bill_checkout_test.dart --timeout=60s

# Reorder aggregation & purchase draft state machine
flutter test test/domain/purchase_draft_service_test.dart --timeout=60s

# Rule-based offline assistant engine & atomic confirmations
flutter test test/assistant/rule_based_assistant_engine_test.dart --timeout=60s

# Business analytics, sales trends & 7-day demand forecasting
flutter test test/domain/analytics_service_test.dart --timeout=60s
```

*(All unit tests execute cleanly in under 5 seconds with zero external dependencies).*

---

## 📦 Release Build Command

To generate an optimized, split-ABI Android release APK signed with debug keys for demonstration:

```bash
flutter build apk --release --split-per-abi
```

**Output APK Locations**:
- `build/app/outputs/flutter-apk/app-arm64-v8a-release.apk` (modern 64-bit devices)
- `build/app/outputs/flutter-apk/app-armeabi-v7a-release.apk` (32-bit devices)
- `build/app/outputs/flutter-apk/app-x86_64-release.apk` (emulators)

---

## 📄 License
This project is licensed under the MIT License.
