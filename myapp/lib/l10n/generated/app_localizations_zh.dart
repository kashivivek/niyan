// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => 'Niyan';

  @override
  String welcomeUser(String name) {
    return '欢迎，$name！';
  }

  @override
  String get portfolioSubtitle => '这是您今天的房产动态。';

  @override
  String get upcomingRents7Days => '即将到期的租金（7天内）';

  @override
  String get allCaughtUp => '全部处理完毕！';

  @override
  String get noUpcomingRentPayments => '没有即将到期的租金。';

  @override
  String get markReceived => '标记为已收';

  @override
  String get selectDateReceivedForEach => '请为每笔付款选择收款日期：';

  @override
  String get confirm => '确认';

  @override
  String get cancel => '取消';

  @override
  String selected(int count) {
    return '已选择 $count 项';
  }

  @override
  String paymentsRecordedSuccess(int count) {
    return '已成功记录 $count 笔付款！';
  }

  @override
  String get rent => '租金';

  @override
  String get overdue => '逾期';

  @override
  String get due => '待付';

  @override
  String get properties => '房产';

  @override
  String get occupancy => '入住率';

  @override
  String get pendingRents => '待收租金';

  @override
  String get collected => '已收';

  @override
  String get societyModeAvailable => '社区模式可用';

  @override
  String get switchToManageSociety => '切换以管理您的社区';

  @override
  String get switchButton => '切换';

  @override
  String get home => '首页';

  @override
  String get tenants => '租客';

  @override
  String get finance => '财务';

  @override
  String get alerts => '通知';

  @override
  String get settings => '设置';

  @override
  String get noTenantsFound => '未找到租客';

  @override
  String get addTenant => '添加租客';

  @override
  String get assigned => '已分配';

  @override
  String get unassigned => '未分配';

  @override
  String get addProperty => '添加房产';

  @override
  String get noPropertiesFound => '尚未添加房产。';

  @override
  String get addYourFirstProperty => '添加您的第一处房产以开始使用。';

  @override
  String get noNotifications => '暂无通知';

  @override
  String get allCaughtUpNotifications => '您已查看全部通知！';

  @override
  String get applyRentIncrease => '应用涨租';

  @override
  String get dismiss => '忽略';

  @override
  String get editProfile => '编辑资料';

  @override
  String get profileInformation => '个人资料';

  @override
  String get fullName => '姓名';

  @override
  String get emailAddress => '电子邮箱';

  @override
  String get saveChanges => '保存更改';

  @override
  String get profileUpdated => '资料已成功更新！';

  @override
  String get pleaseEnterName => '请输入您的姓名';

  @override
  String get appSettings => '应用设置';

  @override
  String get preferences => '偏好设置';

  @override
  String get notificationSettings => '通知设置';

  @override
  String get accountAndSecurity => '账户与安全';

  @override
  String get accountSecurity => '账户安全';

  @override
  String get communityAndSociety => '社区';

  @override
  String get switchPropertyMode => '切换房产模式';

  @override
  String get documentLibrary => '文档库';

  @override
  String get inviteNewMember => '邀请新成员';

  @override
  String get societySettings => '社区设置';

  @override
  String get support => '支持';

  @override
  String get helpCenter => '帮助中心';

  @override
  String get reportAnIssue => '报告问题';

  @override
  String get logOut => '退出登录';

  @override
  String get appPreferences => '应用首选项';

  @override
  String get appearance => '外观';

  @override
  String get darkMode => '深色模式';

  @override
  String get darkModeSubtitle => '在整个应用中启用深色主题';

  @override
  String get localization => '语言和地区';

  @override
  String get preferredCurrency => '首选货币';

  @override
  String currentCurrency(String symbol, String code) {
    return '当前：$symbol（$code）';
  }

  @override
  String get selectCurrency => '选择货币';

  @override
  String get appLanguage => '应用语言';

  @override
  String get selectLanguage => '选择语言';

  @override
  String get enableNotifications => '启用通知';

  @override
  String get receiveReminders => '接收即将到期租金的提醒';

  @override
  String get reminderTime => '提醒时间';

  @override
  String get timezone => '时区';

  @override
  String get frequency => '频率';

  @override
  String get sendTestNotification => '发送测试通知';

  @override
  String get testNotificationSent => '测试通知已发送！';

  @override
  String get saveSettings => '保存设置';

  @override
  String get notificationSettingsUpdated => '通知设置已更新！';

  @override
  String get addTransactions => '添加交易';

  @override
  String get income => '收入';

  @override
  String get expense => '支出';

  @override
  String get description => '描述';

  @override
  String get amount => '金额';

  @override
  String get date => '日期';

  @override
  String get month => '月份';

  @override
  String get noTransactions => '未找到交易';

  @override
  String get propertyName => '房产名称';

  @override
  String get propertyAddress => '房产地址';

  @override
  String get city => '城市';

  @override
  String get state => '省/州';

  @override
  String get units => '单元';

  @override
  String get addUnit => '添加单元';

  @override
  String get unitNumber => '单元号';

  @override
  String get monthlyRent => '月租金';

  @override
  String get rentDueDate => '租金到期日';

  @override
  String get vacant => '空置';

  @override
  String get occupied => '已入住';

  @override
  String get tenantName => '租客姓名';

  @override
  String get phoneNumber => '电话号码';

  @override
  String get moveInDate => '入住日期';

  @override
  String get securityDeposit => '押金';

  @override
  String get rentAmount => '租金金额';

  @override
  String get annualIncrement => '年涨幅（%）';

  @override
  String get leaseEndDate => '租约到期日';

  @override
  String get testNotificationTitle => '测试通知';

  @override
  String get testNotificationBody => '这是来自 Niyan Property Management 的测试通知。';

  @override
  String get language_en => 'English';

  @override
  String get language_hi => 'हिन्दी (Hindi)';

  @override
  String get language_mr => 'मराठी (Marathi)';

  @override
  String get rentals => '租赁';

  @override
  String get reportsAndStatements => '报表与对账单';

  @override
  String get maintenanceLog => '维修记录';

  @override
  String get allTransactions => '全部交易';

  @override
  String get reports => '报表';

  @override
  String get netProfit => '净利润';

  @override
  String get expenses => '支出';

  @override
  String get outstandingDues => '未付款项';

  @override
  String get depositsIn => '收到押金';

  @override
  String get depositsOut => '退还押金';

  @override
  String get incomeVsExpenses => '收入与支出';

  @override
  String get incomeByCategory => '按类别收入';

  @override
  String get expensesByCategory => '按类别支出';

  @override
  String get byProperty => '按房产';

  @override
  String get exportCsv => '导出 CSV';

  @override
  String get profitLossPdf => '损益表 PDF';

  @override
  String get tenantStatements => '租客对账单';

  @override
  String get thisMonth => '本月';

  @override
  String get lastMonth => '上月';

  @override
  String get thisYear => '今年';

  @override
  String get lastYear => '去年';

  @override
  String get last12Months => '近 12 个月';

  @override
  String get customRange => '自定义…';

  @override
  String get allProperties => '全部房产';

  @override
  String get logTask => '记录任务';

  @override
  String get documents => '文档';

  @override
  String get upload => '上传';

  @override
  String get region => '地区';

  @override
  String get upiIdForRent => '用于收租的 UPI ID';

  @override
  String get rentFrequency => '租金周期';

  @override
  String get weekly => '每周';

  @override
  String get fortnightly => '每两周';

  @override
  String get monthly => '每月';

  @override
  String get quarterly => '每季度';

  @override
  String get yearly => '每年';

  @override
  String get leaseTermMonths => '租期（月）';

  @override
  String get rentIncreasePercent => '涨租比例 %';

  @override
  String get tenancyStarted => '租期开始';

  @override
  String get leaseRenewal => '续约';

  @override
  String get nextRentIncrease => '下次涨租';

  @override
  String get accountAndData => '账户与数据';

  @override
  String get changePassword => '修改密码';

  @override
  String get exportMyData => '导出我的数据';

  @override
  String get deleteAccount => '删除账户';
}
