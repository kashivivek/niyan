// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Tamil (`ta`).
class AppLocalizationsTa extends AppLocalizations {
  AppLocalizationsTa([String locale = 'ta']) : super(locale);

  @override
  String get appTitle => 'Niyan';

  @override
  String welcomeUser(String name) {
    return 'வரவேற்கிறோம், $name!';
  }

  @override
  String get portfolioSubtitle => 'இன்று உங்கள் சொத்துகளில் நடப்பவை இவை.';

  @override
  String get upcomingRents7Days => 'வரவிருக்கும் வாடகைகள் (7 நாட்கள்)';

  @override
  String get allCaughtUp => 'எல்லாம் முடிந்தது!';

  @override
  String get noUpcomingRentPayments => 'வரவிருக்கும் வாடகை கட்டணங்கள் இல்லை.';

  @override
  String get markReceived => 'பெறப்பட்டதாகக் குறி';

  @override
  String get selectDateReceivedForEach =>
      'ஒவ்வொரு கட்டணமும் பெறப்பட்ட தேதியைத் தேர்ந்தெடுக்கவும்:';

  @override
  String get confirm => 'உறுதிப்படுத்து';

  @override
  String get cancel => 'ரத்துசெய்';

  @override
  String selected(int count) {
    return '$count தேர்ந்தெடுக்கப்பட்டன';
  }

  @override
  String paymentsRecordedSuccess(int count) {
    return '$count கட்டணம்(கள்) வெற்றிகரமாகப் பதிவு செய்யப்பட்டன!';
  }

  @override
  String get rent => 'வாடகை';

  @override
  String get overdue => 'தாமதம்';

  @override
  String get due => 'செலுத்த வேண்டியது';

  @override
  String get properties => 'சொத்துக்கள்';

  @override
  String get occupancy => 'குடியிருப்பு விகிதம்';

  @override
  String get pendingRents => 'நிலுவை வாடகைகள்';

  @override
  String get collected => 'வசூலானது';

  @override
  String get societyModeAvailable => 'சொசைட்டி முறை கிடைக்கிறது';

  @override
  String get switchToManageSociety => 'உங்கள் சொசைட்டியை நிர்வகிக்க மாறவும்';

  @override
  String get switchButton => 'மாறு';

  @override
  String get home => 'முகப்பு';

  @override
  String get tenants => 'குத்தகைதாரர்கள்';

  @override
  String get finance => 'நிதி';

  @override
  String get alerts => 'எச்சரிக்கைகள்';

  @override
  String get settings => 'அமைப்புகள்';

  @override
  String get noTenantsFound => 'குத்தகைதாரர்கள் இல்லை';

  @override
  String get addTenant => 'குத்தகைதாரரைச் சேர்';

  @override
  String get assigned => 'ஒதுக்கப்பட்டது';

  @override
  String get unassigned => 'ஒதுக்கப்படவில்லை';

  @override
  String get addProperty => 'சொத்தைச் சேர்';

  @override
  String get noPropertiesFound => 'இன்னும் சொத்துகள் சேர்க்கப்படவில்லை.';

  @override
  String get addYourFirstProperty =>
      'தொடங்க உங்கள் முதல் சொத்தைச் சேர்க்கவும்.';

  @override
  String get noNotifications => 'அறிவிப்புகள் இல்லை';

  @override
  String get allCaughtUpNotifications => 'அனைத்தையும் பார்த்துவிட்டீர்கள்!';

  @override
  String get applyRentIncrease => 'உயர்வைப் பயன்படுத்து';

  @override
  String get dismiss => 'நிராகரி';

  @override
  String get editProfile => 'சுயவிவரத்தைத் திருத்து';

  @override
  String get profileInformation => 'சுயவிவரத் தகவல்';

  @override
  String get fullName => 'முழுப் பெயர்';

  @override
  String get emailAddress => 'மின்னஞ்சல் முகவரி';

  @override
  String get saveChanges => 'மாற்றங்களைச் சேமி';

  @override
  String get profileUpdated => 'சுயவிவரம் வெற்றிகரமாகப் புதுப்பிக்கப்பட்டது!';

  @override
  String get pleaseEnterName => 'உங்கள் பெயரை உள்ளிடவும்';

