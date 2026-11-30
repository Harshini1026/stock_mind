import 'package:flutter/widgets.dart';
import '../../domain/voice/voice_models.dart';

/// Central repository of trilingual UI strings outside Assistant dialogue.
///
/// Rules:
/// 1. [en]: Plain English, Western digits 0-9.
/// 2. [ta]: Spoken/Clear Tamil script, Western digits 0-9 (no Tamil numerals).
/// 3. [tanglish]: Colloquial Latin script, Western digits 0-9 (no Tamil Unicode, no formal transliteration).
class UiStrings {
  // =========================================================================
  // 1. BOTTOM NAVIGATION
  // =========================================================================
  static const navHome = LocalizedText(
    en: 'Home',
    ta: 'முகப்பு',
  );

  static const navInventory = LocalizedText(
    en: 'Inventory',
    ta: 'சரக்கு',
  );

  static const navAssistant = LocalizedText(
    en: 'Assistant',
    ta: 'உதவி',
  );

  static const navInsights = LocalizedText(
    en: 'Insights',
    ta: 'நுண்ணறிவு',
  );

  static const navOrders = LocalizedText(
    en: 'Orders',
    ta: 'ஆர்டர்கள்',
  );

  // =========================================================================
  // 2. HOME SCREEN & HEADER
  // =========================================================================
  static const offlineStore = LocalizedText(
    en: 'Offline Store',
    ta: 'ஆஃப்லைன் கடை',
  );

  static const newBillButton = LocalizedText(
    en: 'New Bill',
    ta: 'பில் போடு',
  );

  static const keyMetrics = LocalizedText(
    en: 'Key Metrics',
    ta: 'முக்கிய புள்ளிவிவரங்கள்',
  );

  static const recentTransactions = LocalizedText(
    en: 'Recent Transactions',
    ta: 'சமீபத்திய விற்பனைகள்',
  );

  static const salesTrend7Days = LocalizedText(
    en: '7-Day Sales Trend',
    ta: '7 நாள் விற்பனை போக்கு',
  );

  static const noTransactionsYet = LocalizedText(
    en: 'No transactions recorded yet today.',
    ta: 'இன்று விற்பனை எதுவும் இன்னும் பதிவாகவில்லை.',
  );

  static const statTodaySales = LocalizedText(
    en: "Today's Sales",
    ta: 'இன்றைய விற்பனை',
  );

  static const statEstimatedProfit = LocalizedText(
    en: 'Estimated Profit',
    ta: 'உத்தேச லாபம்',
  );

  static const statLowStockAlerts = LocalizedText(
    en: 'Low Stock Alerts',
    ta: 'குறைந்த ஸ்டாக்',
  );

  static const statActiveProducts = LocalizedText(
    en: 'Active Products',
    ta: 'மொத்த பொருட்கள்',
  );

  static const askStockMind = LocalizedText(
    en: 'Ask StockMind',
    ta: 'StockMind-டம் பேசுங்கள்',
  );

  static LocalizedText ownerGreeting(String name) => LocalizedText(
    en: 'Vanakkam, $name',
    ta: 'வணக்கம், $name',
  );

  static const dailyStorePulse = LocalizedText(
    en: 'Daily Store Pulse',
    ta: 'தினசரி கடை நிலவரம்',
  );

  static const totalRevenue = LocalizedText(
    en: 'Total Revenue',
    ta: 'மொத்த விற்பனை',
  );

  static const vsYesterday = LocalizedText(
    en: 'vs yesterday',
    ta: 'நேற்றைய ஒப்பீடு',
  );

  static const thirtyDayRecorded = LocalizedText(
    en: '30-day recorded',
    ta: '30 நாள் பதிவு',
  );

  static const afterCostExpenses = LocalizedText(
    en: 'After cost & expenses',
    ta: 'அடக்கவிலை மற்றும் செலவுகள் போக',
  );

  static const totalProducts = LocalizedText(
    en: 'Total Products',
    ta: 'மொத்த பொருட்கள்',
  );

  static const activeInventory = LocalizedText(
    en: 'Active inventory',
    ta: 'இருப்பில் உள்ளவை',
  );

  static const lowStockProducts = LocalizedText(
    en: 'Low-Stock Products',
    ta: 'குறைந்த ஸ்டாக் பொருட்கள்',
  );

  static const requiresRestocking = LocalizedText(
    en: 'Requires restocking (Stock <= Safety stock)',
    ta: 'மறுஆர்டர் தேவை (பாதுகாப்பு அளவுக்கு கீழ் உள்ளது)',
  );

  static const allHealthyStock = LocalizedText(
    en: 'All products have healthy stock',
    ta: 'எல்லா பொருட்களும் பாதுகாப்பான அளவில் உள்ளன',
  );

  static const needRestock = LocalizedText(
    en: 'Need Restock',
    ta: 'ஆர்டர் தேவை',
  );

  static const allHealthy = LocalizedText(
    en: 'All Healthy',
    ta: 'பாதுகாப்பானது',
  );

  static const loadingDashboard = LocalizedText(
    en: 'Loading store dashboard...',
    ta: 'டாஷ்போர்டு ஏற்றப்படுகிறது...',
  );

  static const failedToLoadDashboard = LocalizedText(
    en: 'Failed to load dashboard',
    ta: 'டாஷ்போர்டை ஏற்ற முடியவில்லை',
  );

  // =========================================================================
  // 3. INVENTORY SCREEN & DIALOGS
  // =========================================================================
  static const inventoryTitle = LocalizedText(
    en: 'Inventory',
    ta: 'சரக்கு இருப்பு',
  );

  static const searchProductHint = LocalizedText(
    en: 'Search products by name...',
    ta: 'பொருட்களை தேடவும்...',
  );

  static const addProduct = LocalizedText(
    en: 'Add Product',
    ta: 'பொருள் சேர்',
  );

  static const editProduct = LocalizedText(
    en: 'Edit Product',
    ta: 'பொருளை மாற்று',
  );

  static const productName = LocalizedText(
    en: 'Product Name',
    ta: 'பொருளின் பெயர்',
  );

  static const productNameHint = LocalizedText(
    en: 'e.g. White Sugar',
    ta: 'எ.கா. வெள்ளை சர்க்கரை',
  );

  static const category = LocalizedText(
    en: 'Category',
    ta: 'பிரிவு',
  );

  static const unit = LocalizedText(en: 'Unit', ta: 'அளவீடு');

  static const costPrice = LocalizedText(
    en: 'Cost price',
    ta: 'அடக்கவிலை',
  );

  static const sellingPrice = LocalizedText(
    en: 'Selling price',
    ta: 'விற்பனை விலை',
  );

  static const openingStock = LocalizedText(
    en: 'Opening stock',
    ta: 'தொடக்க இருப்பு',
  );

  static const currentStock = LocalizedText(
    en: 'Current Stock',
    ta: 'தற்போதைய ஸ்டாக்',
  );

  static const safetyStock = LocalizedText(
    en: 'Safety Stock',
    ta: 'பாதுகாப்பு ஸ்டாக்',
  );

  static const adjustStock = LocalizedText(
    en: 'Adjust Stock',
    ta: 'ஸ்டாக் மாற்று',
  );

  static const addStock = LocalizedText(
    en: 'Add Stock',
    ta: 'ஸ்டாக் சேர்',
  );

  static const reduceStock = LocalizedText(
    en: 'Reduce Stock',
    ta: 'ஸ்டாக் குறை',
  );

  static const saveProduct = LocalizedText(
    en: 'Save Product',
    ta: 'பொருளை சேமி',
  );

  static const deleteProduct = LocalizedText(
    en: 'Delete Product',
    ta: 'பொருளை நீக்கு',
  );

  static const deleteConfirm = LocalizedText(
    en: 'Are you sure you want to delete this product?',
    ta: 'இந்த பொருளை நீக்க விரும்புகிறீர்களா?',
  );

  static const allFilter = LocalizedText(
    en: 'All',
    ta: 'அனைத்தும்',
  );

  static const lowStockFilter = LocalizedText(
    en: 'Low Stock',
    ta: 'குறைந்த ஸ்டாக்',
  );

  static const expiringFilter = LocalizedText(
    en: 'Expiring Soon',
    ta: 'காலாவதியாகிறது',
  );

  static const noProductsFound = LocalizedText(
    en: 'No products found.',
    ta: 'பொருட்கள் எதுவும் கிடைக்கவில்லை.',
  );

  static const sellingBelowCostWarning = LocalizedText(
    en: 'Selling price is below cost price! You will incur a loss.',
    ta: 'விற்பனை விலை அடக்கவிலையை விட குறைவாக உள்ளது! நஷ்டம் ஏற்படும்.',
  );

  static const aliasesLabel = LocalizedText(
    en: 'Other names (optional)',
    ta: 'மற்ற பெயர்கள் (விருப்பம்)',
  );

  static const aliasesHelper = LocalizedText(
    en: 'Helps voice and search',
    ta: 'குரல் மற்றும் தேடலுக்கு உதவும்',
  );

  static const fieldRequired = LocalizedText(
    en: 'This field is required',
    ta: 'இதை நிரப்பவும்',
  );

  static const invalidNumber = LocalizedText(
    en: 'Please enter a valid number',
    ta: 'சரியான எண்ணை உள்ளிடவும்',
  );

  static const greaterThanZero = LocalizedText(
    en: 'Must be greater than 0',
    ta: '0-ஐ விட அதிகமாக இருக்க வேண்டும்',
  );

  static const deliveryDaysLabel = LocalizedText(
    en: 'Delivery days',
    ta: 'டெலிவரி நாட்கள்',
  );

  static const expiryDate = LocalizedText(
    en: 'Expiry Date',
    ta: 'காலாவதி தேதி',
  );

  static const selectExpiryDate = LocalizedText(
    en: 'Select Expiry Date',
    ta: 'காலாவதி தேதியை தேர்ந்தெடுக்கவும்',
  );

  static const noExpiryDate = LocalizedText(
    en: 'No Expiry Date (Optional)',
    ta: 'காலாவதி தேதி இல்லை (விருப்பம்)',
  );

  static const expiryDateOptional = LocalizedText(
    en: 'Expiry date (optional)',
    ta: 'காலாவதி தேதி (விருப்பம்)',
  );

  static const none = LocalizedText(
    en: 'None',
    ta: 'இல்லை',
  );

  static const productNotFound = LocalizedText(
    en: 'Product not found or deleted.',
    ta: 'பொருள் கிடைக்கவில்லை அல்லது நீக்கப்பட்டது.',
  );

  static const resetFilters = LocalizedText(
    en: 'Reset Search & Filters',
    ta: 'தேடல் மற்றும் வடிகட்டிகளை மீட்டமை',
  );

  static const setCount = LocalizedText(
    en: 'Set Count',
    ta: 'எண்ணிக்கை அமை',
  );

  // =========================================================================
  // 4. BILLING SCREEN & CART
  // =========================================================================
  static const billingTitle = LocalizedText(
    en: 'Quick Billing',
    ta: 'விரைவு பில்லிங்',
  );

