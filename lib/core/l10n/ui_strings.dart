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
    ta: 'ஹோம்',
    tanglish: 'Home',
  );

  static const navInventory = LocalizedText(
    en: 'Inventory',
    ta: 'சரக்கு',
    tanglish: 'Inventory',
  );

  static const navAssistant = LocalizedText(
    en: 'Assistant',
    ta: 'உதவியாளர்',
    tanglish: 'Assistant',
  );

  static const navInsights = LocalizedText(
    en: 'Insights',
    ta: 'அறிக்கைகள்',
    tanglish: 'Insights',
  );

  static const navOrders = LocalizedText(
    en: 'Orders',
    ta: 'ஆர்டர்கள்',
    tanglish: 'Orders',
  );

  // =========================================================================
  // 2. HOME SCREEN & HEADER
  // =========================================================================
  static const offlineStore = LocalizedText(
    en: 'Offline Store',
    ta: 'ஆஃப்லைன் கடை',
    tanglish: 'Offline Store',
  );

  static const newBillButton = LocalizedText(
    en: 'New Bill',
    ta: 'பில் போடு',
    tanglish: 'New Bill',
  );

  static const keyMetrics = LocalizedText(
    en: 'Key Metrics',
    ta: 'முக்கிய புள்ளிவிவரங்கள்',
    tanglish: 'Key Metrics',
  );

  static const recentTransactions = LocalizedText(
    en: 'Recent Transactions',
    ta: 'சமீபத்திய விற்பனைகள்',
    tanglish: 'Recent Transactions',
  );

  static const salesTrend7Days = LocalizedText(
    en: '7-Day Sales Trend',
    ta: '7 நாள் விற்பனை போக்கு',
    tanglish: '7-Day Sales Trend',
  );

  static const noTransactionsYet = LocalizedText(
    en: 'No transactions recorded yet today.',
    ta: 'இன்று விற்பனை எதுவும் இன்னும் பதிவாகவில்லை.',
    tanglish: 'Innaiku transactions edhuvum innum record aagala.',
  );

  static const statTodaySales = LocalizedText(
    en: "Today's Sales",
    ta: 'இன்றைய விற்பனை',
    tanglish: 'Innaiku Sales',
  );

  static const statEstimatedProfit = LocalizedText(
    en: 'Estimated Profit',
    ta: 'உத்தேச லாபம்',
    tanglish: 'Estimated Profit',
  );

  static const statLowStockAlerts = LocalizedText(
    en: 'Low Stock Alerts',
    ta: 'குறைந்த ஸ்டாக்',
    tanglish: 'Low Stock Alerts',
  );

  static const statActiveProducts = LocalizedText(
    en: 'Active Products',
    ta: 'மொத்த பொருட்கள்',
    tanglish: 'Active Products',
  );

  static const askStockMind = LocalizedText(
    en: 'Ask StockMind',
    ta: 'StockMind-டம் பேசுங்கள்',
    tanglish: 'StockMind-kitta Pesunga',
  );

  static LocalizedText ownerGreeting(String name) => LocalizedText(
    en: 'Vanakkam, $name',
    ta: 'வணக்கம், $name',
    tanglish: 'Vanakkam, $name',
  );

  static const dailyStorePulse = LocalizedText(
    en: 'Daily Store Pulse',
    ta: 'தினசரி கடை நிலவரம்',
    tanglish: 'Daily Store Pulse',
  );

  static const totalRevenue = LocalizedText(
    en: 'Total Revenue',
    ta: 'மொத்த விற்பனை',
    tanglish: 'Total Revenue',
  );

  static const vsYesterday = LocalizedText(
    en: 'vs yesterday',
    ta: 'நேற்றைய ஒப்பீடு',
    tanglish: 'vs yesterday',
  );

  static const thirtyDayRecorded = LocalizedText(
    en: '30-day recorded',
    ta: '30 நாள் பதிவு',
    tanglish: '30-day recorded',
  );

  static const afterCostExpenses = LocalizedText(
    en: 'After cost & expenses',
    ta: 'அடக்கவிலை மற்றும் செலவுகள் போக',
    tanglish: 'After cost & expenses',
  );

  static const totalProducts = LocalizedText(
    en: 'Total Products',
    ta: 'மொத்த பொருட்கள்',
    tanglish: 'Total Products',
  );

  static const activeInventory = LocalizedText(
    en: 'Active inventory',
    ta: 'இருப்பில் உள்ளவை',
    tanglish: 'Active inventory',
  );

  static const lowStockProducts = LocalizedText(
    en: 'Low-Stock Products',
    ta: 'குறைந்த ஸ்டாக் பொருட்கள்',
    tanglish: 'Low-Stock Products',
  );

  static const requiresRestocking = LocalizedText(
    en: 'Requires restocking (Stock <= Safety stock)',
    ta: 'மறுஆர்டர் தேவை (பாதுகாப்பு அளவுக்கு கீழ் உள்ளது)',
    tanglish: 'Restocking theva (Stock <= Safety stock)',
  );

  static const allHealthyStock = LocalizedText(
    en: 'All products have healthy stock',
    ta: 'எல்லா பொருட்களும் பாதுகாப்பான அளவில் உள்ளன',
    tanglish: 'Ella products-um safe stock-la irukku',
  );

  static const needRestock = LocalizedText(
    en: 'Need Restock',
    ta: 'ஆர்டர் தேவை',
    tanglish: 'Need Restock',
  );

  static const allHealthy = LocalizedText(
    en: 'All Healthy',
    ta: 'பாதுகாப்பானது',
    tanglish: 'All Healthy',
  );

  static const loadingDashboard = LocalizedText(
    en: 'Loading store dashboard...',
    ta: 'டாஷ்போர்டு ஏற்றப்படுகிறது...',
    tanglish: 'Dashboard load aagudhu...',
  );

  static const failedToLoadDashboard = LocalizedText(
    en: 'Failed to load dashboard',
    ta: 'டாஷ்போர்டை ஏற்ற முடியவில்லை',
    tanglish: 'Dashboard load aagala',
  );

  // =========================================================================
  // 3. INVENTORY SCREEN & DIALOGS
  // =========================================================================
  static const inventoryTitle = LocalizedText(
    en: 'Inventory',
    ta: 'சரக்கு இருப்பு',
    tanglish: 'Inventory',
  );

  static const searchProductHint = LocalizedText(
    en: 'Search products by name...',
    ta: 'பொருட்களை தேடவும்...',
    tanglish: 'Product name thedunga...',
  );

  static const addProduct = LocalizedText(
    en: 'Add Product',
    ta: 'பொருள் சேர்',
    tanglish: 'Product Add Pannu',
  );

  static const editProduct = LocalizedText(
    en: 'Edit Product',
    ta: 'பொருளை மாற்று',
    tanglish: 'Product Edit Pannu',
  );

  static const productName = LocalizedText(
    en: 'Product Name',
    ta: 'பொருளின் பெயர்',
    tanglish: 'Product Name',
  );

  static const productNameHint = LocalizedText(
    en: 'e.g. White Sugar',
    ta: 'எ.கா. வெள்ளை சர்க்கரை',
    tanglish: 'e.g. White Sugar',
  );

  static const category = LocalizedText(
    en: 'Category',
    ta: 'பிரிவு',
    tanglish: 'Category',
  );

  static const unit = LocalizedText(en: 'Unit', ta: 'அளவீடு', tanglish: 'Unit');

  static const costPrice = LocalizedText(
    en: 'Cost Price (₹)',
    ta: 'கொள்முதல் விலை (₹)',
    tanglish: 'Cost Price (₹)',
  );

  static const sellingPrice = LocalizedText(
    en: 'Selling Price (₹)',
    ta: 'விற்பனை விலை (₹)',
    tanglish: 'Selling Price (₹)',
  );

  static const currentStock = LocalizedText(
    en: 'Current Stock',
    ta: 'தற்போதைய ஸ்டாக்',
    tanglish: 'Current Stock',
  );

  static const safetyStock = LocalizedText(
    en: 'Safety Stock',
    ta: 'பாதுகாப்பு ஸ்டாக்',
    tanglish: 'Safety Stock',
  );

  static const adjustStock = LocalizedText(
    en: 'Adjust Stock',
    ta: 'ஸ்டாக் மாற்று',
    tanglish: 'Stock Adjust Pannu',
  );

  static const addStock = LocalizedText(
    en: 'Add Stock',
    ta: 'ஸ்டாக் சேர்',
    tanglish: 'Stock Add Pannu',
  );

  static const reduceStock = LocalizedText(
    en: 'Reduce Stock',
    ta: 'ஸ்டாக் குறை',
    tanglish: 'Stock Koraikavum',
  );

  static const saveProduct = LocalizedText(
    en: 'Save Product',
    ta: 'பொருளை சேமி',
    tanglish: 'Product Save Pannu',
  );

  static const deleteProduct = LocalizedText(
    en: 'Delete Product',
    ta: 'பொருளை நீக்கு',
    tanglish: 'Product Delete Pannu',
  );

  static const deleteConfirm = LocalizedText(
    en: 'Are you sure you want to delete this product?',
    ta: 'இந்த பொருளை நீக்க விரும்புகிறீர்களா?',
    tanglish: 'Indha product-ah delete panna poringala?',
  );

  static const allFilter = LocalizedText(
    en: 'All',
    ta: 'அனைத்தும்',
    tanglish: 'All',
  );

  static const lowStockFilter = LocalizedText(
    en: 'Low Stock',
    ta: 'குறைந்த ஸ்டாக்',
    tanglish: 'Low Stock',
  );

  static const expiringFilter = LocalizedText(
    en: 'Expiring Soon',
    ta: 'காலாவதியாகிறது',
    tanglish: 'Expiring Soon',
  );

  static const noProductsFound = LocalizedText(
    en: 'No products found.',
    ta: 'பொருட்கள் எதுவும் கிடைக்கவில்லை.',
    tanglish: 'Products edhuvum kidaikala.',
  );

  static const sellingBelowCostWarning = LocalizedText(
    en: 'Selling price is below cost price! You will incur a loss.',
    ta: 'விற்பனை விலை அடக்கவிலையை விட குறைவாக உள்ளது! நஷ்டம் ஏற்படும்.',
    tanglish: 'Selling price cost price-ku kammiya irukku! Loss aagum.',
  );

  static const aliasesLabel = LocalizedText(
    en: 'Tamil / Tanglish Aliases',
    ta: 'தமிழ் / மாற்று பெயர்கள்',
    tanglish: 'Tamil / Tanglish Aliases',
  );

  static const fieldRequired = LocalizedText(
    en: 'This field is required',
    ta: 'இதை நிரப்பவும்',
    tanglish: 'Idhu kandippa theva',
  );

  static const invalidNumber = LocalizedText(
    en: 'Please enter a valid number',
    ta: 'சரியான எண்ணை உள்ளிடவும்',
    tanglish: 'Correct-ana number enter pannunga',
  );

  static const greaterThanZero = LocalizedText(
    en: 'Must be greater than 0',
    ta: '0-ஐ விட அதிகமாக இருக்க வேண்டும்',
    tanglish: '0-ku mela irukkanum',
  );

  static const deliveryDaysLabel = LocalizedText(
    en: 'Supplier Delivery (Days)',
    ta: 'டெலிவரி ஆகும் நாட்கள்',
    tanglish: 'Supplier Delivery Days',
  );

  static const selectExpiryDate = LocalizedText(
    en: 'Select Expiry Date',
    ta: 'காலாவதி தேதியை தேர்ந்தெடுக்கவும்',
    tanglish: 'Expiry Date select pannunga',
  );

  static const noExpiryDate = LocalizedText(
    en: 'No Expiry Date (Optional)',
    ta: 'காலாவதி தேதி இல்லை (விருப்பம்)',
    tanglish: 'No Expiry Date (Optional)',
  );

  static const productNotFound = LocalizedText(
    en: 'Product not found or deleted.',
    ta: 'பொருள் கிடைக்கவில்லை அல்லது நீக்கப்பட்டது.',
    tanglish: 'Product kedaikala or delete aayiduchu.',
  );

  static const resetFilters = LocalizedText(
    en: 'Reset Search & Filters',
    ta: 'தேடல் மற்றும் வடிகட்டிகளை மீட்டமை',
    tanglish: 'Search & Filters Reset Pannu',
  );

  static const setCount = LocalizedText(
    en: 'Set Count',
    ta: 'எண்ணிக்கை அமை',
    tanglish: 'Count Set Pannu',
  );

  // =========================================================================
  // 4. BILLING SCREEN & CART
  // =========================================================================
  static const billingTitle = LocalizedText(
    en: 'Quick Billing',
    ta: 'விரைவு பில்லிங்',
    tanglish: 'Quick Billing',
  );

  static const searchOrVoiceHint = LocalizedText(
    en: 'Search or tap mic to speak...',
    ta: 'பொருளை தேடவும் அல்லது மைக் தட்டவும்...',
    tanglish: 'Product thedunga illa mic tap pannunga...',
  );

  static const cart = LocalizedText(en: 'Cart', ta: 'கூடை', tanglish: 'Cart');

  static const cartEmpty = LocalizedText(
    en: 'Cart is empty. Add products to bill.',
    ta: 'கூடை காலியாக உள்ளது. பொருட்களை சேர்க்கவும்.',
    tanglish: 'Cart empty-ah irukku. Items add pannunga.',
  );

  static const clearCart = LocalizedText(
    en: 'Clear Cart',
    ta: 'கூடையை காலி செய்',
    tanglish: 'Cart Clear Pannu',
  );

  static const totalAmount = LocalizedText(
    en: 'Total Amount',
    ta: 'மொத்த தொகை',
    tanglish: 'Total Amount',
  );

  static LocalizedText itemsCount(int count) => LocalizedText(
    en: '$count items',
    ta: '$count பொருட்கள்',
    tanglish: '$count items',
  );

  static const checkout = LocalizedText(
    en: 'Checkout',
    ta: 'பில் முடி',
    tanglish: 'Checkout',
  );

  static const billSuccess = LocalizedText(
    en: 'Bill created successfully!',
    ta: 'பில் வெற்றிகரமாக உருவாக்கப்பட்டது!',
    tanglish: 'Bill create aayiduchu!',
  );

  static const receiptTitle = LocalizedText(
    en: 'Bill Receipt',
    ta: 'விற்பனை ரசீது',
    tanglish: 'Bill Receipt',
  );

  static LocalizedText billReadySpeech(int total) => LocalizedText(
    en: 'Bill ready. Total $total rupees.',
    ta: 'பில் தயார். மொத்தம் $total ரூபாய்.',
    tanglish: 'Bill ready. Moththam $total rupees.',
  );

  static const printOrShare = LocalizedText(
    en: 'Share / Done',
    ta: 'பகிர் / முடிந்தது',
    tanglish: 'Share / Done',
  );

  static const paymentMode = LocalizedText(
    en: 'Payment Mode',
    ta: 'பணம் செலுத்தும் முறை',
    tanglish: 'Payment Mode',
  );

  static const cash = LocalizedText(
    en: 'Cash',
    ta: 'ரொக்கம்',
    tanglish: 'Cash',
  );

  static const upi = LocalizedText(en: 'UPI', ta: 'யுபிஐ', tanglish: 'UPI');

  static const customDiscount = LocalizedText(
    en: 'Discount',
    ta: 'தள்ளுபடி',
    tanglish: 'Discount',
  );

  static const subtotal = LocalizedText(
    en: 'Subtotal',
    ta: 'கூட்டுத்தொகை',
    tanglish: 'Subtotal',
  );

  static const netTotal = LocalizedText(
    en: 'Total to Pay',
    ta: 'செலுத்த வேண்டிய தொகை',
    tanglish: 'Total to Pay',
  );

  static const thankYouMessage = LocalizedText(
    en: 'Thank you for shopping with us!',
    ta: 'எங்கள் கடையில் வாங்கியதற்கு நன்றி!',
    tanglish: 'Enga kadaila vanginadhukku nandri!',
  );

  static const newSale = LocalizedText(
    en: 'New Sale',
    ta: 'புதிய விற்பனை',
    tanglish: 'New Sale',
  );

  // =========================================================================
  // 5. INSIGHTS SCREEN
  // =========================================================================
  static const insightsTitle = LocalizedText(
    en: 'Business Insights',
    ta: 'வியாபார அறிக்கைகள்',
    tanglish: 'Business Insights',
  );

  static const insightsSubtitle = LocalizedText(
    en: 'Live shop performance & forecasts',
    ta: 'நேரடி கடை செயல்பாடு மற்றும் கணிப்புகள்',
    tanglish: 'Live shop performance & forecasts',
  );

  static const explainAll = LocalizedText(
    en: 'Explain all',
    ta: 'முழுதும் விவரி',
    tanglish: 'Explain all',
  );

  static const stopAudio = LocalizedText(
    en: 'Stop audio',
    ta: 'நிறுத்து',
    tanglish: 'Stop audio',
  );

  static const bestSellersCardTitle = LocalizedText(
    en: 'Top Selling Products',
    ta: 'அதிக விற்பனையான பொருட்கள்',
    tanglish: 'Top Selling Products',
  );

  static const bestSellersCardSubtitle = LocalizedText(
    en: 'Based on recent store bills',
    ta: 'சமீபத்திய பில்களின் அடிப்படையில்',
    tanglish: 'Recent store bills vechu',
  );

  static const slowMoversCardTitle = LocalizedText(
    en: 'Slow Moving Products',
    ta: 'மெதுவாக விற்கும் பொருட்கள்',
    tanglish: 'Slow Moving Products',
  );

  static const slowMoversCardSubtitle = LocalizedText(
    en: 'Dead stock alerts & clearance suggestions',
    ta: 'தேங்கிய ஸ்டாக் எச்சரிக்கை & தள்ளுபடி பரிந்துரைகள்',
    tanglish: 'Dead stock alerts & discount suggestions',
  );

  static const demandForecastCardTitle = LocalizedText(
    en: '7-Day Demand Forecast',
    ta: '7 நாள் தேவை கணிப்பு',
    tanglish: '7-Day Demand Forecast',
  );

  static const demandForecastCardSubtitle = LocalizedText(
    en: 'Predicted stock needs for the coming week',
    ta: 'அடுத்த வாரத்திற்கான கணிக்கப்பட்ட ஸ்டாக் தேவை',
    tanglish: 'Next week-ku theva padura stock',
  );

  static const salesComparisonCardTitle = LocalizedText(
    en: 'Sales Comparison',
    ta: 'விற்பனை ஒப்பீடு',
    tanglish: 'Sales Comparison',
  );

  static const salesComparisonCardSubtitle = LocalizedText(
    en: 'Day, week, and month growth',
    ta: 'நாள், வாரம் மற்றும் மாத வளர்ச்சி',
    tanglish: 'Day, week, and month growth',
  );

  static const topSuggestionsCardTitle = LocalizedText(
    en: 'Smart Recommendations',
    ta: 'ஸ்மார்ட் பரிந்துரைகள்',
    tanglish: 'Smart Suggestions',
  );

  static const topSuggestionsCardSubtitle = LocalizedText(
    en: 'Actionable tips to increase shop profit',
    ta: 'கடை லாபத்தை அதிகரிக்க குறிப்புகள்',
    tanglish: 'Profit increase panna tips',
  );

  static const noSalesInPeriod = LocalizedText(
    en: 'No sales in selected period.',
    ta: 'தேர்ந்தெடுக்கப்பட்ட காலத்தில் விற்பனை இல்லை.',
    tanglish: 'Select panna period-la sales illa.',
  );

  static const noForecastData = LocalizedText(
    en: 'No forecast data available.',
    ta: 'முன்னறிவிப்பு தரவு எதுவும் இல்லை.',
    tanglish: 'Forecast data edhuvum illa.',
  );

  static const noSuggestionsAvailable = LocalizedText(
    en: 'No suggestions available to explain right now.',
    ta: 'விளக்குவதற்கு தற்போது பரிந்துரைகள் எதுவும் இல்லை.',
    tanglish: 'Ippo explain panna suggestions edhuvum illa.',
  );

  static const days7 = LocalizedText(
    en: '7 Days',
    ta: '7 நாட்கள்',
    tanglish: '7 Days',
  );

  static const days30 = LocalizedText(
    en: '30 Days',
    ta: '30 நாட்கள்',
    tanglish: '30 Days',
  );

  static const noSalesThisWeek = LocalizedText(
    en: 'No sales recorded this week.',
    ta: 'இந்த வாரம் விற்பனை எதுவும் பதிவாகவில்லை.',
    tanglish: 'Indha vaaram sales edhuvum illa.',
  );

  // =========================================================================
  // 6. ORDERS & REPORTS SCREEN
  // =========================================================================
  static const ordersTab = LocalizedText(
    en: 'Orders',
    ta: 'ஆர்டர்கள்',
    tanglish: 'Orders',
  );

  static const reportsTab = LocalizedText(
    en: 'Reports',
    ta: 'அறிக்கைகள்',
    tanglish: 'Reports',
  );

  static const createPurchaseDraft = LocalizedText(
    en: 'Create Draft',
    ta: 'டிராஃப்ட் உருவாக்கு',
    tanglish: 'Create Draft',
  );

  static const draftStatusDraft = LocalizedText(
    en: 'Draft',
    ta: 'டிராஃப்ட்',
    tanglish: 'Draft',
  );

  static const draftStatusApproved = LocalizedText(
    en: 'Approved',
    ta: 'அங்கீகரிக்கப்பட்டது',
    tanglish: 'Approved',
  );

  static const draftStatusReceived = LocalizedText(
    en: 'Received',
    ta: 'பெறப்பட்டது',
    tanglish: 'Received',
  );

  static const draftStatusDiscarded = LocalizedText(
    en: 'Discarded',
    ta: 'நீக்கப்பட்டது',
    tanglish: 'Discarded',
  );

  static const markReceived = LocalizedText(
    en: 'Mark Received',
    ta: 'பெறப்பட்டது என குறிக்கவும்',
    tanglish: 'Mark Received',
  );

  static const approveDraft = LocalizedText(
    en: 'Approve Order',
    ta: 'ஆர்டரை அனுமதி',
    tanglish: 'Approve Order',
  );

  static const discardDraft = LocalizedText(
    en: 'Discard Draft',
    ta: 'டிராஃப்ட் நீக்கு',
    tanglish: 'Discard Draft',
  );

  static const reportsTabOrdersReports = LocalizedText(
    en: 'Orders & Reports',
    ta: 'ஆர்டர்கள் மற்றும் அறிக்கைகள்',
    tanglish: 'Orders & Reports',
  );

  static const dateLabel = LocalizedText(
    en: 'Date',
    ta: 'தேதி',
    tanglish: 'Date',
  );

  static const approveDraftTitle = LocalizedText(
    en: 'Approve Draft Order?',
    ta: 'வரைவு ஆர்டரை அங்கீகரிக்கவா?',
    tanglish: 'Draft Order-ah approve pannalaama?',
  );

  static const approveDraftSuccess = LocalizedText(
    en: 'Order approved! Ready to receive when goods arrive.',
    ta: 'ஆர்டர் அங்கீகரிக்கப்பட்டது! பொருட்கள் வரும்போது பெற தயாராக உள்ளது.',
    tanglish: 'Order approve aayiduchu! Goods varum pothu receive pannalaam.',
  );

  static const approve = LocalizedText(
    en: 'Approve',
    ta: 'அங்கீகரி',
    tanglish: 'Approve Pannu',
  );

  static const discardDraftTitle = LocalizedText(
    en: 'Discard Draft Order?',
    ta: 'வரைவு ஆர்டரை நிராகரிக்கவா?',
    tanglish: 'Draft Order-ah discard pannalaama?',
  );

  static const discardDraftSuccess = LocalizedText(
    en: 'Draft discarded.',
    ta: 'வரைவு நிராகரிக்கப்பட்டது.',
    tanglish: 'Draft discard aayiduchu.',
  );

  static const discard = LocalizedText(
    en: 'Discard',
    ta: 'நிராகரி',
    tanglish: 'Discard',
  );

  static const markOrderReceivedTitle = LocalizedText(
    en: 'Mark Order Received?',
    ta: 'ஆர்டர் பெறப்பட்டதாக குறிக்கவா?',
    tanglish: 'Order receive aayiduchu-nu mark pannalaama?',
  );

  static const markOrderReceivedSuccess = LocalizedText(
    en: 'Items received! Inventory stocks have been updated.',
    ta: 'பொருட்கள் பெறப்பட்டன! சரக்கு இருப்பு புதுப்பிக்கப்பட்டது.',
    tanglish: 'Items receive aayiduchu! Inventory stock update aayiduchu.',
  );

  static const confirmReceived = LocalizedText(
    en: 'Confirm Received',
    ta: 'பெற்றதை உறுதிசெய்',
    tanglish: 'Received Confirm Pannu',
  );

  static const draftNotFound = LocalizedText(
    en: 'Draft not found',
    ta: 'வரைவு கிடைக்கவில்லை',
    tanglish: 'Draft kedaikala',
  );

  static const approveDraftButton = LocalizedText(
    en: 'Approve Draft',
    ta: 'வரைவை அங்கீகரி',
    tanglish: 'Draft Approve',
  );

  static const markReceivedSimulate = LocalizedText(
    en: 'Mark Received (Simulate Arrival)',
    ta: 'பெறப்பட்டதாக குறி (வரவை உருவகப்படுத்து)',
    tanglish: 'Mark Received (Simulate Arrival)',
  );

  static const noOrdersFound = LocalizedText(
    en: 'No purchase orders or drafts found.',
    ta: 'ஆர்டர்கள் எதுவும் இல்லை.',
    tanglish: 'Orders edhuvum illa.',
  );

  static const dailyReport = LocalizedText(
    en: 'Daily',
    ta: 'தினசரி',
    tanglish: 'Daily',
  );

  static const monthlyReport = LocalizedText(
    en: 'Monthly',
    ta: 'மாதாந்திர',
    tanglish: 'Monthly',
  );

  static const today = LocalizedText(
    en: 'Today',
    ta: 'இன்று',
    tanglish: 'Today',
  );

  static const yesterday = LocalizedText(
    en: 'Yesterday',
    ta: 'நேற்று',
    tanglish: 'Yesterday',
  );

  static const readAloud = LocalizedText(
    en: 'Read aloud',
    ta: 'வாசித்துக் காட்டு',
    tanglish: 'Read aloud',
  );

  static const stopReadAloud = LocalizedText(
    en: 'Stop',
    ta: 'நிறுத்து',
    tanglish: 'Stop',
  );

  static const revenue = LocalizedText(
    en: 'Revenue',
    ta: 'விற்பனை',
    tanglish: 'Revenue',
  );

  static const cogs = LocalizedText(
    en: 'Product Cost',
    ta: 'பொருள் அடக்கவிலை',
    tanglish: 'Product Cost',
  );

  static const expenses = LocalizedText(
    en: 'Expenses',
    ta: 'செலவுகள்',
    tanglish: 'Expenses',
  );

  static const netProfit = LocalizedText(
    en: 'Estimated Profit',
    ta: 'உத்தேச லாபம்',
    tanglish: 'Net Profit',
  );

  static LocalizedText billsCount(int count) => LocalizedText(
    en: '$count bills',
    ta: '$count பில்கள்',
    tanglish: '$count bills',
  );

  static LocalizedText productsSold(int count) => LocalizedText(
    en: '$count items sold',
    ta: '$count பொருட்கள் விற்பனை',
    tanglish: '$count items sold',
  );

  static const addExpense = LocalizedText(
    en: 'Add Expense',
    ta: 'செலவு சேர்',
    tanglish: 'Expense Add Pannu',
  );

  static const expenseCategory = LocalizedText(
    en: 'Category',
    ta: 'பிரிவு',
    tanglish: 'Category',
  );

  static const expenseAmount = LocalizedText(
    en: 'Amount (₹)',
    ta: 'தொகை (₹)',
    tanglish: 'Amount (₹)',
  );

  static const expenseNote = LocalizedText(
    en: 'Optional Note',
    ta: 'குறிப்பு (விருப்பம்)',
    tanglish: 'Optional Note',
  );

  static const deleteExpenseConfirm = LocalizedText(
    en: 'Delete this expense?',
    ta: 'இந்த செலவை நீக்கவா?',
    tanglish: 'Indha expense-ah delete pannava?',
  );

  static const categoryRent = LocalizedText(
    en: 'Rent',
    ta: 'வாடகை',
    tanglish: 'Rent',
  );

  static const categoryElectricity = LocalizedText(
    en: 'Electricity',
    ta: 'மின்சாரம்',
    tanglish: 'Electricity',
  );

  static const categoryTransport = LocalizedText(
    en: 'Transport',
    ta: 'போக்குவரத்து',
    tanglish: 'Transport',
  );

  static const categoryWages = LocalizedText(
    en: 'Wages',
    ta: 'சம்பளம்',
    tanglish: 'Wages',
  );

  static const categoryOther = LocalizedText(
    en: 'Other',
    ta: 'மற்றவை',
    tanglish: 'Other',
  );

  // =========================================================================
  // 7. STATUS CHIPS & BADGES
  // =========================================================================
  static const statusInStock = LocalizedText(
    en: 'In Stock',
    ta: 'ஸ்டாக் உள்ளது',
    tanglish: 'In Stock',
  );

  static const statusLowStock = LocalizedText(
    en: 'Low Stock',
    ta: 'குறைந்த ஸ்டாக்',
    tanglish: 'Low Stock',
  );

  static const statusOutOfStock = LocalizedText(
    en: 'Out of Stock',
    ta: 'ஸ்டாக் இல்லை',
    tanglish: 'Out of Stock',
  );

  static const statusExpired = LocalizedText(
    en: 'Expired',
    ta: 'காலாவதியானது',
    tanglish: 'Expired',
  );

  static LocalizedText statusExpiringInDays(int days) => LocalizedText(
    en: 'Expiring in $days days',
    ta: '$days நாட்களில் காலாவதி',
    tanglish: '$days days-la expiry',
  );

  // =========================================================================
  // 8. ASSISTANT TAB & EMPTY STATES
  // =========================================================================
  static const assistantTitle = LocalizedText(
    en: 'Business Assistant',
    ta: 'வியாபார உதவியாளர்',
    tanglish: 'Business Assistant',
  );

  static const assistantEmptyHint = LocalizedText(
    en: 'Try saying:',
    ta: 'சொல்லிப் பாருங்கள்:',
    tanglish: 'Try sollunga:',
  );

  static const onboardingCmd1 = LocalizedText(
    en: '"10 sugar sold"',
    ta: '"10 sugar வித்தேன்"',
    tanglish: '"10 sugar vitten"',
  );

  static const onboardingCmd2 = LocalizedText(
    en: '"Add 50 kg rice"',
    ta: '"50 kg rice சேர்"',
    tanglish: '"Add 50 kg rice"',
  );

  static const onboardingCmd3 = LocalizedText(
    en: '"Today sales"',
    ta: '"இன்னிக்கு விற்பனை"',
    tanglish: '"Today sales"',
  );

  static const onboardingCmd4 = LocalizedText(
    en: '"What to order"',
    ta: '"என்ன ஆர்டர் பண்ணனும்"',
    tanglish: '"What to order"',
  );

  static const typeMessageHint = LocalizedText(
    en: 'Type a command or tap mic...',
    ta: 'தட்டச்சு செய்யவும் அல்லது மைக் பேசவும்...',
    tanglish: 'Type pannunga illa mic pesunga...',
  );

  static const sendButton = LocalizedText(
    en: 'Send',
    ta: 'அனுப்பு',
    tanglish: 'Send',
  );

  static const clearChat = LocalizedText(
    en: 'Clear Chat',
    ta: 'அரட்டையை அழி',
    tanglish: 'Clear Chat',
  );

  static const allowMic = LocalizedText(
    en: 'Allow Mic',
    ta: 'மைக் அனுமதி',
    tanglish: 'Mic Allow Pannu',
  );

  static const openSettings = LocalizedText(
    en: 'Open Settings',
    ta: 'அமைப்புகளைத் திற',
    tanglish: 'Settings Open Pannu',
  );

  static const installTamilVoiceTitle = LocalizedText(
    en: 'Install Tamil Voice',
    ta: 'தமிழ் குரலை நிறுவுக',
    tanglish: 'Tamil Voice Install Pannunga',
  );

  static const installTamilVoiceDesc = LocalizedText(
    en: 'Google TTS provides natural Tamil pronunciation on Android:',
    ta: 'Google TTS ஆண்ட்ராய்டில் இயல்பான தமிழ் உச்சரிப்பை வழங்குகிறது:',
    tanglish: 'Google TTS Android-la natural Tamil pronunciation tharum:',
  );

  static const installTamilVoiceStep1 = LocalizedText(
    en: '1. Open Phone Settings > Accessibility > Text-to-speech output.',
    ta: '1. போன் Settings > Accessibility > Text-to-speech output திறக்கவும்.',
    tanglish: '1. Phone Settings > Accessibility > Text-to-speech output open pannunga.',
  );

  static const installTamilVoiceStep2 = LocalizedText(
    en: '2. Tap Gear (⚙) next to Speech Recognition and Synthesis from Google.',
    ta: '2. Speech Recognition and Synthesis from Google அருகில் உள்ள Gear (⚙) தொடவும்.',
    tanglish: '2. Speech Recognition and Synthesis from Google pakkathula Gear (⚙) tap pannunga.',
  );

  static const installTamilVoiceStep3 = LocalizedText(
    en: '3. Tap Install voice data > Tamil (India).',
    ta: '3. Install voice data > Tamil (India) தொடவும்.',
    tanglish: '3. Install voice data > Tamil (India) tap pannunga.',
  );

  static const installTamilVoiceStep4 = LocalizedText(
    en: '4. Download the Tamil voice pack (~15 MB).',
    ta: '4. தமிழ் குரல் தொகுப்பை (~15 MB) பதிவிறக்கவும்.',
    tanglish: '4. Tamil voice pack-ah (~15 MB) download pannunga.',
  );

  static const ttsVoiceTestTitle = LocalizedText(
    en: 'TTS Voice Test',
    ta: 'TTS குரல் சோதனை',
    tanglish: 'TTS Voice Test',
  );

  static const ttsVoiceTestPrompt = LocalizedText(
    en: 'Tap a button to test speech output:',
    ta: 'குரல் வெளியீட்டை சோதிக்க பொத்தானைத் தொடவும்:',
    tanglish: 'Speech test panna button tap pannunga:',
  );

  static const testEnglish = LocalizedText(
    en: 'Test English (en-IN)',
    ta: 'ஆங்கில சோதனை (en-IN)',
    tanglish: 'English Test (en-IN)',
  );

  static const testTamil = LocalizedText(
    en: 'Test Tamil (ta-IN)',
    ta: 'தமிழ் சோதனை (ta-IN)',
    tanglish: 'Tamil Test (ta-IN)',
  );

  static const testTanglish = LocalizedText(
    en: 'Test Tanglish (ta-IN voice)',
    ta: 'தங்கிலீஷ் சோதனை (ta-IN)',
    tanglish: 'Tanglish Test (ta-IN voice)',
  );

  static const voiceTest = LocalizedText(
    en: 'Voice Test',
    ta: 'குரல் சோதனை',
    tanglish: 'Voice Test',
  );

  static const missingTamilVoiceTitle = LocalizedText(
    en: 'Tamil voice not installed',
    ta: 'தமிழ் குரல் நிறுவப்படவில்லை',
    tanglish: 'Tamil voice install aagala',
  );

  static const installVoiceAction = LocalizedText(
    en: 'Install',
    ta: 'நிறுவு',
    tanglish: 'Install',
  );

  // =========================================================================
  // 9. SETTINGS SCREEN
  // =========================================================================
  static const settingsTitle = LocalizedText(
    en: 'Settings',
    ta: 'அமைப்புகள்',
    tanglish: 'Settings',
  );

  static const shopProfileSection = LocalizedText(
    en: 'Shop Profile',
    ta: 'கடை விவரம்',
    tanglish: 'Shop Profile',
  );

  static const shopNameLabel = LocalizedText(
    en: 'Shop Name',
    ta: 'கடை பெயர்',
    tanglish: 'Shop Name',
  );

  static const ownerNameLabel = LocalizedText(
    en: 'Owner Name',
    ta: 'உரிமையாளர் பெயர்',
    tanglish: 'Owner Name',
  );

  static const languageSection = LocalizedText(
    en: 'Language',
    ta: 'மொழி',
    tanglish: 'Language',
  );

  static const languageDescription = LocalizedText(
    en: 'Changes the entire app UI, assistant text, and voice output.',
    ta: 'முழு செயலி, உதவியாளர் மற்றும் குரல் மொழியை மாற்றும்.',
    tanglish: 'Full app UI, assistant text, and voice output-ah maathum.',
  );

  static const appearanceSection = LocalizedText(
    en: 'Appearance',
    ta: 'தோற்றம்',
    tanglish: 'Appearance',
  );

  static const themeLight = LocalizedText(
    en: 'Light',
    ta: 'வெளிச்சம்',
    tanglish: 'Light',
  );

  static const themeDark = LocalizedText(
    en: 'Dark',
    ta: 'இருள்',
    tanglish: 'Dark',
  );

  static const themeSystem = LocalizedText(
    en: 'System',
    ta: 'கணினி முறை',
    tanglish: 'System',
  );

  static const voiceSection = LocalizedText(
    en: 'Voice & Speech',
    ta: 'குரல் மற்றும் பேச்சு',
    tanglish: 'Voice & Speech',
  );

  static const muteVoice = LocalizedText(
    en: 'Mute Assistant Voice',
    ta: 'உதவியாளர் குரலை முடக்கு',
    tanglish: 'Mute Assistant Voice',
  );

  static const muteVoiceDesc = LocalizedText(
    en: 'Read responses silently on screen only.',
    ta: 'திரையில் மட்டும் பார்க்கவும்.',
    tanglish: 'Screen-la mattum padikka.',
  );

  static const autoListen = LocalizedText(
    en: 'Auto-listen after questions',
    ta: 'கேள்விக்கு பின் தானாக மைக் ஆன்',
    tanglish: 'Auto-listen after questions',
  );

  static const autoListenDesc = LocalizedText(
    en: 'Automatically starts microphone after assistant questions.',
    ta: 'உதவியாளர் கேட்டதும் மைக் தானாக தொடங்கும்.',
    tanglish: 'Kelvi ketta udane mic open aagum.',
  );

  static const speechSpeed = LocalizedText(
    en: 'Speech Speed',
    ta: 'பேச்சு வேகம்',
    tanglish: 'Speech Speed',
  );

  static const speechSpeedSlow = LocalizedText(
    en: 'Slow',
    ta: 'மெதுவாக',
    tanglish: 'Slow',
  );

  static const speechSpeedNormal = LocalizedText(
    en: 'Normal',
    ta: 'சாதாரண',
    tanglish: 'Normal',
  );

  static const speechSpeedFast = LocalizedText(
    en: 'Fast',
    ta: 'வேகமாக',
    tanglish: 'Fast',
  );

  static const tamilVoiceStatus = LocalizedText(
    en: 'Tamil Voice Status',
    ta: 'தமிழ் குரல் நிலை',
    tanglish: 'Tamil Voice Status',
  );

  static const voiceInstalled = LocalizedText(
    en: 'Installed',
    ta: 'நிறுவப்பட்டுள்ளது',
    tanglish: 'Installed',
  );

  static const voiceMissing = LocalizedText(
    en: 'Not installed',
    ta: 'நிறுவப்படவில்லை',
    tanglish: 'Not installed',
  );

  static const openTtsSettings = LocalizedText(
    en: 'Open Text-to-Speech Settings',
    ta: 'TTS அமைப்புகளை திறக்கவும்',
    tanglish: 'TTS Settings-ah Open Pannu',
  );

  static const aiSection = LocalizedText(
    en: 'AI Engine',
    ta: 'செயற்கை நுண்ணறிவு',
    tanglish: 'AI Engine',
  );

  static const aiStatusEnabled = LocalizedText(
    en: 'Gemini Hybrid: Active',
    ta: 'ஜெமினி: இயங்குகிறது',
    tanglish: 'Gemini Hybrid: Active',
  );

  static const aiStatusDisabled = LocalizedText(
    en: 'Gemini Hybrid: Off (Rule Engine only)',
    ta: 'ஜெமினி: நிறுத்தப்பட்டுள்ளது (விதிகள் மட்டும்)',
    tanglish: 'Gemini: Off (Rule Engine mattum)',
  );

  static const aiSettingsLink = LocalizedText(
    en: 'Configure Gemini Key & Settings',
    ta: 'ஜெமினி அமைப்புகளை மாற்று',
    tanglish: 'Gemini Key & Settings Configure Pannu',
  );

  static const dataSection = LocalizedText(
    en: 'Data Management',
    ta: 'தரவு மேலாண்மை',
    tanglish: 'Data Management',
  );

  static const resetDemoData = LocalizedText(
    en: 'Reset Demo Data',
    ta: 'டெமோ தரவை மீட்டமை',
    tanglish: 'Reset Demo Data',
  );

  static const resetDemoConfirm = LocalizedText(
    en: 'Reset all products, sales, and orders to the original demo dataset?',
    ta: 'அனைத்து பொருட்களையும் அசல் டெமோ நிலைக்கு மீட்டமைக்கவா?',
    tanglish: 'Ella data-vum original demo state-ku reset pannava?',
  );

  static const reloadTodaySales = LocalizedText(
    en: "Reload Today's Sales",
    ta: 'இன்றைய விற்பனையை மீண்டும் ஏற்று',
    tanglish: 'Reload Today Sales',
  );

  static const aboutSection = LocalizedText(
    en: 'About',
    ta: 'செயலி பற்றி',
    tanglish: 'About',
  );

  static const appVersion = LocalizedText(
    en: 'StockMind v1.0.0',
    ta: 'StockMind பதிப்பு 1.0.0',
    tanglish: 'StockMind v1.0.0',
  );

  static const offlineNote = LocalizedText(
    en: 'StockMind works 100% offline without any API keys or network connection.',
    ta: 'StockMind இணையம் மற்றும் எந்த API கீயும் இல்லாமல் 100% ஆஃப்லைனில் இயங்கும்.',
    tanglish: 'StockMind 100% offline-la network illaama vela seiyum.',
  );

  static const privacyNote = LocalizedText(
    en: 'Privacy Guarantee: All business and inventory data stays securely on your phone. Gemini only receives product names and summary figures when explicitly enabled.',
    ta: 'தனியுரிமை உறுதி: உங்கள் வியாபாரத் தரவுகள் அனைத்தும் உங்கள் போனிலேயே பாதுகாப்பாக இருக்கும்.',
    tanglish: 'Privacy: Ella business data-vum unga phone-la dhaan irukkum.',
  );

  static const themeLightDesc = LocalizedText(
    en: 'Clean white & sky blue styling',
    ta: 'வெள்ளை மற்றும் நீல வடிவமைப்பு',
    tanglish: 'Clean white & sky blue styling',
  );

  static const themeDarkDesc = LocalizedText(
    en: 'Midnight blue & high contrast',
    ta: 'நள்ளிரவு நீலம் மற்றும் உயர் மாறுபாடு',
    tanglish: 'Midnight blue & high contrast',
  );

  static const themeSystemDesc = LocalizedText(
    en: 'Follow system brightness',
    ta: 'கணினி அமைப்பைப் பின்தொடரவும்',
    tanglish: 'System brightness follow pannum',
  );

  static const voiceTestDesc = LocalizedText(
    en: 'Test voice playback in all 3 languages',
    ta: 'அனைத்து 3 மொழிகளிலும் குரல் சோதிக்கவும்',
    tanglish: 'Ellam 3 languages-layum voice test pannunga',
  );

  static const resetDemoDesc = LocalizedText(
    en: 'Restore 15 deterministic products & 30-day sales history',
    ta: '15 தயாரிப்புகள் & 30 நாள் விற்பனை வரலாற்றை மீட்டமைக்கவும்',
    tanglish: '15 products & 30-day sales history restore pannum',
  );

  static const reloadTodayDesc = LocalizedText(
    en: "Re-seed today's non-zero sales transactions",
    ta: 'இன்றைய விற்பனைப் பரிவர்த்தனைகளை மீண்டும் விதைக்கவும்',
    tanglish: "Innaiku non-zero sales transactions re-seed pannum",
  );

  static const demoSubtitle = LocalizedText(
    en: 'Google DeepMind Agent Demo',
    ta: 'கூகிள் டீப்மைண்ட் ஏஜென்ட் டெமோ',
    tanglish: 'Google DeepMind Agent Demo',
  );

  static const offlineSafeDesc = LocalizedText(
    en: '100% Offline by Default',
    ta: '100% இயல்பாகவே ஆஃப்லைனில் இயங்கும்',
    tanglish: '100% Offline by Default',
  );

  static const privacySafeDesc = LocalizedText(
    en: 'Privacy Safe',
    ta: 'தனியுரிமை பாதுகாப்பானது',
    tanglish: 'Privacy Safe',
  );

  static const resetDemoSuccess = LocalizedText(
    en: 'Demo data reset to original seed successfully.',
    ta: 'டெமோ தரவு அசல் நிலைக்கு வெற்றிகரமாக மீட்டமைக்கப்பட்டது.',
    tanglish: 'Demo data original seed-ku reset aayiduchu.',
  );

  static const reloadTodaySuccess = LocalizedText(
    en: "Today's sales reloaded successfully.",
    ta: 'இன்றைய விற்பனை வெற்றிகரமாக மீண்டும் ஏற்றப்பட்டது.',
    tanglish: "Innaiku sales reload aayiduchu.",
  );

  // =========================================================================
  // 10. COMMON ACTIONS, DIALOGS, & SNACKBARS
  // =========================================================================
  static const confirm = LocalizedText(
    en: 'Confirm',
    ta: 'உறுதி செய்',
    tanglish: 'Confirm',
  );

  static const cancel = LocalizedText(
    en: 'Cancel',
    ta: 'ரத்து',
    tanglish: 'Cancel',
  );

  static const save = LocalizedText(en: 'Save', ta: 'சேமி', tanglish: 'Save');

  static const delete = LocalizedText(
    en: 'Delete',
    ta: 'நீக்கு',
    tanglish: 'Delete',
  );

  static const close = LocalizedText(
    en: 'Close',
    ta: 'மூடு',
    tanglish: 'Close',
  );

  static const retry = LocalizedText(
    en: 'Retry',
    ta: 'மீண்டும் முயற்சி',
    tanglish: 'Retry',
  );

  static const loading = LocalizedText(
    en: 'Loading...',
    ta: 'ஏற்றப்படுகிறது...',
    tanglish: 'Loading...',
  );

  static const errorGeneric = LocalizedText(
    en: 'Something went wrong.',
    ta: 'ஏதோ தவறு நடந்துவிட்டது.',
    tanglish: 'Edho error vandhuchu.',
  );

  static const success = LocalizedText(
    en: 'Success',
    ta: 'வெற்றி',
    tanglish: 'Success',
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
  String get fieldRequired => UiStrings.fieldRequired.forLanguage(language);
  String get invalidNumber => UiStrings.invalidNumber.forLanguage(language);
  String get greaterThanZero => UiStrings.greaterThanZero.forLanguage(language);
  String get deliveryDaysLabel =>
      UiStrings.deliveryDaysLabel.forLanguage(language);
  String get selectExpiryDate =>
      UiStrings.selectExpiryDate.forLanguage(language);
  String get noExpiryDate => UiStrings.noExpiryDate.forLanguage(language);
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
    return scope?.strings ?? const UiStringsResolver(AppLanguage.tanglish);
  }

  @override
  bool updateShouldNotify(AppLocalizationScope oldWidget) =>
      language != oldWidget.language;
}

/// Extension granting any widget access to [UiStringsResolver] via `context.l10n`.
extension AppLocalizationExtension on BuildContext {
  UiStringsResolver get l10n => AppLocalizationScope.of(this);
}