  @override
  String get appSettings => 'பயன்பாட்டு அமைப்புகள்';

  @override
  String get preferences => 'விருப்பத்தேர்வுகள்';

  @override
  String get notificationSettings => 'அறிவிப்பு அமைப்புகள்';

  @override
  String get accountAndSecurity => 'கணக்கு & பாதுகாப்பு';

  @override
  String get accountSecurity => 'கணக்குப் பாதுகாப்பு';

  @override
  String get communityAndSociety => 'சமூகம் & சொசைட்டி';

  @override
  String get switchPropertyMode => 'சொத்து முறையை மாற்று';

  @override
  String get documentLibrary => 'ஆவண நூலகம்';

  @override
  String get inviteNewMember => 'புதிய உறுப்பினரை அழை';

  @override
  String get societySettings => 'சொசைட்டி அமைப்புகள்';

  @override
  String get support => 'உதவி';

  @override
  String get helpCenter => 'உதவி மையம்';

  @override
  String get reportAnIssue => 'சிக்கலைப் புகாரளி';

  @override
  String get logOut => 'வெளியேறு';

  @override
  String get appPreferences => 'பயன்பாட்டு விருப்பத்தேர்வுகள்';

  @override
  String get appearance => 'தோற்றம்';

  @override
  String get darkMode => 'இருண்ட முறை';

  @override
  String get darkModeSubtitle => 'பயன்பாடு முழுவதும் இருண்ட தீம் இயக்கவும்';

  @override
  String get localization => 'மொழி & பகுதி';

  @override
  String get preferredCurrency => 'விருப்ப நாணயம்';

  @override
  String currentCurrency(String symbol, String code) {
    return 'தற்போது: $symbol ($code)';
  }

  @override
  String get selectCurrency => 'நாணயத்தைத் தேர்ந்தெடு';

  @override
  String get appLanguage => 'பயன்பாட்டு மொழி';

  @override
  String get selectLanguage => 'மொழியைத் தேர்ந்தெடுக்கவும்';

  @override
  String get enableNotifications => 'அறிவிப்புகளை இயக்கு';

  @override
  String get receiveReminders =>
      'வரவிருக்கும் வாடகை பற்றிய நினைவூட்டல்களைப் பெறுங்கள்';

  @override
  String get reminderTime => 'நினைவூட்டல் நேரம்';

  @override
  String get timezone => 'நேர மண்டலம்';

  @override
  String get frequency => 'அதிர்வெண்';

  @override
  String get sendTestNotification => 'சோதனை அறிவிப்பை அனுப்பு';

  @override
  String get testNotificationSent => 'சோதனை அறிவிப்பு அனுப்பப்பட்டது!';

  @override
  String get saveSettings => 'அமைப்புகளைச் சேமி';

  @override
  String get notificationSettingsUpdated =>
      'அறிவிப்பு அமைப்புகள் புதுப்பிக்கப்பட்டன!';

  @override
  String get addTransactions => 'பரிவர்த்தனையைச் சேர்';

  @override
  String get income => 'வருமானம்';

  @override
  String get expense => 'செலவு';

  @override
  String get description => 'விளக்கம்';

  @override
  String get amount => 'தொகை';

  @override
  String get date => 'தேதி';

  @override
  String get month => 'மாதம்';

  @override
  String get noTransactions => 'பரிவர்த்தனைகள் இல்லை';

  @override
  String get propertyName => 'சொத்தின் பெயர்';

  @override
  String get propertyAddress => 'சொத்தின் முகவரி';

  @override
  String get city => 'நகரம்';

  @override
  String get state => 'மாநிலம்';

  @override
  String get units => 'யூனிட்கள்';

  @override
  String get addUnit => 'யூனிட்டைச் சேர்';

  @override
  String get unitNumber => 'யூனிட் எண்';

  @override
  String get monthlyRent => 'மாத வாடகை';

  @override
  String get rentDueDate => 'வாடகை செலுத்தும் தேதி';

  @override
  String get vacant => 'காலியாக உள்ளது';

  @override
  String get occupied => 'குடியிருப்பில் உள்ளது';

  @override
  String get tenantName => 'குத்தகைதாரர் பெயர்';

  @override
  String get phoneNumber => 'தொலைபேசி எண்';