  static const searchOrVoiceHint = LocalizedText(
    en: 'Search or tap mic to speak...',
    ta: 'பொருளை தேடவும் அல்லது மைக் தட்டவும்...',
  );

  static const cart = LocalizedText(en: 'Cart', ta: 'கூடை');

  static const cartEmpty = LocalizedText(
    en: 'Cart is empty. Add products to bill.',
    ta: 'கூடை காலியாக உள்ளது. பொருட்களை சேர்க்கவும்.',
  );

  static const clearCart = LocalizedText(
    en: 'Clear Cart',
    ta: 'கூடையை காலி செய்',
  );

  static const totalAmount = LocalizedText(
    en: 'Total Amount',
    ta: 'மொத்த தொகை',
  );

  static LocalizedText itemsCount(int count) => LocalizedText(
    en: '$count items',
    ta: '$count பொருட்கள்',
  );

  static const checkout = LocalizedText(
    en: 'Checkout',
    ta: 'பில் முடி',
  );

  static const billSuccess = LocalizedText(
    en: 'Bill created successfully!',
    ta: 'பில் வெற்றிகரமாக உருவாக்கப்பட்டது!',
  );

  static const receiptTitle = LocalizedText(
    en: 'Bill Receipt',
    ta: 'விற்பனை ரசீது',
  );

  static LocalizedText billReadySpeech(int total) => LocalizedText(
    en: 'Bill ready. Total $total rupees.',
    ta: 'பில் தயார். மொத்தம் $total ரூபாய்.',
  );

  static const printOrShare = LocalizedText(
    en: 'Share / Done',
    ta: 'பகிர் / முடிந்தது',
  );

  static const paymentMode = LocalizedText(
    en: 'Payment Mode',
    ta: 'பணம் செலுத்தும் முறை',
  );

  static const cash = LocalizedText(
    en: 'Cash',
    ta: 'ரொக்கம்',
  );

  static const upi = LocalizedText(en: 'UPI', ta: 'யுபிஐ');

  static const customDiscount = LocalizedText(
    en: 'Discount',
    ta: 'தள்ளுபடி',
  );

  static const subtotal = LocalizedText(
    en: 'Subtotal',
    ta: 'கூட்டுத்தொகை',
  );

  static const netTotal = LocalizedText(
    en: 'Total to Pay',
    ta: 'செலுத்த வேண்டிய தொகை',
  );

  static const thankYouMessage = LocalizedText(
    en: 'Thank you for shopping with us!',
    ta: 'எங்கள் கடையில் வாங்கியதற்கு நன்றி!',
  );

  static const newSale = LocalizedText(
    en: 'New Sale',
    ta: 'புதிய விற்பனை',
  );

  // =========================================================================
  // 5. INSIGHTS SCREEN
  // =========================================================================
  static const insightsTitle = LocalizedText(
    en: 'Business Insights',
    ta: 'வியாபார அறிக்கைகள்',
  );

  static const insightsSubtitle = LocalizedText(
    en: 'Live shop performance & forecasts',
    ta: 'நேரடி கடை செயல்பாடு மற்றும் கணிப்புகள்',
  );

  static const explainAll = LocalizedText(
    en: 'Explain all',
    ta: 'முழுதும் விவரி',
  );

  static const stopAudio = LocalizedText(
    en: 'Stop audio',
    ta: 'நிறுத்து',
  );

  static const bestSellersCardTitle = LocalizedText(
    en: 'Top Selling Products',
    ta: 'அதிக விற்பனையான பொருட்கள்',
  );

  static const bestSellersCardSubtitle = LocalizedText(
    en: 'Based on recent store bills',
    ta: 'சமீபத்திய பில்களின் அடிப்படையில்',
  );

  static const slowMoversCardTitle = LocalizedText(
    en: 'Slow Moving Products',
    ta: 'மெதுவாக விற்கும் பொருட்கள்',
  );

  static const slowMoversCardSubtitle = LocalizedText(
    en: 'Dead stock alerts & clearance suggestions',
    ta: 'தேங்கிய ஸ்டாக் எச்சரிக்கை & தள்ளுபடி பரிந்துரைகள்',
  );

  static const demandForecastCardTitle = LocalizedText(
    en: '7-Day Demand Forecast',
    ta: '7 நாள் தேவை கணிப்பு',
  );

  static const demandForecastCardSubtitle = LocalizedText(
    en: 'Predicted stock needs for the coming week',
    ta: 'அடுத்த வாரத்திற்கான கணிக்கப்பட்ட ஸ்டாக் தேவை',
  );

  static const salesComparisonCardTitle = LocalizedText(
    en: 'Sales Comparison',
    ta: 'விற்பனை ஒப்பீடு',
  );

  static const salesComparisonCardSubtitle = LocalizedText(
    en: 'Day, week, and month growth',
    ta: 'நாள், வாரம் மற்றும் மாத வளர்ச்சி',
  );

  static const topSuggestionsCardTitle = LocalizedText(
    en: 'Smart Recommendations',
    ta: 'ஸ்மார்ட் பரிந்துரைகள்',
  );

  static const topSuggestionsCardSubtitle = LocalizedText(
    en: 'Actionable tips to increase shop profit',
    ta: 'கடை லாபத்தை அதிகரிக்க குறிப்புகள்',
  );

  static const noSalesInPeriod = LocalizedText(
    en: 'No sales in selected period.',
    ta: 'தேர்ந்தெடுக்கப்பட்ட காலத்தில் விற்பனை இல்லை.',
  );

  static const noForecastData = LocalizedText(
    en: 'No forecast data available.',
    ta: 'முன்னறிவிப்பு தரவு எதுவும் இல்லை.',
  );

  static const noSuggestionsAvailable = LocalizedText(
    en: 'No suggestions available to explain right now.',
    ta: 'விளக்குவதற்கு தற்போது பரிந்துரைகள் எதுவும் இல்லை.',
  );

  static const days7 = LocalizedText(
    en: '7 Days',
    ta: '7 நாட்கள்',
  );

  static const days30 = LocalizedText(
    en: '30 Days',
    ta: '30 நாட்கள்',
  );

  static const noSalesThisWeek = LocalizedText(
    en: 'No sales recorded this week.',
    ta: 'இந்த வாரம் விற்பனை எதுவும் பதிவாகவில்லை.',
  );

  static const dailyCollectionPulse = LocalizedText(
    en: "Daily collection & today's pulse",
    ta: 'தினசரி வருமானம் & இன்றைய நிலை',
  );

  static const thisWeek = LocalizedText(
    en: 'This Week',
    ta: 'இந்த வாரம்',
  );

  static const vsLastWeek = LocalizedText(
    en: 'vs last week',
    ta: 'கடந்த வார ஒப்பீடு',
  );

  static const thisMonth = LocalizedText(
    en: 'This Month',
    ta: 'இந்த மாதம்',
  );

  static const vsLastMonth = LocalizedText(
    en: 'vs last month',
    ta: 'கடந்த மாத ஒப்பீடு',
  );

  static const byUnits = LocalizedText(
    en: 'By Units',
    ta: 'எண்ணிக்கை படி',
  );

  static const byRevenue = LocalizedText(
    en: 'By Revenue',
    ta: 'வருமானம் படி',
  );

  static const top5Products = LocalizedText(
    en: 'Top 5 Products',
    ta: 'முதல் 5 பொருட்கள்',
  );

  static const noSalesThisMonth = LocalizedText(
    en: 'No sales recorded for this month',
    ta: 'இந்த மாதத்தில் விற்பனை எதுவும் பதிவாகவில்லை',
  );

  static const expenseBreakdown = LocalizedText(
    en: 'Expense Breakdown',
    ta: 'செலவு விவரங்கள்',
  );

  static const noExpensesThisMonth = LocalizedText(
    en: 'No expenses recorded for this month',
    ta: 'இந்த மாதத்தில் செலவுகள் எதுவும் பதிவாகவில்லை',
  );

  static const profitTag = LocalizedText(
    en: '(Profit)',
    ta: '(லாபம்)',
  );

  static const lossTag = LocalizedText(
    en: '(Loss)',
    ta: '(நஷ்டம்)',
  );

  static const total = LocalizedText(
    en: 'Total',
    ta: 'மொத்தம்',
  );

  static const avgPerDay = LocalizedText(
    en: 'Avg/day',
    ta: 'சராசரி/நாள்',
  );

  // =========================================================================
  // 6. ORDERS & REPORTS SCREEN
  // =========================================================================
  static const ordersTab = LocalizedText(
    en: 'Orders',
    ta: 'ஆர்டர்கள்',
  );

  static const reportsTab = LocalizedText(
    en: 'Reports',
    ta: 'அறிக்கைகள்',
  );

  static const createPurchaseDraft = LocalizedText(
    en: 'Create Draft',
    ta: 'டிராஃப்ட் உருவாக்கு',
  );

  static const draftStatusDraft = LocalizedText(
    en: 'Draft',
    ta: 'டிராஃப்ட்',
  );

  static const draftStatusApproved = LocalizedText(
    en: 'Approved',
    ta: 'அங்கீகரிக்கப்பட்டது',
  );

  static const draftStatusReceived = LocalizedText(
    en: 'Received',
    ta: 'பெறப்பட்டது',
  );

  static const draftStatusDiscarded = LocalizedText(
    en: 'Discarded',
    ta: 'நீக்கப்பட்டது',
  );

  static const markReceived = LocalizedText(
    en: 'Mark Received',
    ta: 'பெறப்பட்டது என குறிக்கவும்',
  );

  static const approveDraft = LocalizedText(
    en: 'Approve Order',
    ta: 'ஆர்டரை அனுமதி',
  );

  static const discardDraft = LocalizedText(
    en: 'Discard Draft',
    ta: 'டிராஃப்ட் நீக்கு',
  );

  static const reportsTabOrdersReports = LocalizedText(
    en: 'Orders & Reports',
    ta: 'ஆர்டர்கள் மற்றும் அறிக்கைகள்',
  );

  static const dateLabel = LocalizedText(
    en: 'Date',
    ta: 'தேதி',
  );

  static const approveDraftTitle = LocalizedText(
    en: 'Approve Draft Order?',
    ta: 'வரைவு ஆர்டரை அங்கீகரிக்கவா?',
  );

  static const approveDraftSuccess = LocalizedText(
    en: 'Order approved! Ready to receive when goods arrive.',
    ta: 'ஆர்டர் அங்கீகரிக்கப்பட்டது! பொருட்கள் வரும்போது பெற தயாராக உள்ளது.',
  );

  static const approve = LocalizedText(
    en: 'Approve',
    ta: 'அங்கீகரி',
  );

  static const discardDraftTitle = LocalizedText(
    en: 'Discard Draft Order?',
    ta: 'வரைவு ஆர்டரை நிராகரிக்கவா?',
  );

  static const discardDraftSuccess = LocalizedText(
    en: 'Draft discarded.',
    ta: 'வரைவு நிராகரிக்கப்பட்டது.',
  );

  static const discard = LocalizedText(
    en: 'Discard',
    ta: 'நிராகரி',
  );

