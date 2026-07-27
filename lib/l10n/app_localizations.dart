import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// 应用名称，显示在系统任务列表/标题栏
  ///
  /// In zh, this message translates to:
  /// **'记账'**
  String get appTitle;

  /// 分类新增/删除弹窗的取消按钮
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get categoryDialogCancel;

  /// 分类新增弹窗的确认按钮
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get categoryDialogAdd;

  /// 分类删除确认弹窗的确认按钮
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get categoryDialogDelete;

  /// 新增一级/二级分类输入框的占位提示
  ///
  /// In zh, this message translates to:
  /// **'分类名称'**
  String get categoryNameFieldHint;

  /// 新增分类时名称为空的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请输入分类名称'**
  String get categoryNameRequiredError;

  /// 新增一级分类弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'新增一级分类'**
  String get categoryAddLevel1Title;

  /// 新增二级分类弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'新增二级分类'**
  String get categoryAddLevel2Title;

  /// 删除一级分类确认弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'删除一级分类'**
  String get categoryDeleteLevel1Title;

  /// 删除一级分类前的确认提示，会连带删除其下二级分类
  ///
  /// In zh, this message translates to:
  /// **'确定要删除「{name}」吗？其下的二级分类也会一并删除。'**
  String categoryDeleteLevel1Message(String name);

  /// 删除二级分类确认弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'删除二级分类'**
  String get categoryDeleteLevel2Title;

  /// 删除二级分类前的确认提示
  ///
  /// In zh, this message translates to:
  /// **'确定要删除「{name}」吗？'**
  String categoryDeleteLevel2Message(String name);

  /// 新增一级分类成功后的提示
  ///
  /// In zh, this message translates to:
  /// **'已新增一级分类「{name}」'**
  String categoryAddedLevel1Snackbar(String name);

  /// 删除一级分类成功后的提示
  ///
  /// In zh, this message translates to:
  /// **'已删除一级分类「{name}」'**
  String categoryDeletedLevel1Snackbar(String name);

  /// 新增二级分类成功后的提示
  ///
  /// In zh, this message translates to:
  /// **'已新增二级分类「{name}」'**
  String categoryAddedLevel2Snackbar(String name);

  /// 删除二级分类成功后的提示
  ///
  /// In zh, this message translates to:
  /// **'已删除二级分类「{name}」'**
  String categoryDeletedLevel2Snackbar(String name);

  /// 一级分类列表为空时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'还没有分类，点击上方「+ 一级分类」创建第一个'**
  String get categoryEmptyStateMessage;

  /// 进入编辑模式(显示删除/可拖拽排序)的按钮文案
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get categoryEditModeEnter;

  /// 退出编辑模式的按钮文案
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get categoryEditModeExit;

  /// 全局悬浮提示卡片的主文案，提示用户使用刚检测到的截图
  ///
  /// In zh, this message translates to:
  /// **'检测到最新截图，用它记一笔？'**
  String get screenshotSuggestionMessage;

  /// 悬浮提示卡片的"使用"按钮文案，点击后打开记一笔弹窗并附上该截图
  ///
  /// In zh, this message translates to:
  /// **'使用'**
  String get screenshotSuggestionUseAction;

  /// 记一笔弹窗顶部拍照按钮在已附加截图后显示的文案
  ///
  /// In zh, this message translates to:
  /// **'已附截图'**
  String get screenshotSuggestionAttachedLabel;

  /// 设置页数据与隐私分区的开关标题，控制是否在返回 App 时自动检测最新截图
  ///
  /// In zh, this message translates to:
  /// **'自动检测截图'**
  String get screenshotDetectionSettingTitle;

  /// 自动检测截图开关下方的说明文字
  ///
  /// In zh, this message translates to:
  /// **'回到 App 时自动提示使用最新截图记账'**
  String get screenshotDetectionSettingSubtitle;

  /// 账户管理页标题
  ///
  /// In zh, this message translates to:
  /// **'账户管理'**
  String get accountManagementPageTitle;

  /// 账户管理页新增账户按钮文案
  ///
  /// In zh, this message translates to:
  /// **'+ 新增账户'**
  String get accountAddButtonLabel;

  /// 新增账户弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'新增账户'**
  String get accountAddDialogTitle;

  /// 账户弹窗的取消按钮
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get accountDialogCancel;

  /// 新增账户弹窗的确认按钮
  ///
  /// In zh, this message translates to:
  /// **'添加'**
  String get accountDialogAdd;

  /// 新增账户输入框的占位提示
  ///
  /// In zh, this message translates to:
  /// **'账户名称'**
  String get accountNameFieldHint;

  /// 新增账户时名称为空的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请输入账户名称'**
  String get accountNameRequiredError;

  /// 新增账户初始余额输入框的占位提示
  ///
  /// In zh, this message translates to:
  /// **'初始余额(可选，默认 0)'**
  String get accountInitialBalanceFieldHint;

  /// 新增账户时初始余额无法解析成数字的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的金额'**
  String get accountInitialBalanceInvalidError;

  /// 账户类型：现金
  ///
  /// In zh, this message translates to:
  /// **'现金'**
  String get accountKindLabelCash;

  /// 账户类型：储蓄卡/银行卡
  ///
  /// In zh, this message translates to:
  /// **'储蓄卡'**
  String get accountKindLabelChecking;

  /// 账户类型：信用卡
  ///
  /// In zh, this message translates to:
  /// **'信用卡'**
  String get accountKindLabelCreditCard;

  /// 新增账户成功后的提示
  ///
  /// In zh, this message translates to:
  /// **'已新增账户「{name}」'**
  String accountAddedSnackbar(String name);

  /// 账户列表为空时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'还没有账户，点击下方按钮创建第一个'**
  String get accountEmptyStateMessage;

  /// 账户列表加载失败时的提示
  ///
  /// In zh, this message translates to:
  /// **'账户加载失败：{error}'**
  String accountLoadErrorMessage(String error);

  /// 修改余额弹窗的确认按钮
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get accountDialogSave;

  /// 修改账户余额弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'修改余额'**
  String get accountAdjustBalanceDialogTitle;

  /// 修改余额弹窗的新余额输入框占位提示
  ///
  /// In zh, this message translates to:
  /// **'新余额'**
  String get accountNewBalanceFieldHint;

  /// 手动修改账户余额成功后的提示
  ///
  /// In zh, this message translates to:
  /// **'{name} 余额已更新为 ¥{balance}'**
  String accountBalanceUpdatedSnackbar(String name, String balance);

  /// 余额审计记录的操作人兜底文案，当前登录会话读取不到展示标签时使用
  ///
  /// In zh, this message translates to:
  /// **'未知用户'**
  String get accountUnknownOperatorLabel;

  /// 余额调整记录列表页标题
  ///
  /// In zh, this message translates to:
  /// **'余额调整记录'**
  String get balanceAdjustmentHistoryPageTitle;

  /// 余额调整记录列表为空时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'还没有余额调整记录'**
  String get balanceAdjustmentHistoryEmptyMessage;

  /// 余额调整记录加载失败时的提示
  ///
  /// In zh, this message translates to:
  /// **'加载失败：{error}'**
  String balanceAdjustmentHistoryLoadErrorMessage(String error);

  /// 余额调整记录每一行的明细：调整前余额、调整后余额、操作人
  ///
  /// In zh, this message translates to:
  /// **'{previous} -> {next} · {operator}'**
  String balanceAdjustmentDetailLine(
    String previous,
    String next,
    String operator,
  );

  /// 记账保存时金额无法解析或小于等于 0 的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的金额'**
  String get entryInvalidAmountError;

  /// 记账保存时(支出/收入)未选择分类的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请先选择分类'**
  String get entryCategoryRequiredError;

  /// 记账保存时未选择账户(或转账未选全两个账户)的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请先选择账户'**
  String get entryAccountRequiredError;

  /// 转账时源账户和目标账户选成同一个的校验提示
  ///
  /// In zh, this message translates to:
  /// **'转出和转入账户不能相同'**
  String get entrySameAccountError;

  /// 转账类型下第二个账户选择行的标签
  ///
  /// In zh, this message translates to:
  /// **'转入账户'**
  String get entryToAccountFieldLabel;

  /// 转账类型下第二个账户选择行未选择时的占位文案
  ///
  /// In zh, this message translates to:
  /// **'请选择转入账户'**
  String get entryToAccountPlaceholder;

  /// 预算页新增预算按钮文案
  ///
  /// In zh, this message translates to:
  /// **'+ 新增预算'**
  String get budgetAddButtonLabel;

  /// 新增预算弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'新增预算'**
  String get budgetAddDialogTitle;

  /// 编辑预算额度弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'修改预算额度'**
  String get budgetEditDialogTitle;

  /// 预算额度输入框的占位提示
  ///
  /// In zh, this message translates to:
  /// **'预算额度'**
  String get budgetAmountFieldHint;

  /// 新增预算时未选择分类的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请先选择分类'**
  String get budgetCategoryRequiredError;

  /// 预算额度无法解析或小于等于 0 的校验提示
  ///
  /// In zh, this message translates to:
  /// **'请输入有效的预算额度'**
  String get budgetAmountInvalidError;

  /// 预算弹窗的取消按钮
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get budgetDialogCancel;

  /// 预算弹窗的保存/确认按钮
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get budgetDialogSave;

  /// 预算删除确认弹窗的确认按钮
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get budgetDialogDelete;

  /// 删除预算确认弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'删除预算'**
  String get budgetDeleteConfirmTitle;

  /// 删除预算前的确认提示
  ///
  /// In zh, this message translates to:
  /// **'确定要删除「{category}」的预算吗？'**
  String budgetDeleteConfirmMessage(String category);

  /// 预算列表为空时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'还没有预算，点击下方按钮新增第一个'**
  String get budgetEmptyStateMessage;

  /// 预算列表加载失败时的提示
  ///
  /// In zh, this message translates to:
  /// **'预算加载失败：{error}'**
  String budgetLoadErrorMessage(String error);

  /// 预算已花费超过额度时的角标文案
  ///
  /// In zh, this message translates to:
  /// **'已超支'**
  String get budgetOverLimitLabel;

  /// 预算卡片"已花费 / 额度"的展示格式
  ///
  /// In zh, this message translates to:
  /// **'¥ {spent} / {limit}'**
  String budgetSpentOfLimit(String spent, String limit);

  /// 首页交易流水在当前筛选范围内为空时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'这段时间还没有交易记录'**
  String get homeEmptyTransactionsMessage;

  /// 首页交易流水加载失败时的提示
  ///
  /// In zh, this message translates to:
  /// **'加载失败：{error}'**
  String homeLoadErrorMessage(String error);

  /// 交易流水行里转账类型的分类占位文案
  ///
  /// In zh, this message translates to:
  /// **'转账'**
  String get transactionTypeTransferLabel;

  /// 报表页时间范围下拉的自定义选项文案
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get reportsCustomRangeLabel;

  /// 报表页数据加载失败时的提示
  ///
  /// In zh, this message translates to:
  /// **'加载失败：{error}'**
  String reportsLoadErrorMessage(String error);

  /// 报表页分类占比在当前范围内没有支出数据时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'这段时间还没有支出记录'**
  String get reportsNoExpenseMessage;

  /// Excel 导出页面标题
  ///
  /// In zh, this message translates to:
  /// **'导出 Excel'**
  String get excelExportPageTitle;

  /// Excel 导出页时间范围选择区块标题
  ///
  /// In zh, this message translates to:
  /// **'选择时间范围'**
  String get excelExportRangeSectionTitle;

  /// Excel 导出页时间范围下拉的周选项文案
  ///
  /// In zh, this message translates to:
  /// **'周'**
  String get excelExportRangeWeekLabel;

  /// Excel 导出页时间范围下拉的月选项文案
  ///
  /// In zh, this message translates to:
  /// **'月'**
  String get excelExportRangeMonthLabel;

  /// Excel 导出页时间范围下拉的季度选项文案
  ///
  /// In zh, this message translates to:
  /// **'季度'**
  String get excelExportRangeQuarterLabel;

  /// Excel 导出页时间范围下拉的年选项文案
  ///
  /// In zh, this message translates to:
  /// **'年'**
  String get excelExportRangeYearLabel;

  /// Excel 导出页时间范围下拉的自定义选项文案
  ///
  /// In zh, this message translates to:
  /// **'自定义'**
  String get excelExportRangeCustomLabel;

  /// Excel 导出页选择自定义日期范围的按钮文案(未选择时的占位)
  ///
  /// In zh, this message translates to:
  /// **'选择日期范围'**
  String get excelExportPickCustomRangeLabel;

  /// Excel 导出页数据类型勾选区块标题
  ///
  /// In zh, this message translates to:
  /// **'选择要导出的数据'**
  String get excelExportDataSectionTitle;

  /// Excel 导出页流水数据勾选项文案
  ///
  /// In zh, this message translates to:
  /// **'流水'**
  String get excelExportTransactionsLabel;

  /// Excel 导出页预算数据勾选项文案
  ///
  /// In zh, this message translates to:
  /// **'预算'**
  String get excelExportBudgetsLabel;

  /// Excel 导出页余额调整数据勾选项文案
  ///
  /// In zh, this message translates to:
  /// **'余额'**
  String get excelExportBalanceLabel;

  /// Excel 导出页三个数据类型都未勾选时点击导出的错误提示
  ///
  /// In zh, this message translates to:
  /// **'请至少选择一项要导出的数据'**
  String get excelExportSelectAtLeastOneError;

  /// Excel 导出页的导出按钮文案
  ///
  /// In zh, this message translates to:
  /// **'导出'**
  String get excelExportButtonLabel;

  /// Excel 导出过程中发生异常时的提示
  ///
  /// In zh, this message translates to:
  /// **'导出失败：{error}'**
  String excelExportFailedMessage(String error);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