  @override
  String get moveInDate => 'குடிபுகும் தேதி';

  @override
  String get securityDeposit => 'முன்பணம் (டெபாசிட்)';

  @override
  String get rentAmount => 'வாடகைத் தொகை';

  @override
  String get annualIncrement => 'ஆண்டு உயர்வு (%)';

  @override
  String get leaseEndDate => 'ஒப்பந்த முடிவுத் தேதி';

  @override
  String get testNotificationTitle => 'சோதனை அறிவிப்பு';

  @override
  String get testNotificationBody =>
      'இது Niyan Property Management இலிருந்து வந்த சோதனை அறிவிப்பு.';

  @override
  String get language_en => 'English';

  @override
  String get language_hi => 'हिन्दी (Hindi)';

  @override
  String get language_mr => 'मराठी (Marathi)';

  @override
  String get rentals => 'வாடகைகள்';

  @override
  String get reportsAndStatements => 'அறிக்கைகள் & கணக்கு விவரங்கள்';

  @override
  String get maintenanceLog => 'பராமரிப்புப் பதிவு';

  @override
  String get allTransactions => 'அனைத்துப் பரிவர்த்தனைகள்';

  @override
  String get reports => 'அறிக்கைகள்';

  @override
  String get netProfit => 'நிகர லாபம்';

  @override
  String get expenses => 'செலவுகள்';

  @override
  String get outstandingDues => 'நிலுவைத் தொகை';

  @override
  String get depositsIn => 'பெற்ற டெபாசிட்கள்';

  @override
  String get depositsOut => 'திருப்பிய டெபாசிட்கள்';

  @override
  String get incomeVsExpenses => 'வருமானம் vs செலவு';

  @override
  String get incomeByCategory => 'வகை வாரியான வருமானம்';

  @override
  String get expensesByCategory => 'வகை வாரியான செலவுகள்';

  @override
  String get byProperty => 'சொத்து வாரியாக';

  @override
  String get exportCsv => 'CSV ஏற்றுமதி';

  @override
  String get profitLossPdf => 'லாப-நஷ்ட PDF';

  @override
  String get tenantStatements => 'குத்தகைதாரர் கணக்கு விவரங்கள்';

  @override
  String get thisMonth => 'இந்த மாதம்';

  @override
  String get lastMonth => 'கடந்த மாதம்';

  @override
  String get thisYear => 'இந்த ஆண்டு';

  @override
  String get lastYear => 'கடந்த ஆண்டு';

  @override
  String get last12Months => 'கடந்த 12 மாதங்கள்';

  @override
  String get customRange => 'தனிப்பயன்…';

  @override
  String get allProperties => 'அனைத்துச் சொத்துகள்';

  @override
  String get logTask => 'பணியைப் பதிவு செய்';

  @override
  String get documents => 'ஆவணங்கள்';

  @override
  String get upload => 'பதிவேற்று';

  @override
  String get region => 'பகுதி';

  @override
  String get upiIdForRent => 'வாடகை செலுத்த UPI ID';

  @override
  String get rentFrequency => 'வாடகை கால இடைவெளி';

  @override
  String get weekly => 'வாராந்திர';

  @override
  String get fortnightly => 'இரு வாரத்திற்கு ஒருமுறை';

  @override
  String get monthly => 'மாதாந்திர';

  @override
  String get quarterly => 'காலாண்டு';

  @override
  String get yearly => 'ஆண்டுதோறும்';

  @override
  String get leaseTermMonths => 'ஒப்பந்தக் காலம் (மாதங்கள்)';

  @override
  String get rentIncreasePercent => 'வாடகை உயர்வு %';

  @override
  String get tenancyStarted => 'குத்தகை தொடக்கம்';

  @override
  String get leaseRenewal => 'ஒப்பந்தப் புதுப்பிப்பு';

  @override
  String get nextRentIncrease => 'அடுத்த வாடகை உயர்வு';

  @override
  String get accountAndData => 'கணக்கு & தரவு';

  @override
  String get changePassword => 'கடவுச்சொல்லை மாற்று';

  @override
  String get exportMyData => 'எனது தரவை ஏற்றுமதி செய்';

  @override
  String get deleteAccount => 'கணக்கை நீக்கு';
}