  static const markOrderReceivedTitle = LocalizedText(
    en: 'Mark Order Received?',
    ta: 'ஆர்டர் பெறப்பட்டதாக குறிக்கவா?',
  );

  static const markOrderReceivedSuccess = LocalizedText(
    en: 'Items received! Inventory stocks have been updated.',
    ta: 'பொருட்கள் பெறப்பட்டன! சரக்கு இருப்பு புதுப்பிக்கப்பட்டது.',
  );

  static const confirmReceived = LocalizedText(
    en: 'Confirm Received',
    ta: 'பெற்றதை உறுதிசெய்',
  );

  static const draftNotFound = LocalizedText(
    en: 'Draft not found',
    ta: 'வரைவு கிடைக்கவில்லை',
  );

  static const approveDraftButton = LocalizedText(
    en: 'Approve Draft',
    ta: 'வரைவை அங்கீகரி',
  );

  static const markReceivedSimulate = LocalizedText(
    en: 'Mark Received (Simulate Arrival)',
    ta: 'பெறப்பட்டதாக குறி (வரவை உருவகப்படுத்து)',
  );

  static const noOrdersFound = LocalizedText(
    en: 'No purchase orders or drafts found.',
    ta: 'ஆர்டர்கள் எதுவும் இல்லை.',
  );

  static const dailyReport = LocalizedText(
    en: 'Daily',
    ta: 'தினசரி',
  );

  static const monthlyReport = LocalizedText(
    en: 'Monthly',
    ta: 'மாதாந்திர',
  );

  static const today = LocalizedText(
    en: 'Today',
    ta: 'இன்று',
  );

  static const yesterday = LocalizedText(
    en: 'Yesterday',
    ta: 'நேற்று',
  );

  static const readAloud = LocalizedText(
    en: 'Read aloud',
    ta: 'வாசித்துக் காட்டு',
  );

  static const stopReadAloud = LocalizedText(
    en: 'Stop',
    ta: 'நிறுத்து',
  );

  static const revenue = LocalizedText(
    en: 'Revenue',
    ta: 'விற்பனை',
  );

  static const cogs = LocalizedText(
    en: 'Product Cost',
    ta: 'பொருள் அடக்கவிலை',
  );

  static const expenses = LocalizedText(
    en: 'Expenses',
    ta: 'செலவுகள்',
  );

  static const netProfit = LocalizedText(
    en: 'Estimated Profit',
    ta: 'உத்தேச லாபம்',
  );

  static LocalizedText billsCount(int count) => LocalizedText(
    en: '$count bills',
    ta: '$count பில்கள்',
  );

  static LocalizedText productsSold(int count) => LocalizedText(
    en: '$count items sold',
    ta: '$count பொருட்கள் விற்பனை',
  );

  static const addExpense = LocalizedText(
    en: 'Add Expense',
    ta: 'செலவு சேர்',
  );

  static const expenseCategory = LocalizedText(
    en: 'Category',
    ta: 'பிரிவு',
  );

  static const expenseAmount = LocalizedText(
    en: 'Amount (₹)',
    ta: 'தொகை (₹)',
  );

  static const expenseNote = LocalizedText(
    en: 'Optional Note',
    ta: 'குறிப்பு (விருப்பம்)',
  );

  static const deleteExpenseConfirm = LocalizedText(
    en: 'Delete this expense?',
    ta: 'இந்த செலவை நீக்கவா?',
  );

  static const categoryRent = LocalizedText(
    en: 'Rent',
    ta: 'வாடகை',
  );

  static const categoryElectricity = LocalizedText(
    en: 'Electricity',
    ta: 'மின்சாரம்',
  );

  static const categoryTransport = LocalizedText(
    en: 'Transport',
    ta: 'போக்குவரத்து',
  );

  static const categoryWages = LocalizedText(
    en: 'Wages',
    ta: 'சம்பளம்',
  );

  static const categoryOther = LocalizedText(
    en: 'Other',
    ta: 'மற்றவை',
  );

  // =========================================================================
  // 7. STATUS CHIPS & BADGES
  // =========================================================================
  static const statusInStock = LocalizedText(
    en: 'In Stock',
    ta: 'ஸ்டாக் உள்ளது',
  );

  static const statusLowStock = LocalizedText(
    en: 'Low Stock',
    ta: 'குறைந்த ஸ்டாக்',
  );

  static const statusOutOfStock = LocalizedText(
    en: 'Out of Stock',
    ta: 'ஸ்டாக் இல்லை',
  );

  static const statusExpired = LocalizedText(
    en: 'Expired',
    ta: 'காலாவதியானது',
  );

  static LocalizedText statusExpiringInDays(int days) => LocalizedText(
    en: 'Expiring in $days days',
    ta: '$days நாட்களில் காலாவதி',
  );

  // =========================================================================
  // 8. ASSISTANT TAB & EMPTY STATES
  // =========================================================================
  static const assistantTitle = LocalizedText(
    en: 'Assistant',
    ta: 'உதவியாளர்',
  );

  static const assistantEmptyHint = LocalizedText(
    en: 'Try saying:',
    ta: 'சொல்லிப் பாருங்கள்:',
  );

  static const onboardingCmd1 = LocalizedText(
    en: '"10 sugar sold"',
    ta: '"10 sugar வித்தேன்"',
  );

  static const onboardingCmd2 = LocalizedText(
    en: '"Add 50 kg rice"',
    ta: '"50 kg rice சேர்"',
  );

  static const onboardingCmd3 = LocalizedText(
    en: '"Today sales"',
    ta: '"இன்னிக்கு விற்பனை"',
  );

  static const onboardingCmd4 = LocalizedText(
    en: '"What to order"',
    ta: '"என்ன ஆர்டர் பண்ணனும்"',
  );

  static const typeMessageHint = LocalizedText(
    en: 'Type a command or tap mic...',
    ta: 'தட்டச்சு செய்யவும் அல்லது மைக் பேசவும்...',
  );

  static const sendButton = LocalizedText(
    en: 'Send',
    ta: 'அனுப்பு',
  );

  static const clearChat = LocalizedText(
    en: 'Clear Chat',
    ta: 'அரட்டையை அழி',
  );

  static LocalizedText greetingAssistant(String name) => LocalizedText(
    en: name.trim().isEmpty ? 'Hello!' : 'Hello, ${name.trim()}!',
    ta: name.trim().isEmpty ? 'வணக்கம்!' : 'வணக்கம், ${name.trim()}!',
  );

  static const howCanIHelp = LocalizedText(
    en: 'How can I help you today?',
    ta: 'இன்று நான் உங்களுக்கு எவ்வாறு உதவ முடியும்?',
  );

  static const askAnythingHint = LocalizedText(
    en: 'Ask me anything...',
    ta: 'எதையும் கேளுங்கள்...',
  );

  static const salesTodayCommand = LocalizedText(
    en: 'Sales today',
    ta: 'இன்றைய விற்பனை',
  );

  static const lowStockCommand = LocalizedText(
    en: 'Low stock',
    ta: 'குறைந்த இருப்பு',
  );

  static const whatToOrderCommand = LocalizedText(
    en: 'What to order',
    ta: 'என்ன வாங்க வேண்டும்',
  );

  static const createBillCommand = LocalizedText(
    en: 'Create a bill',
    ta: 'பில் போடு',
  );

  static const listeningNow = LocalizedText(
    en: 'Listening...',
    ta: 'கேட்கிறேன்...',
  );

  static const tapToStop = LocalizedText(
    en: 'Tap to stop',
    ta: 'நிறுத்த தொடவும்',
  );

  static const stopSpeaking = LocalizedText(
    en: 'Stop',
    ta: 'நிறுத்து',
  );

  static const replayAnswer = LocalizedText(
    en: 'Replay',
    ta: 'மீண்டும் பேசு',
  );

  static const bestSellerLabel = LocalizedText(
    en: 'Best seller',
    ta: 'அதிக விற்பனை',
  );

  static const avgPerDayLabel = LocalizedText(
    en: 'Avg / day',
    ta: 'சராசரி / நாள்',
  );

  static const growthLabel = LocalizedText(
    en: 'Growth',
    ta: 'வளர்ச்சி',
  );

  static const salesByCategoryTitle = LocalizedText(
    en: 'Sales by category',
    ta: 'பிரிவு வாரியாக விற்பனை',
  );

  static LocalizedText totalSalesPeriod(int days) => LocalizedText(
    en: 'Total sales ($days days)',
    ta: 'மொத்த விற்பனை ($days நாட்கள்)',
  );

  static const generateFromLowStock = LocalizedText(
    en: 'Generate from low stock',
    ta: 'குறைந்த ஸ்டாக்கில் இருந்து உருவாக்கு',
  );

  static const noProductsNeedOrdering = LocalizedText(
    en: 'No products need ordering right now! Stock is healthy.',
    ta: 'இப்போது எந்தப் பொருளையும் ஆர்டர் செய்யத் தேவையில்லை! ஸ்டாக் சீராக உள்ளது.',
  );

  static LocalizedText orderNumberTitle(int id) => LocalizedText(
    en: 'Order #$id',
    ta: 'ஆர்டர் #$id',
  );

  static const filterAll = LocalizedText(
    en: 'All',
    ta: 'அனைத்தும்',
  );

  static const breakdownTitle = LocalizedText(
    en: 'Revenue Breakdown',
    ta: 'வருவாய் விவரம்',
  );

  static const profitWord = LocalizedText(
    en: 'Profit',
    ta: 'லாபம்',
  );

  static const lossWord = LocalizedText(
    en: 'Loss',
    ta: 'நஷ்டம்',
  );

  static const removeItemConfirmTitle = LocalizedText(
    en: 'Remove Item?',
    ta: 'பொருளை நீக்கவா?',
  );

  static const removeItemConfirmMessage = LocalizedText(
    en: 'Are you sure you want to remove this item from the order?',
    ta: 'இந்த பொருளை ஆர்டரில் இருந்து நீக்க விரும்புகிறீர்களா?',
  );

  static const reviewBill = LocalizedText(
    en: 'Review bill',
    ta: 'பில் சரிபார்',
  );

  static const confirmBill = LocalizedText(
    en: 'Confirm bill',
    ta: 'பில் உறுதிசெய்',
  );

  static const searchProductOrName = LocalizedText(
    en: 'Search product or name',
    ta: 'பொருள் பெயர் தேடுங்கள்',
  );

  static const noProductsMatch = LocalizedText(
    en: 'No products match search',
    ta: 'பொருட்கள் எதுவும் பொருந்தவில்லை',
  );

  static const billReady = LocalizedText(
    en: 'Bill ready',
    ta: 'பில் தயாரானது',
  );

  static const updatedStock = LocalizedText(
    en: 'Updated stock',
    ta: 'புதுப்பிக்கப்பட்ட ஸ்டாக்',
  );

  static const backToHome = LocalizedText(
    en: 'Back to home',
    ta: 'முகப்புக்குச் செல்',
  );

  static LocalizedText onlyStockLeft(String product, int stock, String unit) =>
      LocalizedText(
        en: 'Only $stock $unit of $product available',
        ta: '$product-ல் $stock $unit மட்டுமே உள்ளது',
      );

