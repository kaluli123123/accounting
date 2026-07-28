// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appTitle => '记账';

  @override
  String get categoryDialogCancel => '取消';

  @override
  String get categoryDialogAdd => '添加';

  @override
  String get categoryDialogDelete => '删除';

  @override
  String get categoryNameFieldHint => '分类名称';

  @override
  String get categoryNameRequiredError => '请输入分类名称';

  @override
  String get categoryAddLevel1Title => '新增一级分类';

  @override
  String get categoryAddLevel2Title => '新增二级分类';

  @override
  String get categoryDeleteLevel1Title => '删除一级分类';

  @override
  String categoryDeleteLevel1Message(String name) {
    return '确定要删除「$name」吗？其下的二级分类也会一并删除。';
  }

  @override
  String get categoryDeleteLevel2Title => '删除二级分类';

  @override
  String categoryDeleteLevel2Message(String name) {
    return '确定要删除「$name」吗？';
  }

  @override
  String categoryAddedLevel1Snackbar(String name) {
    return '已新增一级分类「$name」';
  }

  @override
  String categoryDeletedLevel1Snackbar(String name) {
    return '已删除一级分类「$name」';
  }

  @override
  String categoryAddedLevel2Snackbar(String name) {
    return '已新增二级分类「$name」';
  }

  @override
  String categoryDeletedLevel2Snackbar(String name) {
    return '已删除二级分类「$name」';
  }

  @override
  String get categoryEmptyStateMessage => '还没有分类，点击上方「+ 一级分类」创建第一个';

  @override
  String get categoryEditModeEnter => '编辑';

  @override
  String get categoryEditModeExit => '完成';

  @override
  String get screenshotSuggestionMessage => '检测到最新截图，用它记一笔？';

  @override
  String get screenshotSuggestionUseAction => '使用';

  @override
  String get screenshotSuggestionAttachedLabel => '已附截图';

  @override
  String get screenshotDetectionSettingTitle => '自动检测截图';

  @override
  String get screenshotDetectionSettingSubtitle => '回到 App 时自动提示使用最新截图记账';

  @override
  String get accountManagementPageTitle => '账户管理';

  @override
  String get accountAddButtonLabel => '+ 新增账户';

  @override
  String get accountAddDialogTitle => '新增账户';

  @override
  String get accountDialogCancel => '取消';

  @override
  String get accountDialogAdd => '添加';

  @override
  String get accountNameFieldHint => '账户名称';

  @override
  String get accountNameRequiredError => '请输入账户名称';

  @override
  String get accountInitialBalanceFieldHint => '初始余额(可选，默认 0)';

  @override
  String get accountInitialBalanceInvalidError => '请输入有效的金额';

  @override
  String get accountKindLabelCash => '现金';

  @override
  String get accountKindLabelChecking => '储蓄卡';

  @override
  String get accountKindLabelCreditCard => '信用卡';

  @override
  String accountAddedSnackbar(String name) {
    return '已新增账户「$name」';
  }

  @override
  String get accountEmptyStateMessage => '还没有账户，点击下方按钮创建第一个';

  @override
  String accountLoadErrorMessage(String error) {
    return '账户加载失败：$error';
  }

  @override
  String get accountDialogSave => '保存';

  @override
  String get accountAdjustBalanceDialogTitle => '修改余额';

  @override
  String get accountNewBalanceFieldHint => '新余额';

  @override
  String accountBalanceUpdatedSnackbar(String name, String balance) {
    return '$name 余额已更新为 ¥$balance';
  }

  @override
  String get accountUnknownOperatorLabel => '未知用户';

  @override
  String get balanceAdjustmentHistoryPageTitle => '余额调整记录';

  @override
  String get balanceAdjustmentHistoryEmptyMessage => '还没有余额调整记录';

  @override
  String balanceAdjustmentHistoryLoadErrorMessage(String error) {
    return '加载失败：$error';
  }

  @override
  String balanceAdjustmentDetailLine(
    String previous,
    String next,
    String operator,
  ) {
    return '$previous -> $next · $operator';
  }

  @override
  String get entryInvalidAmountError => '请输入有效的金额';

  @override
  String get entryCategoryRequiredError => '请先选择分类';

  @override
  String get entryAccountRequiredError => '请先选择账户';

  @override
  String get entrySameAccountError => '转出和转入账户不能相同';

  @override
  String get entryToAccountFieldLabel => '转入账户';

  @override
  String get entryToAccountPlaceholder => '请选择转入账户';

  @override
  String get budgetAddButtonLabel => '+ 新增预算';

  @override
  String get budgetAddDialogTitle => '新增预算';

  @override
  String get budgetEditDialogTitle => '修改预算额度';

  @override
  String get budgetAmountFieldHint => '预算额度';

  @override
  String get budgetCategoryRequiredError => '请先选择分类';

  @override
  String get budgetAmountInvalidError => '请输入有效的预算额度';

  @override
  String get budgetDialogCancel => '取消';

  @override
  String get budgetDialogSave => '保存';

  @override
  String get budgetDialogDelete => '删除';

  @override
  String get budgetDeleteConfirmTitle => '删除预算';

  @override
  String budgetDeleteConfirmMessage(String category) {
    return '确定要删除「$category」的预算吗？';
  }

  @override
  String get budgetEmptyStateMessage => '还没有预算，点击下方按钮新增第一个';

  @override
  String budgetLoadErrorMessage(String error) {
    return '预算加载失败：$error';
  }

  @override
  String get budgetOverLimitLabel => '已超支';

  @override
  String budgetSpentOfLimit(String spent, String limit) {
    return '¥ $spent / $limit';
  }

  @override
  String get homeEmptyTransactionsMessage => '这段时间还没有交易记录';

  @override
  String homeLoadErrorMessage(String error) {
    return '加载失败：$error';
  }

  @override
  String get transactionTypeTransferLabel => '转账';

  @override
  String get reportsCustomRangeLabel => '自定义';

  @override
  String reportsLoadErrorMessage(String error) {
    return '加载失败：$error';
  }

  @override
  String get reportsNoExpenseMessage => '这段时间还没有支出记录';

  @override
  String get excelExportPageTitle => '导出 Excel';

  @override
  String get excelExportRangeSectionTitle => '选择时间范围';

  @override
  String get excelExportRangeWeekLabel => '周';

  @override
  String get excelExportRangeMonthLabel => '月';

  @override
  String get excelExportRangeQuarterLabel => '季度';

  @override
  String get excelExportRangeYearLabel => '年';

  @override
  String get excelExportRangeCustomLabel => '自定义';

  @override
  String get excelExportPickCustomRangeLabel => '选择日期范围';

  @override
  String get excelExportDataSectionTitle => '选择要导出的数据';

  @override
  String get excelExportTransactionsLabel => '流水';

  @override
  String get excelExportBudgetsLabel => '预算';

  @override
  String get excelExportBalanceLabel => '余额';

  @override
  String get excelExportSelectAtLeastOneError => '请至少选择一项要导出的数据';

  @override
  String get excelExportButtonLabel => '导出';

  @override
  String excelExportFailedMessage(String error) {
    return '导出失败：$error';
  }

  @override
  String get settingsDataTransferTitle => '数据导入 / 导出';

  @override
  String get settingsDataTransferSubtitle => 'CSV / Excel 导入导出，支持批次回滚';

  @override
  String get csvTransferPageTitle => '数据导入 / 导出';

  @override
  String get csvImportSectionTitle => '导入 CSV / Excel';

  @override
  String get csvSelectFileButton => '选择 CSV 文件';

  @override
  String get excelSelectFileButton => '选择 Excel 文件';

  @override
  String csvPreviewSummary(
    int total,
    int importable,
    int duplicates,
    int failed,
  ) {
    return '共 $total 行 · 可导入 $importable · 重复 $duplicates · 失败 $failed';
  }

  @override
  String csvConfirmImportButton(int count) {
    return '确认导入 $count 笔';
  }

  @override
  String csvImportSuccess(int count) {
    return '已导入 $count 笔交易';
  }

  @override
  String csvOperationFailed(String error) {
    return '操作失败：$error';
  }

  @override
  String get csvRecentBatchesTitle => '最近导入';

  @override
  String get csvNoBatchesMessage => '还没有可回滚的导入批次';

  @override
  String csvBatchSummary(String date, int count) {
    return '$date · $count 笔';
  }

  @override
  String get csvRollbackTooltip => '撤销这次导入';

  @override
  String get csvRollbackDialogTitle => '撤销导入';

  @override
  String csvRollbackDialogMessage(int count) {
    return '将删除这次导入的 $count 笔交易，并恢复相关账户余额。';
  }

  @override
  String get csvRollbackConfirmButton => '确认撤销';

  @override
  String get csvRollbackSuccess => '已撤销这次导入';

  @override
  String get csvExportSectionTitle => '导出 CSV';

  @override
  String get csvExportButton => '导出并分享 CSV';

  @override
  String get csvOpenExcelExport => '需要预算和余额记录？导出 Excel';

  @override
  String csvIssueLine(int row, String message) {
    return '第 $row 行：$message';
  }

  @override
  String csvIssueMissingHeaders(String value) {
    return '缺少必要列：$value';
  }

  @override
  String get csvIssueInvalidColumnCount => '列数与表头不一致';

  @override
  String csvIssueInvalidDate(String value) {
    return '日期无效：$value';
  }

  @override
  String csvIssueInvalidType(String value) {
    return '交易类型无效：$value';
  }

  @override
  String csvIssueInvalidAmount(String value) {
    return '金额必须是大于 0 的数字：$value';
  }

  @override
  String get csvIssueInvalidCurrency => '币种代码不能为空';

  @override
  String csvIssueCurrencyMismatch(String value) {
    return '交易币种 $value 与所选账户币种不一致';
  }

  @override
  String get csvIssueMissingCategory => '支出或收入缺少分类';

  @override
  String csvIssueUnknownCategory(String value) {
    return '找不到分类：$value';
  }

  @override
  String csvIssueAmbiguousCategory(String value) {
    return '分类名称不唯一：$value';
  }

  @override
  String get csvIssueMissingAccount => '缺少账户';

  @override
  String csvIssueUnknownAccount(String value) {
    return '找不到账户：$value';
  }

  @override
  String csvIssueAmbiguousAccount(String value) {
    return '账户名称不唯一：$value';
  }

  @override
  String get csvIssueSameTransferAccount => '转出和转入账户不能相同';

  @override
  String get settingsSecuritySectionTitle => '本地安全';

  @override
  String get appLockSettingTitle => '生物识别锁';

  @override
  String get appLockSettingSubtitle => '离开 App 后锁定，使用生物识别或设备密码解锁';

  @override
  String get appLockUnsupportedMessage => '当前设备未设置可用的生物识别或设备密码';

  @override
  String get appLockReason => '验证身份以访问记账数据';

  @override
  String get appLockScreenTitle => '记账数据已锁定';

  @override
  String get appLockScreenMessage => '请验证身份后继续使用';

  @override
  String get appLockUnlockButton => '解锁';

  @override
  String get appLockAuthenticationFailed => '身份验证失败，请重试';

  @override
  String get appLockLoadFailed => '无法读取本地安全设置，账本内容已暂时隐藏';

  @override
  String get appLockRetryButton => '重新读取';

  @override
  String get raspSettingTitle => '运行环境保护';

  @override
  String get raspStatusStarting => '正在启动安全检测';

  @override
  String get raspStatusUnsupported => '当前平台不支持移动端风险检测';

  @override
  String get raspStatusFailed => '安全检测未能启动';

  @override
  String get raspStatusNormal => '未检测到风险';

  @override
  String raspStatusIssues(int count) {
    return '检测到 $count 项环境风险';
  }

  @override
  String raspWarningMessage(int count) {
    return '检测到 $count 项高风险环境信号，请在设置中查看';
  }

  @override
  String get raspWarningDismiss => '关闭安全提示';

  @override
  String get raspDetailsTitle => '运行环境详情';

  @override
  String get raspDetailsMessage => '这些信号不会删除数据或强制退出 App，请确认设备环境可信后再处理敏感财务信息。';

  @override
  String get raspThreatHooks => '检测到动态注入或 Hook 工具';

  @override
  String get raspThreatDebugger => '检测到调试器';

  @override
  String get raspThreatNoPasscode => '设备未设置锁屏密码';

  @override
  String get raspThreatSimulator => 'App 正在模拟器中运行';

  @override
  String get raspThreatAppIntegrity => 'App 完整性校验异常';

  @override
  String get raspThreatObfuscation => '发布包未启用代码混淆';

  @override
  String get raspThreatDeviceBinding => '设备绑定状态异常';

  @override
  String get raspThreatUnofficialStore => 'App 来自未认可的安装来源';

  @override
  String get raspThreatPrivilegedAccess => '设备存在 root 或越狱风险';

  @override
  String get raspThreatSecureHardware => '设备缺少可用的安全硬件';

  @override
  String get raspThreatSystemVpn => '设备正在使用系统 VPN';

  @override
  String get raspThreatDeveloperMode => '设备已开启开发者模式';

  @override
  String get raspThreatAdb => '设备已开启 ADB';

  @override
  String get raspThreatMalware => '检测到可疑应用或恶意软件';

  @override
  String get raspThreatScreenRecording => '检测到屏幕录制';

  @override
  String get raspThreatMultipleInstances => '检测到 App 多开';

  @override
  String get raspThreatInsecureWifi => '当前 Wi-Fi 环境不安全';

  @override
  String get raspThreatTimeSpoofing => '设备时间可能被篡改';

  @override
  String get raspThreatLocationSpoofing => '设备位置可能被篡改';

  @override
  String get raspThreatAutomation => '检测到自动化控制环境';

  @override
  String get accountOwnershipFieldLabel => '账户归属';

  @override
  String get accountOwnerIndividualLabel => '个人账户';

  @override
  String get accountOwnerSharedLabel => '共同账户';

  @override
  String get accountOwnershipDialogTitle => '修改账户归属';

  @override
  String accountKindAndOwner(String kind, String owner) {
    return '$kind · $owner';
  }

  @override
  String accountOwnershipUpdatedSnackbar(String name, String owner) {
    return '已将「$name」设为$owner';
  }

  @override
  String get familySharedLedgerTitle => '共同账本';

  @override
  String get familySharedLedgerDescription =>
      '共同账本按账户归属隔离。共同账户的流水会显示在这里；成员邀请与跨设备同步将在 Firebase 配置后启用。';

  @override
  String get familyManageAccountsButton => '管理账户归属';

  @override
  String familySharedAccountsTitle(int count) {
    return '共同账户（$count）';
  }

  @override
  String get familyNoSharedAccountsMessage =>
      '还没有共同账户。进入账户管理，将需要共同查看的账户归属改为「共同账户」。';

  @override
  String get familyRecentTransactionsTitle => '最近 90 天共同流水';

  @override
  String get familyNoSharedTransactionsMessage => '共同账户最近 90 天没有流水';

  @override
  String get familyUnknownAccountLabel => '未知账户';

  @override
  String familyTransferAccountLine(String from, String to) {
    return '$from -> $to';
  }

  @override
  String familyTransactionDetailLine(String account, String date) {
    return '$account · $date';
  }

  @override
  String get transactionTypeExpenseLabel => '支出';

  @override
  String get transactionTypeIncomeLabel => '收入';

  @override
  String get transactionTypeBalanceAdjustmentLabel => '余额调整';

  @override
  String get settingsPlanningTitle => '记账模板与现金流计划';

  @override
  String get settingsPlanningSubtitle => '常用记账预填、周期收支与单次计划';

  @override
  String get planningPageTitle => '模板与计划';

  @override
  String get planningTemplatesTab => '记账模板';

  @override
  String get planningRulesTab => '现金流计划';

  @override
  String get templateExplanation => '模板只预填记账表单，使用后仍需检查并手动保存。';

  @override
  String get templateAddButton => '新增模板';

  @override
  String get templateEmptyMessage => '还没有记账模板';

  @override
  String get templateUseButton => '使用模板';

  @override
  String get templateAddDialogTitle => '新增记账模板';

  @override
  String get templateEditDialogTitle => '编辑记账模板';

  @override
  String get cashFlowRuleExplanation =>
      '计划只参与预测，默认不会自动生成正式交易。单次计划可用于保险、旅行等不规则支出。';

  @override
  String get cashFlowRuleAddButton => '新增计划';

  @override
  String get cashFlowRuleEmptyMessage => '还没有现金流计划';

  @override
  String get cashFlowRuleAddDialogTitle => '新增现金流计划';

  @override
  String get cashFlowRuleEditDialogTitle => '编辑现金流计划';

  @override
  String get planningNameFieldLabel => '名称';

  @override
  String get planningTypeFieldLabel => '收支类型';

  @override
  String get planningAmountFieldLabel => '金额';

  @override
  String get planningAccountFieldLabel => '账户';

  @override
  String get planningFromAccountFieldLabel => '转出账户';

  @override
  String get planningToAccountFieldLabel => '转入账户';

  @override
  String get planningCategoryFieldLabel => '分类';

  @override
  String get planningFrequencyFieldLabel => '频率';

  @override
  String get planningStartDateFieldLabel => '首次或单次发生日期';

  @override
  String get planningMerchantFieldLabel => '商家（可选）';

  @override
  String get planningNoteFieldLabel => '备注（可选）';

  @override
  String get planningRequiredFieldsError => '请填写名称、有效金额、账户和分类';

  @override
  String get planningTransferCurrencyMismatchError => '转出和转入账户的币种必须一致';

  @override
  String planningOperationFailed(String error) {
    return '操作失败：$error';
  }

  @override
  String get planningEditTooltip => '编辑';

  @override
  String templateDetailLine(String type, String account, String amount) {
    return '$type · $account · $amount';
  }

  @override
  String cashFlowRuleDetailLine(
    String type,
    String frequency,
    String date,
    String amount,
  ) {
    return '$type · $frequency · $date · $amount';
  }

  @override
  String get cashFlowFrequencyOnce => '单次';

  @override
  String get cashFlowFrequencyWeekly => '每周';

  @override
  String get cashFlowFrequencyMonthly => '每月';

  @override
  String get cashFlowFrequencyYearly => '每年';

  @override
  String get budgetMonthlySectionTitle => '本月预算';

  @override
  String get cashFlowForecastSectionTitle => '未来 30 天现金流';

  @override
  String get cashFlowManageRulesButton => '管理计划';

  @override
  String get cashFlowNoUpcomingRulesMessage => '未来 30 天没有启用的计划，暂不生成预测数字。';

  @override
  String cashFlowCurrencyForecastTitle(String currency) {
    return '$currency 预测';
  }

  @override
  String cashFlowForecastSummary(
    String current,
    String income,
    String expense,
    String projected,
  ) {
    return '当前余额 $current；计划收入 $income；计划支出 $expense；30 天后预计 $projected';
  }

  @override
  String get navigationHome => '首页';

  @override
  String get navigationReports => '报表';

  @override
  String get navigationBudget => '预算';

  @override
  String get navigationShared => '共享';

  @override
  String get navigationSettings => '设置';

  @override
  String loginFailedMessage(String error) {
    return '登录失败：$error';
  }

  @override
  String get loginWelcomeTitle => '欢迎回来';

  @override
  String get loginWelcomeSubtitle => '记录自己的生活，也可以和家人、朋友一起记。';

  @override
  String get loginEmailFieldLabel => '邮箱';

  @override
  String get loginEmailFieldHint => 'you@example.com';

  @override
  String get loginPasswordFieldLabel => '密码';

  @override
  String get loginPasswordFieldHint => '至少 8 位';

  @override
  String get loginPrivacyNotice => '登录即表示同意隐私政策';

  @override
  String get loginButton => '登录';

  @override
  String get loginDebugAccountHint => '已预填测试账号，直接点「登录」即可（仅 debug 构建可用）';

  @override
  String get loginOtherMethodsLabel => '其他方式';

  @override
  String get loginProviderApple => 'Apple';

  @override
  String get loginProviderGoogle => 'Google';

  @override
  String get loginProviderFacebook => 'Facebook';

  @override
  String get loginProviderX => 'X';

  @override
  String get loginProviderWeChat => '微信';

  @override
  String get loginOfflineButton => '先离线使用';

  @override
  String get loginSyncHint => '配置 Firebase 并登录后，可跨设备同步个人与共同账本';

  @override
  String get periodWeekLabel => '周';

  @override
  String get periodMonthLabel => '月';

  @override
  String get periodQuarterLabel => '季度';

  @override
  String get periodYearLabel => '年';

  @override
  String reportsDateRange(String start, String end) {
    return '$start - $end';
  }

  @override
  String reportsYearPeriod(int year) {
    return '$year 年';
  }

  @override
  String reportsQuarterPeriod(int year, int quarter) {
    return '$year 年第 $quarter 季度';
  }

  @override
  String reportsMonthPeriod(int year, int month) {
    return '$year 年 $month 月';
  }

  @override
  String get reportsTotalExpenseLabel => '支出总额';

  @override
  String get reportsBudgetRemainingLabel => '预算剩余（本月）';

  @override
  String reportsCategoryAmountShare(String amount, String share) {
    return '$amount · $share%';
  }

  @override
  String get reportsBalanceChangeTitle => '余额变化';

  @override
  String get reportsViewBalanceHistoryButton => '查看修改记录';

  @override
  String reportsBalanceChangeSummary(String transactions, String adjustments) {
    return '本月交易变化 $transactions · 手动调整 $adjustments';
  }

  @override
  String get settingsSignedOutLabel => '未登录';

  @override
  String settingsDemoSessionLabel(String label) {
    return '$label · 演示账号（本地模拟）';
  }

  @override
  String get settingsOfflineSessionLabel => '离线模式，未跨设备同步';

  @override
  String settingsSignedInSessionLabel(String label) {
    return '$label · 已登录';
  }

  @override
  String get settingsLedgerTitle => '我的记账本';

  @override
  String get settingsAppearanceSection => '外观';

  @override
  String get settingsThemeSystem => '跟随系统';

  @override
  String get settingsThemeLight => '浅色';

  @override
  String get settingsThemeDark => '深色';

  @override
  String get settingsAccountingSection => '记账与分类';

  @override
  String get settingsCategoryManagementTitle => '分类管理';

  @override
  String settingsCategoryCount(int categories, int subcategories) {
    return '一级 $categories 个 · 二级 $subcategories 个';
  }

  @override
  String get settingsAccountManagementTitle => '账户管理';

  @override
  String get settingsAccountManagementSubtitle => '余额、类型与个人/共同归属';

  @override
  String get settingsDataPrivacySection => '数据与隐私';

  @override
  String get settingsUsageSection => '使用方式';

  @override
  String get settingsOfflineAccountingTitle => '手动离线记账';

  @override
  String get settingsOfflineAccountingSubtitle => '无网络也可以继续记录';

  @override
  String get settingsEnabledLabel => '已启用';

  @override
  String get settingsOcrTitle => '图片/PDF 结构化预填';

  @override
  String get settingsOcrUnavailableSubtitle => 'Firebase AI 尚未配置，不会自动写入交易';

  @override
  String get settingsRequiresFirebaseLabel => '需配置';

  @override
  String get settingsOcrConfigurationMessage =>
      'Firebase 项目尚未配置。OCR 启用后也只会预填表单，必须由您检查并手动保存。';

  @override
  String get settingsBankSyncTitle => '银行账户同步';

  @override
  String get settingsBankSyncSubtitle => '本产品不提供此功能';

  @override
  String get settingsNotProvidedLabel => '不提供';

  @override
  String get settingsAboutSection => '关于';

  @override
  String get settingsDataAutonomyTitle => '隐私与数据自主权';

  @override
  String get settingsDataAutonomySubtitle => '导入、导出和回滚自己的账本数据';

  @override
  String get settingsSignOutTitle => '退出当前账号';

  @override
  String get settingsSignOutSubtitle => '本地数据不会被自动删除';

  @override
  String get categoryManagementPageTitle => '分类管理';

  @override
  String categoryLoadErrorMessage(String error) {
    return '分类加载失败：$error';
  }

  @override
  String get categoryManagementDescription => '设置和记账使用同一套一级/二级分类。';

  @override
  String get categoryMyCategoriesTitle => '我的分类';

  @override
  String get categoryAddLevel1Button => '+ 一级分类';

  @override
  String get categoryAddLevel2Button => '+ 二级分类';

  @override
  String get categorySharingDescription => '个人账户与共同账户的交易使用同一套分类规则。';

  @override
  String get categoryPickerTitle => '选择分类';

  @override
  String get categoryUnknownLabel => '未知分类';

  @override
  String get entryInvalidExpressionError => '请输入正确的金额表达式';

  @override
  String get entrySavedSnackbar => '已保存这笔记账';

  @override
  String get entryAccountCurrencyMismatchError => '所选账户币种必须一致，且要与交易币种相同';

  @override
  String get entrySheetTitle => '记一笔';

  @override
  String get entryCategoryFieldLabel => '分类';

  @override
  String get entryCategoryPlaceholder => '请选择分类';

  @override
  String get entryAccountFieldLabel => '账户';

  @override
  String get entryAccountPlaceholder => '请选择账户';

  @override
  String get entryMerchantFieldLabel => '商家';

  @override
  String get entryNoMerchantPlaceholder => '无商家';

  @override
  String get entryDateFieldLabel => '日期';

  @override
  String get entryNoteFieldLabel => '备注';

  @override
  String get entryOptionalHint => '可选';

  @override
  String get entryDialogConfirm => '确定';

  @override
  String get homeSelectDateRange => '选择日期范围';

  @override
  String get homeTodayLabel => '今天';

  @override
  String get homeYesterdayLabel => '昨天';

  @override
  String get homeTransactionsTitle => '交易流水';

  @override
  String homeTransactionMeta(String date, String category) {
    return '$date · $category';
  }

  @override
  String get homeAccountBalancesTitle => '账户余额（按币种）';

  @override
  String get homeNoAccountsBalanceMessage => '还没有账户余额';

  @override
  String get seedAccountCash => '现金钱包';

  @override
  String get seedAccountCreditCard => '信用卡';

  @override
  String get seedAccountChecking => '银行卡账本';

  @override
  String get seedCategoryFood => '食品酒水';

  @override
  String get seedCategoryTransport => '行车交通';

  @override
  String get seedCategoryHousing => '居家物业';

  @override
  String get seedCategoryCommunication => '交流通讯';

  @override
  String get seedCategoryClothing => '衣服饰品';

  @override
  String get seedCategoryEntertainment => '休闲娱乐';

  @override
  String get seedCategoryHealth => '医疗保健';

  @override
  String get seedCategoryEducation => '学习进修';

  @override
  String get seedSubcategoryFoodMeal => '早餐晚餐';

  @override
  String get seedSubcategoryFoodDrink => '烟酒茶';

  @override
  String get seedSubcategoryFoodSnack => '水果零食';

  @override
  String get seedSubcategoryFoodOther => '其他支出';

  @override
  String get seedSubcategoryTransportBus => '公交地铁';

  @override
  String get seedSubcategoryTransportTaxi => '打车租车';

  @override
  String get seedSubcategoryTransportFuel => '加油';

  @override
  String get seedSubcategoryTransportParking => '停车';

  @override
  String get seedSubcategoryHousingRent => '房租';

  @override
  String get seedSubcategoryHousingUtility => '水电煤';

  @override
  String get seedSubcategoryHousingDaily => '日常用品';

  @override
  String get seedSubcategoryHousingRepair => '维修保养';

  @override
  String get seedSubcategoryCommunicationPhone => '手机话费';

  @override
  String get seedSubcategoryCommunicationInternet => '上网费';

  @override
  String get seedSubcategoryCommunicationSocial => '社交聚会';

  @override
  String get seedSubcategoryCommunicationGift => '礼物请客';

  @override
  String get seedSubcategoryClothingWear => '衣服鞋帽';

  @override
  String get seedSubcategoryClothingBeauty => '美容美发';

  @override
  String get seedSubcategoryClothingAccessory => '饰品';

  @override
  String get seedSubcategoryClothingCare => '洗护';

  @override
  String get seedSubcategoryEntertainmentMovie => '电影演出';

  @override
  String get seedSubcategoryEntertainmentGame => '游戏';

  @override
  String get seedSubcategoryEntertainmentTravel => '旅行';

  @override
  String get seedSubcategoryEntertainmentSport => '运动';

  @override
  String get seedSubcategoryHealthMedicine => '买药';

  @override
  String get seedSubcategoryHealthClinic => '看病';

  @override
  String get seedSubcategoryHealthInsurance => '保险';

  @override
  String get seedSubcategoryHealthCare => '保健';

  @override
  String get seedSubcategoryEducationBook => '书籍';

  @override
  String get seedSubcategoryEducationCourse => '课程';

  @override
  String get seedSubcategoryEducationTraining => '培训';

  @override
  String get seedSubcategoryEducationExam => '考试';

  @override
  String get loginFailedGeneric => '登录未完成，请检查网络或 Firebase 配置后重试';

  @override
  String get accountLocalOperatorLabel => '本地用户';

  @override
  String get authAnonymousUserLabel => '匿名用户';

  @override
  String get authUnknownUserLabel => '未知用户';

  @override
  String get fileTypeCsvLabel => 'CSV 文件';

  @override
  String get fileTypeExcelLabel => 'Excel 文件';

  @override
  String get structuredBackupDescription =>
      '完整备份包含账户、分类、流水、预算、余额审计、模板与现金流计划，使用稳定 JSON 结构便于迁移。';

  @override
  String get structuredBackupButton => '导出完整结构化备份';
}