  static const allowMic = LocalizedText(
    en: 'Allow Mic',
    ta: 'மைக் அனுமதி',
  );

  static const openSettings = LocalizedText(
    en: 'Open Settings',
    ta: 'அமைப்புகளைத் திற',
  );

  static const installTamilVoiceTitle = LocalizedText(
    en: 'Install Tamil Voice',
    ta: 'தமிழ் குரலை நிறுவுக',
  );

  static const installTamilVoiceDesc = LocalizedText(
    en: 'Google TTS provides natural Tamil pronunciation on Android:',
    ta: 'Google TTS ஆண்ட்ராய்டில் இயல்பான தமிழ் உச்சரிப்பை வழங்குகிறது:',
  );

  static const installTamilVoiceStep1 = LocalizedText(
    en: '1. Open Phone Settings > Accessibility > Text-to-speech output.',
    ta: '1. போன் Settings > Accessibility > Text-to-speech output திறக்கவும்.',
  );

  static const installTamilVoiceStep2 = LocalizedText(
    en: '2. Tap Gear (⚙) next to Speech Recognition and Synthesis from Google.',
    ta: '2. Speech Recognition and Synthesis from Google அருகில் உள்ள Gear (⚙) தொடவும்.',
  );

  static const installTamilVoiceStep3 = LocalizedText(
    en: '3. Tap Install voice data > Tamil (India).',
    ta: '3. Install voice data > Tamil (India) தொடவும்.',
  );

  static const installTamilVoiceStep4 = LocalizedText(
    en: '4. Download the Tamil voice pack (~15 MB).',
    ta: '4. தமிழ் குரல் தொகுப்பை (~15 MB) பதிவிறக்கவும்.',
  );

  static const ttsVoiceTestTitle = LocalizedText(
    en: 'TTS Voice Test',
    ta: 'TTS குரல் சோதனை',
  );

  static const ttsVoiceTestPrompt = LocalizedText(
    en: 'Tap a button to test speech output:',
    ta: 'குரல் வெளியீட்டை சோதிக்க பொத்தானைத் தொடவும்:',
  );

  static const testEnglish = LocalizedText(
    en: 'Test English (en-IN)',
    ta: 'ஆங்கில சோதனை (en-IN)',
  );

  static const testTamil = LocalizedText(
    en: 'Test Tamil (ta-IN)',
    ta: 'தமிழ் சோதனை (ta-IN)',
  );

  static const testTanglish = LocalizedText(
    en: 'Test Tanglish (ta-IN voice)',
    ta: 'தங்கிலீஷ் சோதனை (ta-IN)',
  );

  static const voiceTest = LocalizedText(
    en: 'Voice Test',
    ta: 'குரல் சோதனை',
  );

  static const missingTamilVoiceTitle = LocalizedText(
    en: 'Tamil voice not installed',
    ta: 'தமிழ் குரல் நிறுவப்படவில்லை',
  );

  static const installVoiceAction = LocalizedText(
    en: 'Install',
    ta: 'நிறுவு',
  );

  // =========================================================================
  // 9. SETTINGS SCREEN
  // =========================================================================
  static const settingsTitle = LocalizedText(
    en: 'Settings',
    ta: 'அமைப்புகள்',
  );

  static const shopProfileSection = LocalizedText(
    en: 'Shop Profile',
    ta: 'கடை விவரம்',
  );

  static const shopNameLabel = LocalizedText(
    en: 'Shop Name',
    ta: 'கடை பெயர்',
  );

  static const ownerNameLabel = LocalizedText(
    en: 'Owner Name',
    ta: 'உரிமையாளர் பெயர்',
  );

  static const languageSection = LocalizedText(
    en: 'Language',
    ta: 'மொழி',
  );

  static const languageDescription = LocalizedText(
    en: 'Changes the entire app UI, assistant text, and voice output.',
    ta: 'முழு செயலி, உதவியாளர் மற்றும் குரல் மொழியை மாற்றும்.',
  );

  static const appearanceSection = LocalizedText(
    en: 'Appearance',
    ta: 'தோற்றம்',
  );

  static const themeLight = LocalizedText(
    en: 'Light',
    ta: 'வெளிச்சம்',
  );

  static const themeDark = LocalizedText(
    en: 'Dark',
    ta: 'இருள்',
  );

  static const themeSystem = LocalizedText(
    en: 'System',
    ta: 'கணினி முறை',
  );

  static const voiceSection = LocalizedText(
    en: 'Voice & Speech',
    ta: 'குரல் மற்றும் பேச்சு',
  );

  static const muteVoice = LocalizedText(
    en: 'Mute Assistant Voice',
    ta: 'உதவியாளர் குரலை முடக்கு',
  );

  static const muteVoiceDesc = LocalizedText(
    en: 'Read responses silently on screen only.',
    ta: 'திரையில் மட்டும் பார்க்கவும்.',
  );

  static const autoListen = LocalizedText(
    en: 'Auto-listen after questions',
    ta: 'கேள்விக்கு பின் தானாக மைக் ஆன்',
  );

  static const autoListenDesc = LocalizedText(
    en: 'Automatically starts microphone after assistant questions.',
    ta: 'உதவியாளர் கேட்டதும் மைக் தானாக தொடங்கும்.',
  );

  static const speechSpeed = LocalizedText(
    en: 'Speech Speed',
    ta: 'பேச்சு வேகம்',
  );

  static const speechSpeedSlow = LocalizedText(
    en: 'Slow',
    ta: 'மெதுவாக',
  );

  static const speechSpeedNormal = LocalizedText(
    en: 'Normal',
    ta: 'சாதாரண',
  );

  static const speechSpeedFast = LocalizedText(
    en: 'Fast',
    ta: 'வேகமாக',
  );

  static const tamilVoiceStatus = LocalizedText(
    en: 'Tamil Voice Status',
    ta: 'தமிழ் குரல் நிலை',
  );

  static const voiceInstalled = LocalizedText(
    en: 'Installed',
    ta: 'நிறுவப்பட்டுள்ளது',
  );

  static const voiceMissing = LocalizedText(
    en: 'Not installed',
    ta: 'நிறுவப்படவில்லை',
  );

  static const openTtsSettings = LocalizedText(
    en: 'Open Text-to-Speech Settings',
    ta: 'TTS அமைப்புகளை திறக்கவும்',
  );

  static const aiSection = LocalizedText(
    en: 'AI Engine',
    ta: 'செயற்கை நுண்ணறிவு',
  );

  static const aiStatusEnabled = LocalizedText(
    en: 'Gemini Hybrid: Active',
    ta: 'ஜெமினி: இயங்குகிறது',
  );

  static const aiStatusDisabled = LocalizedText(
    en: 'Gemini Hybrid: Off (Rule Engine only)',
    ta: 'ஜெமினி: நிறுத்தப்பட்டுள்ளது (விதிகள் மட்டும்)',
  );

  static const aiSettingsLink = LocalizedText(
    en: 'Configure Gemini Key & Settings',
    ta: 'ஜெமினி அமைப்புகளை மாற்று',
  );

  static const dataSection = LocalizedText(
    en: 'Data Management',
    ta: 'தரவு மேலாண்மை',
  );

  static const resetDemoData = LocalizedText(
    en: 'Reset Demo Data',
    ta: 'டெமோ தரவை மீட்டமை',
  );

  static const resetDemoConfirm = LocalizedText(
    en: 'Reset all products, sales, and orders to the original demo dataset?',
    ta: 'அனைத்து பொருட்களையும் அசல் டெமோ நிலைக்கு மீட்டமைக்கவா?',
  );

  static const reloadTodaySales = LocalizedText(
    en: "Reload Today's Sales",
    ta: 'இன்றைய விற்பனையை மீண்டும் ஏற்று',
  );

  static const aboutSection = LocalizedText(
    en: 'About',
    ta: 'செயலி பற்றி',
  );

  static const appVersion = LocalizedText(
    en: 'StockMind v1.0.0',
    ta: 'StockMind பதிப்பு 1.0.0',
  );

  static const offlineNote = LocalizedText(
    en: 'StockMind works 100% offline without any API keys or network connection.',
    ta: 'StockMind இணையம் மற்றும் எந்த API கீயும் இல்லாமல் 100% ஆஃப்லைனில் இயங்கும்.',
  );

  static const privacyNote = LocalizedText(
    en: 'Privacy Guarantee: All business and inventory data stays securely on your phone. Gemini only receives product names and summary figures when explicitly enabled.',
    ta: 'தனியுரிமை உறுதி: உங்கள் வியாபாரத் தரவுகள் அனைத்தும் உங்கள் போனிலேயே பாதுகாப்பாக இருக்கும்.',
  );

  static const themeLightDesc = LocalizedText(
    en: 'Clean white & sky blue styling',
    ta: 'வெள்ளை மற்றும் நீல வடிவமைப்பு',
  );

  static const themeDarkDesc = LocalizedText(
    en: 'Midnight blue & high contrast',
    ta: 'நள்ளிரவு நீலம் மற்றும் உயர் மாறுபாடு',
  );

  static const themeSystemDesc = LocalizedText(
    en: 'Follow system brightness',
    ta: 'கணினி அமைப்பைப் பின்தொடரவும்',
  );

  static const voiceTestDesc = LocalizedText(
    en: 'Test voice playback in all 3 languages',
    ta: 'அனைத்து 3 மொழிகளிலும் குரல் சோதிக்கவும்',
  );

  static const resetDemoDesc = LocalizedText(
    en: 'Restore 15 deterministic products & 30-day sales history',
    ta: '15 தயாரிப்புகள் & 30 நாள் விற்பனை வரலாற்றை மீட்டமைக்கவும்',
  );

  static const reloadTodayDesc = LocalizedText(
    en: "Re-seed today's non-zero sales transactions",
    ta: 'இன்றைய விற்பனைப் பரிவர்த்தனைகளை மீண்டும் விதைக்கவும்',
  );

  static const demoSubtitle = LocalizedText(
    en: 'Google DeepMind Agent Demo',
    ta: 'கூகிள் டீப்மைண்ட் ஏஜென்ட் டெமோ',
  );

  static const offlineSafeDesc = LocalizedText(
    en: '100% Offline by Default',
    ta: '100% இயல்பாகவே ஆஃப்லைனில் இயங்கும்',
  );

  static const privacySafeDesc = LocalizedText(
    en: 'Privacy Safe',
    ta: 'தனியுரிமை பாதுகாப்பானது',
  );

  static const resetDemoSuccess = LocalizedText(
    en: 'Demo data reset to original seed successfully.',
    ta: 'டெமோ தரவு அசல் நிலைக்கு வெற்றிகரமாக மீட்டமைக்கப்பட்டது.',
  );

  static const reloadTodaySuccess = LocalizedText(
    en: "Today's sales reloaded successfully.",
    ta: 'இன்றைய விற்பனை வெற்றிகரமாக மீண்டும் ஏற்றப்பட்டது.',
  );

  // =========================================================================
  // 10. COMMON ACTIONS, DIALOGS, & SNACKBARS
  // =========================================================================
  static const confirm = LocalizedText(
    en: 'Confirm',
    ta: 'உறுதி செய்',
  );

  static const cancel = LocalizedText(
    en: 'Cancel',
    ta: 'ரத்து',
  );

  static const save = LocalizedText(en: 'Save', ta: 'சேமி');

  static const delete = LocalizedText(
    en: 'Delete',
    ta: 'நீக்கு',
  );

  static const close = LocalizedText(
    en: 'Close',
    ta: 'மூடு',
  );

  static const retry = LocalizedText(
    en: 'Retry',
    ta: 'மீண்டும் முயற்சி',
  );

  static const loading = LocalizedText(
    en: 'Loading...',
    ta: 'ஏற்றப்படுகிறது...',
  );

  static const errorGeneric = LocalizedText(
    en: 'Something went wrong.',
    ta: 'ஏதோ தவறு நடந்துவிட்டது.',
  );

  static const success = LocalizedText(
    en: 'Success',
    ta: 'வெற்றி',
  );

  // 11. Splash & Onboarding
  static const splashTagline = LocalizedText(
    en: 'Smart Voice Inventory & Billing',
    ta: 'குரல் வழி சரக்கு மற்றும் பில்லிங் மேலாண்மை',
  );

  static const welcomeTitle = LocalizedText(
    en: 'Welcome to StockMind',
    ta: 'StockMind-க்கு நல்வரவு',
  );

  static const welcomeSubtitle = LocalizedText(
    en: 'Manage your store inventory, billing, and accounts with simple voice commands.',
    ta: 'குரல் கட்டளைகள் மூலம் உங்கள் கடை சரக்கு, பில்லிங் மற்றும் கணக்குகளை எளிதாக நிர்வகிக்கவும்.',
  );

  static const selectLanguage = LocalizedText(
    en: 'Choose Language',
    ta: 'மொழியைத் தேர்ந்தெடுக்கவும்',
  );

  static const setupStoreProfile = LocalizedText(
    en: 'Store Details (Optional)',
    ta: 'கடை விவரங்கள் (விருப்பத்தேர்வு)',
  );

  static const shopNameHint = LocalizedText(
    en: 'e.g. Annai Maligai',
    ta: 'எ.கா. அன்னை மளிகை',
  );

  static const ownerNameHint = LocalizedText(
    en: 'e.g. Murugan',
    ta: 'எ.கா. முருகன்',
  );

  static const getStarted = LocalizedText(
    en: 'Get Started',
    ta: 'தொடங்குங்கள்',
  );

  static const skip = LocalizedText(
    en: 'Skip for now',
    ta: 'தவிர்க்கவும்',
  );

  // 12. Home Banner & Transactions
  static const viewAll = LocalizedText(
    en: 'View all',
    ta: 'அனைத்தும் பார்',
  );

  static const allTransactionsTitle = LocalizedText(
    en: 'All Transactions',
    ta: 'அனைத்து பரிவர்த்தனைகள்',
  );

  static const bannerSlide1Title = LocalizedText(
    en: 'Just speak, StockMind does the rest',
    ta: 'பேசுங்கள், மீதியை StockMind பார்த்துக் கொள்ளும்',
  );

  static const bannerSlide1Sub = LocalizedText(
    en: 'Say: 10 sugar sold',
    ta: 'உதாரணம்: 10 சர்க்கரை விற்பனை',
  );

  static const bannerSlide1Btn = LocalizedText(
    en: 'Try voice',
    ta: 'குரல் முயற்சி',
  );

  static LocalizedText bannerSlide2LowStock(int count) => LocalizedText(
    en: '$count products need restock',
    ta: '$count பொருட்களுக்கு மறுஆர்டர் தேவை',
  );

  static const bannerSlide2Stocked = LocalizedText(
    en: 'All shelves are stocked',
    ta: 'அனைத்து பொருட்களும் இருப்பு உள்ளன',
  );

  static const bannerSlide2Sub = LocalizedText(
    en: 'Manage orders and check inventory',
    ta: 'குறைந்த இருப்பை சரிபார்த்து ஆர்டர் போடுங்கள்',
  );

  static const bannerSlide2Btn = LocalizedText(
    en: 'Create order',
    ta: 'ஆர்டர் செய்க',
  );

  static const bannerSlide3Title = LocalizedText(
    en: 'Your daily report is ready',
    ta: 'இன்றைய அறிக்கை தயாராக உள்ளது',
  );

  static LocalizedText bannerSlide3Sub(String profit) => LocalizedText(
    en: "Today's profit: $profit",
    ta: 'இன்றைய லாபம்: $profit',
  );

  static const bannerSlide3Btn = LocalizedText(
    en: 'View report',
    ta: 'அறிக்கை பார்',
  );

  static LocalizedText stockRemaining(String stock) => LocalizedText(
    en: '$stock left',
    ta: '$stock மீதம்',
  );

  static LocalizedText saleDetailsTitle(int id) => LocalizedText(
    en: 'Sale #$id Details',
    ta: 'விற்பனை #$id விவரங்கள்',
  );

  static const sourceLabel = LocalizedText(
    en: 'Source',
    ta: 'பதிவு முறை',
  );

  static const sourceVoice = LocalizedText(
    en: 'Voice',
    ta: 'குரல்',
  );

  static const sourceManual = LocalizedText(
    en: 'Manual',
    ta: 'கைமுறை',
  );

  static const itemsLabel = LocalizedText(
    en: 'Items',
    ta: 'பொருட்கள்',
  );

  static const noMoreTransactions = LocalizedText(
    en: 'All transactions loaded',
    ta: 'அனைத்து பரிவர்த்தனைகளும் ஏற்றப்பட்டன',
  );

  static const viewAllShort = LocalizedText(
    en: 'View all',
    ta: 'அனைத்தும்',
  );

  static const salePrefix = LocalizedText(
    en: 'Sale #',
    ta: 'விற்பனை #',
  );

  static const draftPrefix = LocalizedText(
    en: 'Draft #',
    ta: 'வரைவு #',
  );

  static const estTotal = LocalizedText(
    en: 'Est. Total',
    ta: 'உத்தேச மொத்தம்',
  );

  static const grossMarginUnit = LocalizedText(
    en: 'Gross Margin / Unit',
    ta: 'லாப வரம்பு / அளவு',
  );

  static const daysSuffix = LocalizedText(
    en: 'days',
    ta: 'நாட்கள்',
  );

  static const daySuffix = LocalizedText(
    en: 'day',
    ta: 'நாள்',
  );

  static const healthyStock = LocalizedText(
    en: 'Healthy Stock',
    ta: 'சீரான இருப்பு',
  );

  static LocalizedText expiringInDays(int days) => LocalizedText(
    en: 'Expiring in $days days',
    ta: '$days நாட்களில் காலாவதியாகிறது',
  );

  static const latest = LocalizedText(
    en: 'Latest',
    ta: 'சமீபத்திய',
  );

  static LocalizedText purchaseDraftTitle(int id) => LocalizedText(
    en: 'Purchase Draft #$id',
    ta: 'கொள்முதல் வரைவு #$id',
  );

  static LocalizedText draftCreatedNotification(int id) => LocalizedText(
    en: 'Draft #$id created with reorder suggestions!',
    ta: 'மறுஆர்டர் பரிந்துரைகளுடன் வரைவு #$id உருவாக்கப்பட்டது!',
  );

  static const orderApprovedHint = LocalizedText(
    en: 'Order is approved. When items physically arrive, tap "Mark Received" below.',
    ta: 'ஆர்டர் உறுதிசெய்யப்பட்டது. பொருட்கள் வந்தவுடன் கீழே "வரவு வைக்கப்பட்டது" என்பதை தட்டவும்.',
  );

  static const stockArrivedSimulation = LocalizedText(
    en: 'Stock arriving simulation complete: all items added to inventory stock.',
    ta: 'சரக்கு வரவு வைக்கப்பட்டது: அனைத்து பொருட்களும் ஸ்டாக்கில் சேர்க்கப்பட்டன.',
  );

  static const noStockMovements = LocalizedText(
    en: 'No stock movements recorded yet for this product.',
    ta: 'இந்த பொருளுக்கு ஸ்டாக் இயக்க வரலாறு எதுவும் இல்லை.',
  );

  // 13. Profile Screen
  static const profileTitle = LocalizedText(
    en: 'Profile',
    ta: 'சுயவிவரம்',
  );

  static const editProfile = LocalizedText(
    en: 'Edit Profile',
    ta: 'சுயவிவரத்தை திருத்து',
  );

  static const phoneLabel = LocalizedText(
    en: 'Phone Number',
    ta: 'தொலைபேசி எண்',
  );

  static const phoneHint = LocalizedText(
    en: '10-digit mobile number',
    ta: '10 இலக்க மொபைல் எண்',
  );

  static const invalidPhone = LocalizedText(
    en: 'Enter a valid 10-digit number',
    ta: 'சரியான 10 இலக்க எண்ணை உள்ளிடவும்',
  );

  static const addressLabel = LocalizedText(
    en: 'Shop Address',
    ta: 'கடை முகவரி',
  );

  static const addressHint = LocalizedText(
    en: 'Enter shop address',
    ta: 'கடை முகவரியை உள்ளிடவும்',
  );

  static const shopTypeLabel = LocalizedText(
    en: 'Shop Type',
    ta: 'கடை வகை',
  );

  static const shopTypeGrocery = LocalizedText(
    en: 'Grocery',
    ta: 'மளிகை',
  );

  static const shopTypeProvision = LocalizedText(
    en: 'Provision store',
    ta: 'பல்பொருள் அங்காடி',
  );

  static const shopTypeBakery = LocalizedText(
    en: 'Bakery',
    ta: 'பேக்கரி',
  );

  static const shopTypeOther = LocalizedText(
    en: 'Other',
    ta: 'மற்றவை',
  );

  static const shopAtAGlance = LocalizedText(
    en: 'Shop at a glance',
    ta: 'கடையின் சுருக்கம்',
  );

  static const allDataStaysOnPhone = LocalizedText(
    en: 'All data stays on this phone',
    ta: 'எல்லா தரவும் உங்கள் போனிலேயே இருக்கும்',
  );

  static const todayBills = LocalizedText(
    en: "Today's Bills",
    ta: 'இன்றைய பில்கள்',
  );

  static const preferences = LocalizedText(
    en: 'Preferences',
    ta: 'விருப்பத்தேர்வுகள்',
  );

  static const aboutStockMind = LocalizedText(
    en: 'About StockMind',
    ta: 'StockMind பற்றி',
  );

  // 14. Redesign D2 Home Screen
  static const greetingSubtitle = LocalizedText(
    en: 'Welcome back,',
    ta: 'வணக்கம்,',
  );

  static LocalizedText trendVsYesterday(String change) => LocalizedText(
    en: '$change vs yesterday',
    ta: 'நேற்றை விட $change',
  );

  static const todaysOverview = LocalizedText(
    en: "Today's overview",
    ta: 'இன்றைய சுருக்கம்',
  );

  static const quickAccess = LocalizedText(
    en: 'Quick Access',
    ta: 'விரைவு அணுகல்',
  );

  static const addStockVoice = LocalizedText(
    en: 'Add stock',
    ta: 'சரக்கு சேர்',
  );

  static const restockOrders = LocalizedText(
    en: 'Restock',
    ta: 'மறுஆர்டர்',
  );

  static const talkToStockMind = LocalizedText(
    en: 'Talk to StockMind',
    ta: 'StockMind-இடம் பேசுங்கள்',
  );

  static const talkHint = LocalizedText(
    en: 'Say: 10 sugar sold',
    ta: 'கூறுங்கள்: 10 சர்க்கரை விற்றது',
  );

  static const startTalking = LocalizedText(
    en: 'Start talking',
    ta: 'பேசத் தொடங்கு',
  );

  static const allStockedUp = LocalizedText(
    en: 'All shelves are well stocked!',
    ta: 'அனைத்து பொருட்களும் போதிய அளவில் உள்ளன!',
  );
}

/// Helper class wrapping [UiStrings] for a specific active [AppLanguage].
class UiStringsResolver {
  final AppLanguage language;

  const UiStringsResolver(this.language);

  // 1. Navigation
  String get navHome => UiStrings.navHome.forLanguage(language);
  String get navInventory => UiStrings.navInventory.forLanguage(language);
  String get navAssistant => UiStrings.navAssistant.forLanguage(language);
  String get navInsights => UiStrings.navInsights.forLanguage(language);
  String get navOrders => UiStrings.navOrders.forLanguage(language);

  // 2. Home
  String get offlineStore => UiStrings.offlineStore.forLanguage(language);
  String get newBillButton => UiStrings.newBillButton.forLanguage(language);
  String get keyMetrics => UiStrings.keyMetrics.forLanguage(language);
  String get recentTransactions =>
      UiStrings.recentTransactions.forLanguage(language);
  String get salesTrend7Days => UiStrings.salesTrend7Days.forLanguage(language);
  String get noTransactionsYet =>
      UiStrings.noTransactionsYet.forLanguage(language);
  String get statTodaySales => UiStrings.statTodaySales.forLanguage(language);
  String get statEstimatedProfit =>
      UiStrings.statEstimatedProfit.forLanguage(language);
  String get statLowStockAlerts =>
      UiStrings.statLowStockAlerts.forLanguage(language);
  String get statActiveProducts =>
      UiStrings.statActiveProducts.forLanguage(language);
  String get askStockMind => UiStrings.askStockMind.forLanguage(language);
  String ownerGreeting(String name) =>
      UiStrings.ownerGreeting(name).forLanguage(language);
  String get dailyStorePulse => UiStrings.dailyStorePulse.forLanguage(language);
  String get totalRevenue => UiStrings.totalRevenue.forLanguage(language);
  String get vsYesterday => UiStrings.vsYesterday.forLanguage(language);
  String get thirtyDayRecorded =>
      UiStrings.thirtyDayRecorded.forLanguage(language);
  String get afterCostExpenses =>
      UiStrings.afterCostExpenses.forLanguage(language);
  String get totalProducts => UiStrings.totalProducts.forLanguage(language);
  String get activeInventory => UiStrings.activeInventory.forLanguage(language);
  String get lowStockProducts =>
      UiStrings.lowStockProducts.forLanguage(language);
  String get requiresRestocking =>
      UiStrings.requiresRestocking.forLanguage(language);
  String get allHealthyStock => UiStrings.allHealthyStock.forLanguage(language);
  String get needRestock => UiStrings.needRestock.forLanguage(language);
  String get allHealthy => UiStrings.allHealthy.forLanguage(language);
  String get loadingDashboard =>
      UiStrings.loadingDashboard.forLanguage(language);
  String get failedToLoadDashboard =>
      UiStrings.failedToLoadDashboard.forLanguage(language);

  // 3. Inventory
  String get inventoryTitle => UiStrings.inventoryTitle.forLanguage(language);
  String get searchProductHint =>
      UiStrings.searchProductHint.forLanguage(language);
  String get addProduct => UiStrings.addProduct.forLanguage(language);
  String get editProduct => UiStrings.editProduct.forLanguage(language);
  String get productName => UiStrings.productName.forLanguage(language);
  String get productNameHint => UiStrings.productNameHint.forLanguage(language);
  String get category => UiStrings.category.forLanguage(language);
  String get unit => UiStrings.unit.forLanguage(language);
  String get costPrice => UiStrings.costPrice.forLanguage(language);
  String get sellingPrice => UiStrings.sellingPrice.forLanguage(language);
  String get currentStock => UiStrings.currentStock.forLanguage(language);
  String get safetyStock => UiStrings.safetyStock.forLanguage(language);
  String get adjustStock => UiStrings.adjustStock.forLanguage(language);
  String get addStock => UiStrings.addStock.forLanguage(language);
  String get reduceStock => UiStrings.reduceStock.forLanguage(language);
  String get saveProduct => UiStrings.saveProduct.forLanguage(language);
  String get deleteProduct => UiStrings.deleteProduct.forLanguage(language);
  String get deleteConfirm => UiStrings.deleteConfirm.forLanguage(language);
  String get allFilter => UiStrings.allFilter.forLanguage(language);
  String get lowStockFilter => UiStrings.lowStockFilter.forLanguage(language);
  String get expiringFilter => UiStrings.expiringFilter.forLanguage(language);
  String get noProductsFound => UiStrings.noProductsFound.forLanguage(language);
  String get sellingBelowCostWarning =>
      UiStrings.sellingBelowCostWarning.forLanguage(language);
  String get aliasesLabel => UiStrings.aliasesLabel.forLanguage(language);
  String get aliasesHelper => UiStrings.aliasesHelper.forLanguage(language);
  String get openingStock => UiStrings.openingStock.forLanguage(language);
  String get fieldRequired => UiStrings.fieldRequired.forLanguage(language);
  String get invalidNumber => UiStrings.invalidNumber.forLanguage(language);
  String get greaterThanZero => UiStrings.greaterThanZero.forLanguage(language);
  String get deliveryDaysLabel =>
      UiStrings.deliveryDaysLabel.forLanguage(language);
  String get expiryDate => UiStrings.expiryDate.forLanguage(language);
  String get selectExpiryDate =>
      UiStrings.selectExpiryDate.forLanguage(language);
  String get noExpiryDate => UiStrings.noExpiryDate.forLanguage(language);
  String get expiryDateOptional =>
      UiStrings.expiryDateOptional.forLanguage(language);
  String get none => UiStrings.none.forLanguage(language);
  String get grossMarginUnit => UiStrings.grossMarginUnit.forLanguage(language);
  String get daysSuffix => UiStrings.daysSuffix.forLanguage(language);
  String get daySuffix => UiStrings.daySuffix.forLanguage(language);
  String get healthyStock => UiStrings.healthyStock.forLanguage(language);
  String expiringInDays(int days) =>
      UiStrings.expiringInDays(days).forLanguage(language);
  String get noStockMovements =>
      UiStrings.noStockMovements.forLanguage(language);
  String get productNotFound => UiStrings.productNotFound.forLanguage(language);
  String get resetFilters => UiStrings.resetFilters.forLanguage(language);
  String get setCount => UiStrings.setCount.forLanguage(language);

  // 4. Billing
  String get billingTitle => UiStrings.billingTitle.forLanguage(language);
  String get searchOrVoiceHint =>
      UiStrings.searchOrVoiceHint.forLanguage(language);
  String get cart => UiStrings.cart.forLanguage(language);
  String get cartEmpty => UiStrings.cartEmpty.forLanguage(language);
  String get clearCart => UiStrings.clearCart.forLanguage(language);
  String get totalAmount => UiStrings.totalAmount.forLanguage(language);
  String itemsCount(int count) =>
      UiStrings.itemsCount(count).forLanguage(language);
  String get checkout => UiStrings.checkout.forLanguage(language);
  String get billSuccess => UiStrings.billSuccess.forLanguage(language);
  String get receiptTitle => UiStrings.receiptTitle.forLanguage(language);
  String billReadySpeech(int total) =>
      UiStrings.billReadySpeech(total).forLanguage(language);
  String get printOrShare => UiStrings.printOrShare.forLanguage(language);
  String get paymentMode => UiStrings.paymentMode.forLanguage(language);
  String get cash => UiStrings.cash.forLanguage(language);
  String get upi => UiStrings.upi.forLanguage(language);
  String get customDiscount => UiStrings.customDiscount.forLanguage(language);
  String get subtotal => UiStrings.subtotal.forLanguage(language);
  String get netTotal => UiStrings.netTotal.forLanguage(language);
  String get thankYouMessage => UiStrings.thankYouMessage.forLanguage(language);
  String get newSale => UiStrings.newSale.forLanguage(language);

  // 5. Insights
  String get insightsTitle => UiStrings.insightsTitle.forLanguage(language);
  String get insightsSubtitle =>
      UiStrings.insightsSubtitle.forLanguage(language);
  String get explainAll => UiStrings.explainAll.forLanguage(language);
  String get stopAudio => UiStrings.stopAudio.forLanguage(language);
  String get bestSellersCardTitle =>
      UiStrings.bestSellersCardTitle.forLanguage(language);
  String get bestSellersCardSubtitle =>
      UiStrings.bestSellersCardSubtitle.forLanguage(language);
  String get slowMoversCardTitle =>
      UiStrings.slowMoversCardTitle.forLanguage(language);
  String get slowMoversCardSubtitle =>
      UiStrings.slowMoversCardSubtitle.forLanguage(language);
  String get demandForecastCardTitle =>
      UiStrings.demandForecastCardTitle.forLanguage(language);
  String get demandForecastCardSubtitle =>
      UiStrings.demandForecastCardSubtitle.forLanguage(language);
  String get salesComparisonCardTitle =>
      UiStrings.salesComparisonCardTitle.forLanguage(language);
  String get salesComparisonCardSubtitle =>
      UiStrings.salesComparisonCardSubtitle.forLanguage(language);
  String get topSuggestionsCardTitle =>
      UiStrings.topSuggestionsCardTitle.forLanguage(language);
  String get topSuggestionsCardSubtitle =>
      UiStrings.topSuggestionsCardSubtitle.forLanguage(language);
  String get noSalesInPeriod => UiStrings.noSalesInPeriod.forLanguage(language);
  String get noForecastData => UiStrings.noForecastData.forLanguage(language);
  String get noSuggestionsAvailable =>
      UiStrings.noSuggestionsAvailable.forLanguage(language);
  String get days7 => UiStrings.days7.forLanguage(language);
  String get days30 => UiStrings.days30.forLanguage(language);
  String get noSalesThisWeek => UiStrings.noSalesThisWeek.forLanguage(language);
  String get dailyCollectionPulse =>
      UiStrings.dailyCollectionPulse.forLanguage(language);
  String get thisWeek => UiStrings.thisWeek.forLanguage(language);
  String get vsLastWeek => UiStrings.vsLastWeek.forLanguage(language);
  String get thisMonth => UiStrings.thisMonth.forLanguage(language);
  String get vsLastMonth => UiStrings.vsLastMonth.forLanguage(language);
  String get byUnits => UiStrings.byUnits.forLanguage(language);
  String get byRevenue => UiStrings.byRevenue.forLanguage(language);
  String get top5Products => UiStrings.top5Products.forLanguage(language);
  String get noSalesThisMonth =>
      UiStrings.noSalesThisMonth.forLanguage(language);
  String get expenseBreakdown =>
      UiStrings.expenseBreakdown.forLanguage(language);
  String get noExpensesThisMonth =>
      UiStrings.noExpensesThisMonth.forLanguage(language);
  String get profitTag => UiStrings.profitTag.forLanguage(language);
  String get lossTag => UiStrings.lossTag.forLanguage(language);
  String get total => UiStrings.total.forLanguage(language);
  String get avgPerDay => UiStrings.avgPerDay.forLanguage(language);

  // 6. Orders & Reports
  String get ordersTab => UiStrings.ordersTab.forLanguage(language);
  String get reportsTab => UiStrings.reportsTab.forLanguage(language);
  String get createPurchaseDraft =>
      UiStrings.createPurchaseDraft.forLanguage(language);
  String get draftStatusDraft =>
      UiStrings.draftStatusDraft.forLanguage(language);
  String get draftStatusApproved =>
      UiStrings.draftStatusApproved.forLanguage(language);
  String get draftStatusReceived =>
      UiStrings.draftStatusReceived.forLanguage(language);
  String get draftStatusDiscarded =>
      UiStrings.draftStatusDiscarded.forLanguage(language);
  String get markReceived => UiStrings.markReceived.forLanguage(language);
  String get approveDraft => UiStrings.approveDraft.forLanguage(language);
  String get discardDraft => UiStrings.discardDraft.forLanguage(language);
  String get reportsTabOrdersReports =>
      UiStrings.reportsTabOrdersReports.forLanguage(language);
  String get dateLabel => UiStrings.dateLabel.forLanguage(language);
  String get approveDraftTitle =>
      UiStrings.approveDraftTitle.forLanguage(language);
  String get approveDraftSuccess =>
      UiStrings.approveDraftSuccess.forLanguage(language);
  String get approve => UiStrings.approve.forLanguage(language);
  String get discardDraftTitle =>
      UiStrings.discardDraftTitle.forLanguage(language);
  String get discardDraftSuccess =>
      UiStrings.discardDraftSuccess.forLanguage(language);
  String get discard => UiStrings.discard.forLanguage(language);
  String get markOrderReceivedTitle =>
      UiStrings.markOrderReceivedTitle.forLanguage(language);
  String get markOrderReceivedSuccess =>
      UiStrings.markOrderReceivedSuccess.forLanguage(language);
  String get confirmReceived => UiStrings.confirmReceived.forLanguage(language);
  String get draftNotFound => UiStrings.draftNotFound.forLanguage(language);
  String get approveDraftButton =>
      UiStrings.approveDraftButton.forLanguage(language);
  String get markReceivedSimulate =>
      UiStrings.markReceivedSimulate.forLanguage(language);
  String get noOrdersFound => UiStrings.noOrdersFound.forLanguage(language);
  String get dailyReport => UiStrings.dailyReport.forLanguage(language);
  String get monthlyReport => UiStrings.monthlyReport.forLanguage(language);
  String get today => UiStrings.today.forLanguage(language);
  String get yesterday => UiStrings.yesterday.forLanguage(language);
  String get readAloud => UiStrings.readAloud.forLanguage(language);
  String get stopReadAloud => UiStrings.stopReadAloud.forLanguage(language);
  String get revenue => UiStrings.revenue.forLanguage(language);
  String get cogs => UiStrings.cogs.forLanguage(language);
  String get expenses => UiStrings.expenses.forLanguage(language);
  String get netProfit => UiStrings.netProfit.forLanguage(language);
  String billsCount(int count) =>
      UiStrings.billsCount(count).forLanguage(language);
  String productsSold(int count) =>
      UiStrings.productsSold(count).forLanguage(language);
  String get addExpense => UiStrings.addExpense.forLanguage(language);
  String get expenseCategory => UiStrings.expenseCategory.forLanguage(language);
  String get expenseAmount => UiStrings.expenseAmount.forLanguage(language);
  String get expenseNote => UiStrings.expenseNote.forLanguage(language);
  String get deleteExpenseConfirm =>
      UiStrings.deleteExpenseConfirm.forLanguage(language);
  String get categoryRent => UiStrings.categoryRent.forLanguage(language);
  String get categoryElectricity =>
      UiStrings.categoryElectricity.forLanguage(language);
  String get categoryTransport =>
      UiStrings.categoryTransport.forLanguage(language);
  String get categoryWages => UiStrings.categoryWages.forLanguage(language);
  String get categoryOther => UiStrings.categoryOther.forLanguage(language);

  // 7. Status Chips
  String get statusInStock => UiStrings.statusInStock.forLanguage(language);
  String get statusLowStock => UiStrings.statusLowStock.forLanguage(language);
  String get statusOutOfStock =>
      UiStrings.statusOutOfStock.forLanguage(language);
  String get statusExpired => UiStrings.statusExpired.forLanguage(language);
  String statusExpiringInDays(int days) =>
      UiStrings.statusExpiringInDays(days).forLanguage(language);

  // 8. Assistant
  String get assistantTitle => UiStrings.assistantTitle.forLanguage(language);
  String get assistantEmptyHint =>
      UiStrings.assistantEmptyHint.forLanguage(language);
  String get onboardingCmd1 => UiStrings.onboardingCmd1.forLanguage(language);
  String get onboardingCmd2 => UiStrings.onboardingCmd2.forLanguage(language);
  String get onboardingCmd3 => UiStrings.onboardingCmd3.forLanguage(language);
  String get onboardingCmd4 => UiStrings.onboardingCmd4.forLanguage(language);
  String get typeMessageHint => UiStrings.typeMessageHint.forLanguage(language);
  String get sendButton => UiStrings.sendButton.forLanguage(language);
  String get clearChat => UiStrings.clearChat.forLanguage(language);
  String greetingAssistant(String name) =>
      UiStrings.greetingAssistant(name).forLanguage(language);
  String get howCanIHelp => UiStrings.howCanIHelp.forLanguage(language);
  String get askAnythingHint => UiStrings.askAnythingHint.forLanguage(language);
  String get salesTodayCommand =>
      UiStrings.salesTodayCommand.forLanguage(language);
  String get lowStockCommand => UiStrings.lowStockCommand.forLanguage(language);
  String get whatToOrderCommand =>
      UiStrings.whatToOrderCommand.forLanguage(language);
  String get createBillCommand =>
      UiStrings.createBillCommand.forLanguage(language);
  String get listeningNow => UiStrings.listeningNow.forLanguage(language);
  String get tapToStop => UiStrings.tapToStop.forLanguage(language);
  String get stopSpeaking => UiStrings.stopSpeaking.forLanguage(language);
  String get replayAnswer => UiStrings.replayAnswer.forLanguage(language);
  String get allowMic => UiStrings.allowMic.forLanguage(language);
  String get openSettings => UiStrings.openSettings.forLanguage(language);
  String get installTamilVoiceTitle =>
      UiStrings.installTamilVoiceTitle.forLanguage(language);
  String get installTamilVoiceDesc =>
      UiStrings.installTamilVoiceDesc.forLanguage(language);
  String get installTamilVoiceStep1 =>
      UiStrings.installTamilVoiceStep1.forLanguage(language);
  String get installTamilVoiceStep2 =>
      UiStrings.installTamilVoiceStep2.forLanguage(language);
  String get installTamilVoiceStep3 =>
      UiStrings.installTamilVoiceStep3.forLanguage(language);
  String get installTamilVoiceStep4 =>
      UiStrings.installTamilVoiceStep4.forLanguage(language);
  String get ttsVoiceTestTitle =>
      UiStrings.ttsVoiceTestTitle.forLanguage(language);
  String get ttsVoiceTestPrompt =>
      UiStrings.ttsVoiceTestPrompt.forLanguage(language);
  String get testEnglish => UiStrings.testEnglish.forLanguage(language);
  String get testTamil => UiStrings.testTamil.forLanguage(language);
  String get testTanglish => UiStrings.testTanglish.forLanguage(language);
  String get voiceTest => UiStrings.voiceTest.forLanguage(language);
  String get missingTamilVoiceTitle =>
      UiStrings.missingTamilVoiceTitle.forLanguage(language);
  String get installVoiceAction =>
      UiStrings.installVoiceAction.forLanguage(language);

  // 9. Settings
  String get settingsTitle => UiStrings.settingsTitle.forLanguage(language);
  String get shopProfileSection =>
      UiStrings.shopProfileSection.forLanguage(language);
  String get shopNameLabel => UiStrings.shopNameLabel.forLanguage(language);
  String get ownerNameLabel => UiStrings.ownerNameLabel.forLanguage(language);
  String get languageSection => UiStrings.languageSection.forLanguage(language);
  String get languageDescription =>
      UiStrings.languageDescription.forLanguage(language);
  String get appearanceSection =>
      UiStrings.appearanceSection.forLanguage(language);
  String get themeLight => UiStrings.themeLight.forLanguage(language);
  String get themeDark => UiStrings.themeDark.forLanguage(language);
  String get themeSystem => UiStrings.themeSystem.forLanguage(language);
  String get voiceSection => UiStrings.voiceSection.forLanguage(language);
  String get muteVoice => UiStrings.muteVoice.forLanguage(language);
  String get muteVoiceDesc => UiStrings.muteVoiceDesc.forLanguage(language);
  String get autoListen => UiStrings.autoListen.forLanguage(language);
  String get autoListenDesc => UiStrings.autoListenDesc.forLanguage(language);
  String get speechSpeed => UiStrings.speechSpeed.forLanguage(language);
  String get speechSpeedSlow => UiStrings.speechSpeedSlow.forLanguage(language);
  String get speechSpeedNormal =>
      UiStrings.speechSpeedNormal.forLanguage(language);
  String get speechSpeedFast => UiStrings.speechSpeedFast.forLanguage(language);
  String get tamilVoiceStatus =>
      UiStrings.tamilVoiceStatus.forLanguage(language);
  String get voiceInstalled => UiStrings.voiceInstalled.forLanguage(language);
  String get voiceMissing => UiStrings.voiceMissing.forLanguage(language);
  String get openTtsSettings => UiStrings.openTtsSettings.forLanguage(language);
  String get aiSection => UiStrings.aiSection.forLanguage(language);
  String get aiStatusEnabled => UiStrings.aiStatusEnabled.forLanguage(language);
  String get aiStatusDisabled =>
      UiStrings.aiStatusDisabled.forLanguage(language);
  String get aiSettingsLink => UiStrings.aiSettingsLink.forLanguage(language);
  String get dataSection => UiStrings.dataSection.forLanguage(language);
  String get resetDemoData => UiStrings.resetDemoData.forLanguage(language);
  String get resetDemoConfirm =>
      UiStrings.resetDemoConfirm.forLanguage(language);
  String get reloadTodaySales =>
      UiStrings.reloadTodaySales.forLanguage(language);
  String get aboutSection => UiStrings.aboutSection.forLanguage(language);
  String get appVersion => UiStrings.appVersion.forLanguage(language);
  String get offlineNote => UiStrings.offlineNote.forLanguage(language);
  String get privacyNote => UiStrings.privacyNote.forLanguage(language);
  String get themeLightDesc => UiStrings.themeLightDesc.forLanguage(language);
  String get themeDarkDesc => UiStrings.themeDarkDesc.forLanguage(language);
  String get themeSystemDesc => UiStrings.themeSystemDesc.forLanguage(language);
  String get voiceTestDesc => UiStrings.voiceTestDesc.forLanguage(language);
  String get resetDemoDesc => UiStrings.resetDemoDesc.forLanguage(language);
  String get reloadTodayDesc => UiStrings.reloadTodayDesc.forLanguage(language);
  String get demoSubtitle => UiStrings.demoSubtitle.forLanguage(language);
  String get offlineSafeDesc => UiStrings.offlineSafeDesc.forLanguage(language);
  String get privacySafeDesc => UiStrings.privacySafeDesc.forLanguage(language);
  String get resetDemoSuccess =>
      UiStrings.resetDemoSuccess.forLanguage(language);
  String get reloadTodaySuccess =>
      UiStrings.reloadTodaySuccess.forLanguage(language);

  // 10. Common
  String get confirm => UiStrings.confirm.forLanguage(language);
  String get cancel => UiStrings.cancel.forLanguage(language);
  String get save => UiStrings.save.forLanguage(language);
  String get delete => UiStrings.delete.forLanguage(language);
  String get close => UiStrings.close.forLanguage(language);
  String get retry => UiStrings.retry.forLanguage(language);
  String get loading => UiStrings.loading.forLanguage(language);
  String get errorGeneric => UiStrings.errorGeneric.forLanguage(language);
  String get success => UiStrings.success.forLanguage(language);

  // 11. Splash & Onboarding
  String get splashTagline => UiStrings.splashTagline.forLanguage(language);
  String get welcomeTitle => UiStrings.welcomeTitle.forLanguage(language);
  String get welcomeSubtitle => UiStrings.welcomeSubtitle.forLanguage(language);
  String get selectLanguage => UiStrings.selectLanguage.forLanguage(language);
  String get setupStoreProfile =>
      UiStrings.setupStoreProfile.forLanguage(language);
  String get shopNameHint => UiStrings.shopNameHint.forLanguage(language);
  String get ownerNameHint => UiStrings.ownerNameHint.forLanguage(language);
  String get getStarted => UiStrings.getStarted.forLanguage(language);
  String get skip => UiStrings.skip.forLanguage(language);

  // 12. Home Banner & Transactions
  String get viewAll => UiStrings.viewAll.forLanguage(language);
  String get allTransactionsTitle =>
      UiStrings.allTransactionsTitle.forLanguage(language);
  String get bannerSlide1Title =>
      UiStrings.bannerSlide1Title.forLanguage(language);
  String get bannerSlide1Sub => UiStrings.bannerSlide1Sub.forLanguage(language);
  String get bannerSlide1Btn => UiStrings.bannerSlide1Btn.forLanguage(language);
  String bannerSlide2LowStock(int count) =>
      UiStrings.bannerSlide2LowStock(count).forLanguage(language);
  String get bannerSlide2Stocked =>
      UiStrings.bannerSlide2Stocked.forLanguage(language);
  String get bannerSlide2Sub => UiStrings.bannerSlide2Sub.forLanguage(language);
  String get bannerSlide2Btn => UiStrings.bannerSlide2Btn.forLanguage(language);
  String get bannerSlide3Title =>
      UiStrings.bannerSlide3Title.forLanguage(language);
  String bannerSlide3Sub(String profit) =>
      UiStrings.bannerSlide3Sub(profit).forLanguage(language);
  String get bannerSlide3Btn => UiStrings.bannerSlide3Btn.forLanguage(language);
  String saleDetailsTitle(int id) =>
      UiStrings.saleDetailsTitle(id).forLanguage(language);
  String get sourceLabel => UiStrings.sourceLabel.forLanguage(language);
  String get sourceVoice => UiStrings.sourceVoice.forLanguage(language);
  String get sourceManual => UiStrings.sourceManual.forLanguage(language);
  String get itemsLabel => UiStrings.itemsLabel.forLanguage(language);
  String get noMoreTransactions =>
      UiStrings.noMoreTransactions.forLanguage(language);
  String get viewAllShort => UiStrings.viewAllShort.forLanguage(language);
  String get salePrefix => UiStrings.salePrefix.forLanguage(language);
  String get draftPrefix => UiStrings.draftPrefix.forLanguage(language);
  String get estTotal => UiStrings.estTotal.forLanguage(language);
  String get latest => UiStrings.latest.forLanguage(language);
  String purchaseDraftTitle(int id) =>
      UiStrings.purchaseDraftTitle(id).forLanguage(language);
  String draftCreatedNotification(int id) =>
      UiStrings.draftCreatedNotification(id).forLanguage(language);
  String get orderApprovedHint =>
      UiStrings.orderApprovedHint.forLanguage(language);
  String get stockArrivedSimulation =>
      UiStrings.stockArrivedSimulation.forLanguage(language);

  // 13. Profile Screen
  String get profileTitle => UiStrings.profileTitle.forLanguage(language);
  String get editProfile => UiStrings.editProfile.forLanguage(language);
  String get phoneLabel => UiStrings.phoneLabel.forLanguage(language);
  String get phoneHint => UiStrings.phoneHint.forLanguage(language);
  String get invalidPhone => UiStrings.invalidPhone.forLanguage(language);
  String get addressLabel => UiStrings.addressLabel.forLanguage(language);
  String get addressHint => UiStrings.addressHint.forLanguage(language);
  String get shopTypeLabel => UiStrings.shopTypeLabel.forLanguage(language);
  String get shopTypeGrocery => UiStrings.shopTypeGrocery.forLanguage(language);
  String get shopTypeProvision =>
      UiStrings.shopTypeProvision.forLanguage(language);
  String get shopTypeBakery => UiStrings.shopTypeBakery.forLanguage(language);
  String get shopTypeOther => UiStrings.shopTypeOther.forLanguage(language);
  String get shopAtAGlance => UiStrings.shopAtAGlance.forLanguage(language);
  String get allDataStaysOnPhone =>
      UiStrings.allDataStaysOnPhone.forLanguage(language);
  String get todayBills => UiStrings.todayBills.forLanguage(language);
  String get preferences => UiStrings.preferences.forLanguage(language);
  String get aboutStockMind => UiStrings.aboutStockMind.forLanguage(language);

  // 14. Redesign D2 Home Screen
  String get greetingSubtitle =>
      UiStrings.greetingSubtitle.forLanguage(language);
  String trendVsYesterday(String change) =>
      UiStrings.trendVsYesterday(change).forLanguage(language);
  String get todaysOverview => UiStrings.todaysOverview.forLanguage(language);
  String get quickAccess => UiStrings.quickAccess.forLanguage(language);
  String get addStockVoice => UiStrings.addStockVoice.forLanguage(language);
  String get restockOrders => UiStrings.restockOrders.forLanguage(language);
  String get talkToStockMind => UiStrings.talkToStockMind.forLanguage(language);
  String get talkHint => UiStrings.talkHint.forLanguage(language);
  String get startTalking => UiStrings.startTalking.forLanguage(language);
  String get allStockedUp => UiStrings.allStockedUp.forLanguage(language);
  String get bestSellerLabel => UiStrings.bestSellerLabel.forLanguage(language);
  String get avgPerDayLabel => UiStrings.avgPerDayLabel.forLanguage(language);
  String get growthLabel => UiStrings.growthLabel.forLanguage(language);
  String get salesByCategoryTitle =>
      UiStrings.salesByCategoryTitle.forLanguage(language);
  String totalSalesPeriod(int days) =>
      UiStrings.totalSalesPeriod(days).forLanguage(language);
  String get generateFromLowStock =>
      UiStrings.generateFromLowStock.forLanguage(language);
  String get noProductsNeedOrdering =>
      UiStrings.noProductsNeedOrdering.forLanguage(language);
  String orderNumberTitle(int id) =>
      UiStrings.orderNumberTitle(id).forLanguage(language);
  String get filterAll => UiStrings.filterAll.forLanguage(language);
  String get breakdownTitle => UiStrings.breakdownTitle.forLanguage(language);
  String get profitWord => UiStrings.profitWord.forLanguage(language);
  String get lossWord => UiStrings.lossWord.forLanguage(language);
  String get removeItemConfirmTitle =>
      UiStrings.removeItemConfirmTitle.forLanguage(language);
  String get removeItemConfirmMessage =>
      UiStrings.removeItemConfirmMessage.forLanguage(language);
  String get reviewBill => UiStrings.reviewBill.forLanguage(language);
  String get confirmBill => UiStrings.confirmBill.forLanguage(language);
  String get searchProductOrName =>
      UiStrings.searchProductOrName.forLanguage(language);
  String get noProductsMatch => UiStrings.noProductsMatch.forLanguage(language);
  String get billReady => UiStrings.billReady.forLanguage(language);
  String get updatedStock => UiStrings.updatedStock.forLanguage(language);
  String get backToHome => UiStrings.backToHome.forLanguage(language);
  String onlyStockLeft(String product, int stock, String unit) =>
      UiStrings.onlyStockLeft(product, stock, unit).forLanguage(language);
  String stockRemaining(String stock) =>
      UiStrings.stockRemaining(stock).forLanguage(language);

  String formatPaymentMode(String mode) {
    if (mode.trim().toLowerCase() == 'cash') {
      return UiStrings.cash.forLanguage(language);
    }
    return 'UPI';
  }

  String formatSource(String source) {
    if (source.trim().toLowerCase() == 'voice') {
      return UiStrings.sourceVoice.forLanguage(language);
    }
    return UiStrings.sourceManual.forLanguage(language);
  }
}

/// InheritedWidget providing reactive [UiStringsResolver] across the widget tree.
class AppLocalizationScope extends InheritedWidget {
  final AppLanguage language;
  final UiStringsResolver strings;

  AppLocalizationScope({
    super.key,
    required this.language,
    required super.child,
  }) : strings = UiStringsResolver(language);

  static UiStringsResolver of(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppLocalizationScope>();
    return scope?.strings ?? const UiStringsResolver(AppLanguage.english);
  }

  static AppLanguage languageOf(BuildContext context) {
    final scope = context
        .dependOnInheritedWidgetOfExactType<AppLocalizationScope>();
    return scope?.language ?? AppLanguage.english;
  }

  @override
  bool updateShouldNotify(AppLocalizationScope oldWidget) =>
      language != oldWidget.language;
}

/// Extension granting any widget access to [UiStringsResolver] via `context.l10n`
/// and [AppLanguage] via `context.appLanguage`.
extension AppLocalizationExtension on BuildContext {
  UiStringsResolver get l10n => AppLocalizationScope.of(this);
  AppLanguage get appLanguage => AppLocalizationScope.languageOf(this);
}
