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

  /// No description provided for @categoryDialogSave.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get categoryDialogSave;

  /// No description provided for @categoryRenameAction.
  ///
  /// In zh, this message translates to:
  /// **'重命名'**
  String get categoryRenameAction;

  /// No description provided for @categoryRenameLevel1Title.
  ///
  /// In zh, this message translates to:
  /// **'重命名一级分类'**
  String get categoryRenameLevel1Title;

  /// No description provided for @categoryRenameLevel2Title.
  ///
  /// In zh, this message translates to:
  /// **'重命名二级分类'**
  String get categoryRenameLevel2Title;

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

  /// No description provided for @categoryDeleteInUseMessage.
  ///
  /// In zh, this message translates to:
  /// **'该分类仍被交易、预算、模板或现金流规则使用，请先改名或调整相关数据'**
  String get categoryDeleteInUseMessage;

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

  /// No description provided for @categoryRenamedLevel1Snackbar.
  ///
  /// In zh, this message translates to:
  /// **'已将一级分类改名为「{name}」'**
  String categoryRenamedLevel1Snackbar(String name);

  /// No description provided for @categoryRenamedLevel2Snackbar.
  ///
  /// In zh, this message translates to:
  /// **'已将二级分类改名为「{name}」'**
  String categoryRenamedLevel2Snackbar(String name);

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

  /// 记一笔弹窗已有任意来源附件时显示的文案
  ///
  /// In zh, this message translates to:
  /// **'已附凭证'**
  String get entryAttachmentAttachedLabel;

  /// 记账表单添加图片或 PDF 凭证的按钮文案
  ///
  /// In zh, this message translates to:
  /// **'添加凭证'**
  String get entryAttachmentAddLabel;

  /// 记账表单移除当前附件按钮的提示
  ///
  /// In zh, this message translates to:
  /// **'移除凭证'**
  String get entryAttachmentRemoveTooltip;

  /// 选择的交易附件超过本地大小上限时的提示
  ///
  /// In zh, this message translates to:
  /// **'单个附件不能超过 20 MB'**
  String get entryAttachmentTooLarge;

  /// 系统文件选择器中的 PDF 凭证类型名称
  ///
  /// In zh, this message translates to:
  /// **'PDF 凭证'**
  String get entryAttachmentPdfFileLabel;

  /// 记账表单选择 PDF 凭证按钮的辅助说明
  ///
  /// In zh, this message translates to:
  /// **'选择 PDF 凭证'**
  String get entryAttachmentPdfActionTooltip;

  /// 交易附件选择或读取失败时的安全提示
  ///
  /// In zh, this message translates to:
  /// **'无法打开该附件，请选择其他文件后重试'**
  String get entryAttachmentReadFailedMessage;

  /// 选中交易附件后显示的本地保留和删除策略
  ///
  /// In zh, this message translates to:
  /// **'保存交易后，原文件只保留在当前账本中。保存前可在这里移除；之后删除交易也会同时删除附件。'**
  String get entryAttachmentRetentionPolicy;

  /// 金额旁快速拍照识别按钮的文案
  ///
  /// In zh, this message translates to:
  /// **'扫一扫'**
  String get entryQuickScanLabel;

  /// 自定义选图页单选模式的标题
  ///
  /// In zh, this message translates to:
  /// **'拍照或选图'**
  String get mediaPickerSingleTitle;

  /// 自定义选图页多选模式的标题
  ///
  /// In zh, this message translates to:
  /// **'选择图片'**
  String get mediaPickerMultiTitle;

  /// 未授予相册权限时的提示
  ///
  /// In zh, this message translates to:
  /// **'需要相册权限才能选图'**
  String get mediaPickerPermissionDenied;

  /// 多选模式下右上角确认按钮的文案
  ///
  /// In zh, this message translates to:
  /// **'完成({count})'**
  String mediaPickerConfirm(int count);

  /// No description provided for @entryOcrActionTooltip.
  ///
  /// In zh, this message translates to:
  /// **'识别并预填'**
  String get entryOcrActionTooltip;

  /// No description provided for @entryOcrPrefilledMessage.
  ///
  /// In zh, this message translates to:
  /// **'识别结果已预填，请逐项检查后再保存'**
  String get entryOcrPrefilledMessage;

  /// No description provided for @entryOcrFailedMessage.
  ///
  /// In zh, this message translates to:
  /// **'未能识别此凭证，请检查 Firebase 配置或换一份清晰文件'**
  String get entryOcrFailedMessage;

  /// No description provided for @entryOcrLowConfidenceMessage.
  ///
  /// In zh, this message translates to:
  /// **'以下字段可信度较低，请重点核对：{fields}'**
  String entryOcrLowConfidenceMessage(String fields);

  /// No description provided for @entryOcrFieldAmount.
  ///
  /// In zh, this message translates to:
  /// **'金额'**
  String get entryOcrFieldAmount;

  /// No description provided for @entryOcrFieldCurrency.
  ///
  /// In zh, this message translates to:
  /// **'币种'**
  String get entryOcrFieldCurrency;

  /// No description provided for @entryOcrFieldMerchant.
  ///
  /// In zh, this message translates to:
  /// **'商家'**
  String get entryOcrFieldMerchant;

  /// No description provided for @entryOcrFieldDate.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get entryOcrFieldDate;

  /// No description provided for @entryOcrFieldCategory.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get entryOcrFieldCategory;

  /// No description provided for @entryStatusFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'交易状态'**
  String get entryStatusFieldLabel;

  /// No description provided for @entryStatusSettledLabel.
  ///
  /// In zh, this message translates to:
  /// **'已结算'**
  String get entryStatusSettledLabel;

  /// No description provided for @entryStatusPendingLabel.
  ///
  /// In zh, this message translates to:
  /// **'待处理'**
  String get entryStatusPendingLabel;

  /// No description provided for @entryStatusSettledDescription.
  ///
  /// In zh, this message translates to:
  /// **'已结算，会计入账户余额、预算和报表'**
  String get entryStatusSettledDescription;

  /// No description provided for @entryStatusPendingDescription.
  ///
  /// In zh, this message translates to:
  /// **'待处理，仅保留在流水中，结算前不影响余额和统计'**
  String get entryStatusPendingDescription;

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

  /// 新增账户时的币种选择字段标签
  ///
  /// In zh, this message translates to:
  /// **'币种'**
  String get accountCurrencyFieldLabel;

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

  /// 账户列表加载失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'账户加载失败，请重试'**
  String get accountLoadErrorMessage;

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

  /// 修改余额弹窗的审计备注输入框占位提示
  ///
  /// In zh, this message translates to:
  /// **'调整原因（可选）'**
  String get accountBalanceNoteFieldHint;

  /// 手动修改账户余额成功后的提示
  ///
  /// In zh, this message translates to:
  /// **'{name} 余额已更新为 {balance}'**
  String accountBalanceUpdatedSnackbar(String name, String balance);

  /// 余额审计记录的操作人兜底文案，当前登录会话读取不到展示标签时使用
  ///
  /// In zh, this message translates to:
  /// **'未知用户'**
  String get accountUnknownOperatorLabel;

  /// No description provided for @accountActionsTooltip.
  ///
  /// In zh, this message translates to:
  /// **'账户操作'**
  String get accountActionsTooltip;

  /// No description provided for @accountChangeOwnershipAction.
  ///
  /// In zh, this message translates to:
  /// **'修改归属'**
  String get accountChangeOwnershipAction;

  /// No description provided for @accountAdjustBalanceAction.
  ///
  /// In zh, this message translates to:
  /// **'修改余额'**
  String get accountAdjustBalanceAction;

  /// No description provided for @accountArchiveAction.
  ///
  /// In zh, this message translates to:
  /// **'归档账户'**
  String get accountArchiveAction;

  /// No description provided for @accountArchiveConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'归档账户'**
  String get accountArchiveConfirmTitle;

  /// No description provided for @accountArchiveConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'归档「{name}」后，它不会再出现在记账和账户列表中，历史流水仍会保留。'**
  String accountArchiveConfirmMessage(String name);

  /// No description provided for @accountArchivedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'已归档账户「{name}」'**
  String accountArchivedSnackbar(String name);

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

  /// 余额调整记录加载失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'余额记录加载失败，请重试'**
  String get balanceAdjustmentHistoryLoadErrorMessage;

  /// No description provided for @balanceAdjustmentNoteLine.
  ///
  /// In zh, this message translates to:
  /// **'备注：{note}'**
  String balanceAdjustmentNoteLine(String note);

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

  /// 预算列表加载失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'预算加载失败，请重试'**
  String get budgetLoadErrorMessage;

  /// 预算已花费超过额度时的角标文案
  ///
  /// In zh, this message translates to:
  /// **'已超支'**
  String get budgetOverLimitLabel;

  /// 预算卡片"已花费 / 额度"的展示格式
  ///
  /// In zh, this message translates to:
  /// **'{spent} / {limit}'**
  String budgetSpentOfLimit(String spent, String limit);

  /// No description provided for @budgetEditTooltip.
  ///
  /// In zh, this message translates to:
  /// **'编辑预算'**
  String get budgetEditTooltip;

  /// No description provided for @budgetDeleteTooltip.
  ///
  /// In zh, this message translates to:
  /// **'删除预算'**
  String get budgetDeleteTooltip;

  /// 首页交易流水在当前筛选范围内为空时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'这段时间还没有交易记录'**
  String get homeEmptyTransactionsMessage;

  /// 首页交易流水加载失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'交易流水加载失败，请重试'**
  String get homeLoadErrorMessage;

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

  /// 报表页数据加载失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'报表加载失败，请重试'**
  String get reportsLoadErrorMessage;

  /// 报表页分类占比在当前范围内没有支出数据时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'这段时间还没有支出记录'**
  String get reportsNoExpenseMessage;

  /// 报表页当前范围没有已结算收支时的提示
  ///
  /// In zh, this message translates to:
  /// **'这段时间还没有已结算的收入或支出'**
  String get reportsNoActivityMessage;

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

  /// Excel 导出失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'导出失败，账本数据没有改变'**
  String get excelExportFailedMessage;

  /// 设置页数据导入导出入口标题
  ///
  /// In zh, this message translates to:
  /// **'数据导入 / 导出'**
  String get settingsDataTransferTitle;

  /// 设置页数据导入导出入口说明
  ///
  /// In zh, this message translates to:
  /// **'CSV / Excel 导入导出，支持批次回滚'**
  String get settingsDataTransferSubtitle;

  /// CSV 数据迁移页面标题
  ///
  /// In zh, this message translates to:
  /// **'数据导入 / 导出'**
  String get csvTransferPageTitle;

  /// CSV 导入区块标题
  ///
  /// In zh, this message translates to:
  /// **'导入 CSV / Excel'**
  String get csvImportSectionTitle;

  /// 打开系统文件选择器的按钮文案
  ///
  /// In zh, this message translates to:
  /// **'选择 CSV 文件'**
  String get csvSelectFileButton;

  /// 打开系统文件选择器并选择 Excel 文件的按钮文案
  ///
  /// In zh, this message translates to:
  /// **'选择 Excel 文件'**
  String get excelSelectFileButton;

  /// CSV 导入预览统计
  ///
  /// In zh, this message translates to:
  /// **'共 {total} 行 · 可导入 {importable} · 重复 {duplicates} · 失败 {failed}'**
  String csvPreviewSummary(
    int total,
    int importable,
    int duplicates,
    int failed,
  );

  /// 确认 CSV 导入按钮
  ///
  /// In zh, this message translates to:
  /// **'确认导入 {count} 笔'**
  String csvConfirmImportButton(int count);

  /// CSV 导入成功提示
  ///
  /// In zh, this message translates to:
  /// **'已导入 {count} 笔交易'**
  String csvImportSuccess(int count);

  /// CSV 导入导出失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'操作失败，账本数据没有改变'**
  String get csvOperationFailed;

  /// CSV 最近导入批次区块标题
  ///
  /// In zh, this message translates to:
  /// **'最近导入'**
  String get csvRecentBatchesTitle;

  /// 没有历史导入批次时的占位提示
  ///
  /// In zh, this message translates to:
  /// **'还没有可回滚的导入批次'**
  String get csvNoBatchesMessage;

  /// 历史导入批次摘要
  ///
  /// In zh, this message translates to:
  /// **'{date} · {count} 笔'**
  String csvBatchSummary(String date, int count);

  /// 撤销导入批次按钮的无障碍提示
  ///
  /// In zh, this message translates to:
  /// **'撤销这次导入'**
  String get csvRollbackTooltip;

  /// 撤销导入确认弹窗标题
  ///
  /// In zh, this message translates to:
  /// **'撤销导入'**
  String get csvRollbackDialogTitle;

  /// 撤销导入确认提示
  ///
  /// In zh, this message translates to:
  /// **'将删除这次导入的 {count} 笔交易，并恢复相关账户余额。'**
  String csvRollbackDialogMessage(int count);

  /// 撤销导入确认按钮
  ///
  /// In zh, this message translates to:
  /// **'确认撤销'**
  String get csvRollbackConfirmButton;

  /// 撤销导入成功提示
  ///
  /// In zh, this message translates to:
  /// **'已撤销这次导入'**
  String get csvRollbackSuccess;

  /// CSV 导出区块标题
  ///
  /// In zh, this message translates to:
  /// **'导出 CSV'**
  String get csvExportSectionTitle;

  /// 生成并分享 CSV 的按钮文案
  ///
  /// In zh, this message translates to:
  /// **'导出并分享 CSV'**
  String get csvExportButton;

  /// 前往 Excel 导出页的按钮文案
  ///
  /// In zh, this message translates to:
  /// **'需要预算和余额记录？导出 Excel'**
  String get csvOpenExcelExport;

  /// CSV 导入问题的行号与原因
  ///
  /// In zh, this message translates to:
  /// **'第 {row} 行：{message}'**
  String csvIssueLine(int row, String message);

  /// CSV 缺少必要表头
  ///
  /// In zh, this message translates to:
  /// **'缺少必要列：{value}'**
  String csvIssueMissingHeaders(String value);

  /// CSV 数据行列数错误
  ///
  /// In zh, this message translates to:
  /// **'列数与表头不一致'**
  String get csvIssueInvalidColumnCount;

  /// CSV 日期字段错误
  ///
  /// In zh, this message translates to:
  /// **'日期无效：{value}'**
  String csvIssueInvalidDate(String value);

  /// CSV 交易类型字段错误
  ///
  /// In zh, this message translates to:
  /// **'交易类型无效：{value}'**
  String csvIssueInvalidType(String value);

  /// CSV 交易状态字段错误
  ///
  /// In zh, this message translates to:
  /// **'交易状态无效：{value}'**
  String csvIssueInvalidStatus(String value);

  /// CSV 金额字段错误
  ///
  /// In zh, this message translates to:
  /// **'金额必须是大于 0 的数字：{value}'**
  String csvIssueInvalidAmount(String value);

  /// CSV 币种字段错误
  ///
  /// In zh, this message translates to:
  /// **'币种代码不能为空'**
  String get csvIssueInvalidCurrency;

  /// CSV 交易币种与账户币种不一致
  ///
  /// In zh, this message translates to:
  /// **'交易币种 {value} 与所选账户币种不一致'**
  String csvIssueCurrencyMismatch(String value);

  /// CSV 支出收入没有分类引用
  ///
  /// In zh, this message translates to:
  /// **'支出或收入缺少分类'**
  String get csvIssueMissingCategory;

  /// CSV 分类引用不存在
  ///
  /// In zh, this message translates to:
  /// **'找不到分类：{value}'**
  String csvIssueUnknownCategory(String value);

  /// CSV 分类名称对应多个分类
  ///
  /// In zh, this message translates to:
  /// **'分类名称不唯一：{value}'**
  String csvIssueAmbiguousCategory(String value);

  /// CSV 交易没有账户引用
  ///
  /// In zh, this message translates to:
  /// **'缺少账户'**
  String get csvIssueMissingAccount;

  /// CSV 账户引用不存在
  ///
  /// In zh, this message translates to:
  /// **'找不到账户：{value}'**
  String csvIssueUnknownAccount(String value);

  /// CSV 账户名称对应多个账户
  ///
  /// In zh, this message translates to:
  /// **'账户名称不唯一：{value}'**
  String csvIssueAmbiguousAccount(String value);

  /// CSV 转账使用了同一个转出和转入账户
  ///
  /// In zh, this message translates to:
  /// **'转出和转入账户不能相同'**
  String get csvIssueSameTransferAccount;

  /// No description provided for @settingsSecuritySectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'本地安全'**
  String get settingsSecuritySectionTitle;

  /// No description provided for @appLockSettingTitle.
  ///
  /// In zh, this message translates to:
  /// **'生物识别锁'**
  String get appLockSettingTitle;

  /// No description provided for @appLockSettingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'离开 App 后锁定，使用生物识别或设备密码解锁'**
  String get appLockSettingSubtitle;

  /// No description provided for @appLockTimeoutTitle.
  ///
  /// In zh, this message translates to:
  /// **'离开后锁定'**
  String get appLockTimeoutTitle;

  /// No description provided for @appLockTimeoutDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择锁定等待时间'**
  String get appLockTimeoutDialogTitle;

  /// No description provided for @appLockTimeoutImmediately.
  ///
  /// In zh, this message translates to:
  /// **'立即'**
  String get appLockTimeoutImmediately;

  /// No description provided for @appLockTimeoutThirtySeconds.
  ///
  /// In zh, this message translates to:
  /// **'30 秒'**
  String get appLockTimeoutThirtySeconds;

  /// No description provided for @appLockTimeoutOneMinute.
  ///
  /// In zh, this message translates to:
  /// **'1 分钟'**
  String get appLockTimeoutOneMinute;

  /// No description provided for @appLockTimeoutFiveMinutes.
  ///
  /// In zh, this message translates to:
  /// **'5 分钟'**
  String get appLockTimeoutFiveMinutes;

  /// No description provided for @appLockUnsupportedMessage.
  ///
  /// In zh, this message translates to:
  /// **'当前设备未设置可用的生物识别或设备密码'**
  String get appLockUnsupportedMessage;

  /// No description provided for @appLockReason.
  ///
  /// In zh, this message translates to:
  /// **'验证身份以访问记账数据'**
  String get appLockReason;

  /// No description provided for @appLockScreenTitle.
  ///
  /// In zh, this message translates to:
  /// **'记账数据已锁定'**
  String get appLockScreenTitle;

  /// No description provided for @appLockScreenMessage.
  ///
  /// In zh, this message translates to:
  /// **'请验证身份后继续使用'**
  String get appLockScreenMessage;

  /// No description provided for @appLockUnlockButton.
  ///
  /// In zh, this message translates to:
  /// **'解锁'**
  String get appLockUnlockButton;

  /// No description provided for @appLockAuthenticationFailed.
  ///
  /// In zh, this message translates to:
  /// **'身份验证失败，请重试'**
  String get appLockAuthenticationFailed;

  /// No description provided for @appLockLoadFailed.
  ///
  /// In zh, this message translates to:
  /// **'无法读取本地安全设置，账本内容已暂时隐藏'**
  String get appLockLoadFailed;

  /// No description provided for @appLockRetryButton.
  ///
  /// In zh, this message translates to:
  /// **'重新读取'**
  String get appLockRetryButton;

  /// No description provided for @raspSettingTitle.
  ///
  /// In zh, this message translates to:
  /// **'运行环境保护'**
  String get raspSettingTitle;

  /// No description provided for @raspStatusStarting.
  ///
  /// In zh, this message translates to:
  /// **'正在启动安全检测'**
  String get raspStatusStarting;

  /// No description provided for @raspStatusUnsupported.
  ///
  /// In zh, this message translates to:
  /// **'当前平台不支持移动端风险检测'**
  String get raspStatusUnsupported;

  /// No description provided for @raspStatusFailed.
  ///
  /// In zh, this message translates to:
  /// **'安全检测未能启动'**
  String get raspStatusFailed;

  /// No description provided for @raspStatusNormal.
  ///
  /// In zh, this message translates to:
  /// **'未检测到风险'**
  String get raspStatusNormal;

  /// No description provided for @raspStatusIssues.
  ///
  /// In zh, this message translates to:
  /// **'检测到 {count} 项环境风险'**
  String raspStatusIssues(int count);

  /// No description provided for @raspWarningMessage.
  ///
  /// In zh, this message translates to:
  /// **'检测到 {count} 项高风险环境信号，请在设置中查看'**
  String raspWarningMessage(int count);

  /// No description provided for @raspWarningDismiss.
  ///
  /// In zh, this message translates to:
  /// **'关闭安全提示'**
  String get raspWarningDismiss;

  /// No description provided for @raspDetailsTitle.
  ///
  /// In zh, this message translates to:
  /// **'运行环境详情'**
  String get raspDetailsTitle;

  /// No description provided for @raspDetailsMessage.
  ///
  /// In zh, this message translates to:
  /// **'这些信号不会删除数据或强制退出 App，请确认设备环境可信后再处理敏感财务信息。'**
  String get raspDetailsMessage;

  /// No description provided for @raspThreatHooks.
  ///
  /// In zh, this message translates to:
  /// **'检测到动态注入或 Hook 工具'**
  String get raspThreatHooks;

  /// No description provided for @raspThreatDebugger.
  ///
  /// In zh, this message translates to:
  /// **'检测到调试器'**
  String get raspThreatDebugger;

  /// No description provided for @raspThreatNoPasscode.
  ///
  /// In zh, this message translates to:
  /// **'设备未设置锁屏密码'**
  String get raspThreatNoPasscode;

  /// No description provided for @raspThreatSimulator.
  ///
  /// In zh, this message translates to:
  /// **'App 正在模拟器中运行'**
  String get raspThreatSimulator;

  /// No description provided for @raspThreatAppIntegrity.
  ///
  /// In zh, this message translates to:
  /// **'App 完整性校验异常'**
  String get raspThreatAppIntegrity;

  /// No description provided for @raspThreatObfuscation.
  ///
  /// In zh, this message translates to:
  /// **'发布包未启用代码混淆'**
  String get raspThreatObfuscation;

  /// No description provided for @raspThreatDeviceBinding.
  ///
  /// In zh, this message translates to:
  /// **'设备绑定状态异常'**
  String get raspThreatDeviceBinding;

  /// No description provided for @raspThreatUnofficialStore.
  ///
  /// In zh, this message translates to:
  /// **'App 来自未认可的安装来源'**
  String get raspThreatUnofficialStore;

  /// No description provided for @raspThreatPrivilegedAccess.
  ///
  /// In zh, this message translates to:
  /// **'设备存在 root 或越狱风险'**
  String get raspThreatPrivilegedAccess;

  /// No description provided for @raspThreatSecureHardware.
  ///
  /// In zh, this message translates to:
  /// **'设备缺少可用的安全硬件'**
  String get raspThreatSecureHardware;

  /// No description provided for @raspThreatSystemVpn.
  ///
  /// In zh, this message translates to:
  /// **'设备正在使用系统 VPN'**
  String get raspThreatSystemVpn;

  /// No description provided for @raspThreatDeveloperMode.
  ///
  /// In zh, this message translates to:
  /// **'设备已开启开发者模式'**
  String get raspThreatDeveloperMode;

  /// No description provided for @raspThreatAdb.
  ///
  /// In zh, this message translates to:
  /// **'设备已开启 ADB'**
  String get raspThreatAdb;

  /// No description provided for @raspThreatMalware.
  ///
  /// In zh, this message translates to:
  /// **'检测到可疑应用或恶意软件'**
  String get raspThreatMalware;

  /// No description provided for @raspThreatScreenRecording.
  ///
  /// In zh, this message translates to:
  /// **'检测到屏幕录制'**
  String get raspThreatScreenRecording;

  /// No description provided for @raspThreatMultipleInstances.
  ///
  /// In zh, this message translates to:
  /// **'检测到 App 多开'**
  String get raspThreatMultipleInstances;

  /// No description provided for @raspThreatInsecureWifi.
  ///
  /// In zh, this message translates to:
  /// **'当前 Wi-Fi 环境不安全'**
  String get raspThreatInsecureWifi;

  /// No description provided for @raspThreatTimeSpoofing.
  ///
  /// In zh, this message translates to:
  /// **'设备时间可能被篡改'**
  String get raspThreatTimeSpoofing;

  /// No description provided for @raspThreatLocationSpoofing.
  ///
  /// In zh, this message translates to:
  /// **'设备位置可能被篡改'**
  String get raspThreatLocationSpoofing;

  /// No description provided for @raspThreatAutomation.
  ///
  /// In zh, this message translates to:
  /// **'检测到自动化控制环境'**
  String get raspThreatAutomation;

  /// No description provided for @accountOwnershipFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'账户归属'**
  String get accountOwnershipFieldLabel;

  /// No description provided for @accountOwnerIndividualLabel.
  ///
  /// In zh, this message translates to:
  /// **'个人账户'**
  String get accountOwnerIndividualLabel;

  /// No description provided for @accountOwnerSharedLabel.
  ///
  /// In zh, this message translates to:
  /// **'共同账户'**
  String get accountOwnerSharedLabel;

  /// No description provided for @accountOwnershipDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'修改账户归属'**
  String get accountOwnershipDialogTitle;

  /// No description provided for @accountKindAndOwner.
  ///
  /// In zh, this message translates to:
  /// **'{kind} · {owner}'**
  String accountKindAndOwner(String kind, String owner);

  /// No description provided for @accountOwnershipUpdatedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'已将「{name}」设为{owner}'**
  String accountOwnershipUpdatedSnackbar(String name, String owner);

  /// No description provided for @familySharedLedgerTitle.
  ///
  /// In zh, this message translates to:
  /// **'共同账本'**
  String get familySharedLedgerTitle;

  /// No description provided for @familySharedLedgerDescription.
  ///
  /// In zh, this message translates to:
  /// **'共同账本按账户归属隔离。个人账户及其流水不会向家庭成员显示，共同账户由当前家庭成员协作维护。'**
  String get familySharedLedgerDescription;

  /// No description provided for @familyManageAccountsButton.
  ///
  /// In zh, this message translates to:
  /// **'管理账户归属'**
  String get familyManageAccountsButton;

  /// No description provided for @familySharedAccountsTitle.
  ///
  /// In zh, this message translates to:
  /// **'共同账户（{count}）'**
  String familySharedAccountsTitle(int count);

  /// No description provided for @familyNoSharedAccountsMessage.
  ///
  /// In zh, this message translates to:
  /// **'还没有共同账户。进入账户管理，将需要共同查看的账户归属改为「共同账户」。'**
  String get familyNoSharedAccountsMessage;

  /// No description provided for @familyRecentTransactionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'最近 90 天共同流水'**
  String get familyRecentTransactionsTitle;

  /// No description provided for @familyNoSharedTransactionsMessage.
  ///
  /// In zh, this message translates to:
  /// **'共同账户最近 90 天没有流水'**
  String get familyNoSharedTransactionsMessage;

  /// No description provided for @familyUnknownAccountLabel.
  ///
  /// In zh, this message translates to:
  /// **'未知账户'**
  String get familyUnknownAccountLabel;

  /// No description provided for @familyTransferAccountLine.
  ///
  /// In zh, this message translates to:
  /// **'{from} -> {to}'**
  String familyTransferAccountLine(String from, String to);

  /// No description provided for @familyTransactionDetailLine.
  ///
  /// In zh, this message translates to:
  /// **'{account} · {date}'**
  String familyTransactionDetailLine(String account, String date);

  /// No description provided for @transactionTypeExpenseLabel.
  ///
  /// In zh, this message translates to:
  /// **'支出'**
  String get transactionTypeExpenseLabel;

  /// No description provided for @transactionTypeIncomeLabel.
  ///
  /// In zh, this message translates to:
  /// **'收入'**
  String get transactionTypeIncomeLabel;

  /// No description provided for @transactionTypeBalanceAdjustmentLabel.
  ///
  /// In zh, this message translates to:
  /// **'余额调整'**
  String get transactionTypeBalanceAdjustmentLabel;

  /// No description provided for @settingsPlanningTitle.
  ///
  /// In zh, this message translates to:
  /// **'记账模板与现金流计划'**
  String get settingsPlanningTitle;

  /// No description provided for @settingsPlanningSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'常用记账预填、周期收支与单次计划'**
  String get settingsPlanningSubtitle;

  /// No description provided for @planningPageTitle.
  ///
  /// In zh, this message translates to:
  /// **'模板与计划'**
  String get planningPageTitle;

  /// No description provided for @planningTemplatesTab.
  ///
  /// In zh, this message translates to:
  /// **'记账模板'**
  String get planningTemplatesTab;

  /// No description provided for @planningRulesTab.
  ///
  /// In zh, this message translates to:
  /// **'现金流计划'**
  String get planningRulesTab;

  /// No description provided for @templateExplanation.
  ///
  /// In zh, this message translates to:
  /// **'模板只预填记账表单，使用后仍需检查并手动保存。'**
  String get templateExplanation;

  /// No description provided for @templateAddButton.
  ///
  /// In zh, this message translates to:
  /// **'新增模板'**
  String get templateAddButton;

  /// No description provided for @templateEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'还没有记账模板'**
  String get templateEmptyMessage;

  /// No description provided for @templateUseButton.
  ///
  /// In zh, this message translates to:
  /// **'使用模板'**
  String get templateUseButton;

  /// No description provided for @templateAddDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'新增记账模板'**
  String get templateAddDialogTitle;

  /// No description provided for @templateEditDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑记账模板'**
  String get templateEditDialogTitle;

  /// No description provided for @cashFlowRuleExplanation.
  ///
  /// In zh, this message translates to:
  /// **'计划只参与预测，默认不会自动生成正式交易。单次计划可用于保险、旅行等不规则支出。'**
  String get cashFlowRuleExplanation;

  /// No description provided for @cashFlowRuleAddButton.
  ///
  /// In zh, this message translates to:
  /// **'新增计划'**
  String get cashFlowRuleAddButton;

  /// No description provided for @cashFlowRuleEmptyMessage.
  ///
  /// In zh, this message translates to:
  /// **'还没有现金流计划'**
  String get cashFlowRuleEmptyMessage;

  /// No description provided for @cashFlowRuleAddDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'新增现金流计划'**
  String get cashFlowRuleAddDialogTitle;

  /// No description provided for @cashFlowRuleEditDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑现金流计划'**
  String get cashFlowRuleEditDialogTitle;

  /// No description provided for @planningNameFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'名称'**
  String get planningNameFieldLabel;

  /// No description provided for @planningTypeFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'收支类型'**
  String get planningTypeFieldLabel;

  /// No description provided for @planningAmountFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'金额'**
  String get planningAmountFieldLabel;

  /// No description provided for @planningAccountFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'账户'**
  String get planningAccountFieldLabel;

  /// No description provided for @planningFromAccountFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'转出账户'**
  String get planningFromAccountFieldLabel;

  /// No description provided for @planningToAccountFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'转入账户'**
  String get planningToAccountFieldLabel;

  /// No description provided for @planningCategoryFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get planningCategoryFieldLabel;

  /// No description provided for @planningFrequencyFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'频率'**
  String get planningFrequencyFieldLabel;

  /// No description provided for @planningStartDateFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'首次或单次发生日期'**
  String get planningStartDateFieldLabel;

  /// No description provided for @planningMerchantFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'商家（可选）'**
  String get planningMerchantFieldLabel;

  /// No description provided for @planningNoteFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'备注（可选）'**
  String get planningNoteFieldLabel;

  /// No description provided for @planningRequiredFieldsError.
  ///
  /// In zh, this message translates to:
  /// **'请填写名称、有效金额、账户和分类'**
  String get planningRequiredFieldsError;

  /// No description provided for @planningTransferCurrencyMismatchError.
  ///
  /// In zh, this message translates to:
  /// **'转出和转入账户的币种必须一致'**
  String get planningTransferCurrencyMismatchError;

  /// 模板或计划操作失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'计划操作失败，账本数据没有改变'**
  String get planningOperationFailed;

  /// No description provided for @planningEditTooltip.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get planningEditTooltip;

  /// No description provided for @templateDetailLine.
  ///
  /// In zh, this message translates to:
  /// **'{type} · {account} · {amount}'**
  String templateDetailLine(String type, String account, String amount);

  /// No description provided for @cashFlowRuleDetailLine.
  ///
  /// In zh, this message translates to:
  /// **'{type} · {frequency} · {date} · {amount}'**
  String cashFlowRuleDetailLine(
    String type,
    String frequency,
    String date,
    String amount,
  );

  /// No description provided for @cashFlowFrequencyOnce.
  ///
  /// In zh, this message translates to:
  /// **'单次'**
  String get cashFlowFrequencyOnce;

  /// No description provided for @cashFlowFrequencyWeekly.
  ///
  /// In zh, this message translates to:
  /// **'每周'**
  String get cashFlowFrequencyWeekly;

  /// No description provided for @cashFlowFrequencyMonthly.
  ///
  /// In zh, this message translates to:
  /// **'每月'**
  String get cashFlowFrequencyMonthly;

  /// No description provided for @cashFlowFrequencyYearly.
  ///
  /// In zh, this message translates to:
  /// **'每年'**
  String get cashFlowFrequencyYearly;

  /// No description provided for @budgetMonthlySectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'本月预算'**
  String get budgetMonthlySectionTitle;

  /// No description provided for @cashFlowForecastSectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'未来 30 天现金流'**
  String get cashFlowForecastSectionTitle;

  /// No description provided for @cashFlowManageRulesButton.
  ///
  /// In zh, this message translates to:
  /// **'管理计划'**
  String get cashFlowManageRulesButton;

  /// No description provided for @cashFlowNoUpcomingRulesMessage.
  ///
  /// In zh, this message translates to:
  /// **'未来 30 天没有启用的计划，暂不生成预测数字。'**
  String get cashFlowNoUpcomingRulesMessage;

  /// No description provided for @cashFlowCurrencyForecastTitle.
  ///
  /// In zh, this message translates to:
  /// **'{currency} 预测'**
  String cashFlowCurrencyForecastTitle(String currency);

  /// No description provided for @cashFlowForecastSummary.
  ///
  /// In zh, this message translates to:
  /// **'当前余额 {current}；计划收入 {income}；计划支出 {expense}；30 天后预计 {projected}'**
  String cashFlowForecastSummary(
    String current,
    String income,
    String expense,
    String projected,
  );

  /// No description provided for @navigationHome.
  ///
  /// In zh, this message translates to:
  /// **'首页'**
  String get navigationHome;

  /// No description provided for @navigationReports.
  ///
  /// In zh, this message translates to:
  /// **'报表'**
  String get navigationReports;

  /// No description provided for @navigationBudget.
  ///
  /// In zh, this message translates to:
  /// **'预算'**
  String get navigationBudget;

  /// No description provided for @navigationShared.
  ///
  /// In zh, this message translates to:
  /// **'共享'**
  String get navigationShared;

  /// No description provided for @navigationSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get navigationSettings;

  /// No description provided for @loginWelcomeTitle.
  ///
  /// In zh, this message translates to:
  /// **'欢迎回来'**
  String get loginWelcomeTitle;

  /// No description provided for @loginWelcomeSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'记录自己的生活，也可以和家人、朋友一起记。'**
  String get loginWelcomeSubtitle;

  /// No description provided for @loginEmailFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'邮箱'**
  String get loginEmailFieldLabel;

  /// No description provided for @loginEmailFieldHint.
  ///
  /// In zh, this message translates to:
  /// **'you@example.com'**
  String get loginEmailFieldHint;

  /// No description provided for @loginPasswordFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'密码'**
  String get loginPasswordFieldLabel;

  /// No description provided for @loginPasswordFieldHint.
  ///
  /// In zh, this message translates to:
  /// **'至少 8 位'**
  String get loginPasswordFieldHint;

  /// No description provided for @loginPrivacyNotice.
  ///
  /// In zh, this message translates to:
  /// **'登录即表示同意隐私政策'**
  String get loginPrivacyNotice;

  /// No description provided for @loginButton.
  ///
  /// In zh, this message translates to:
  /// **'登录'**
  String get loginButton;

  /// No description provided for @loginDebugAccountHint.
  ///
  /// In zh, this message translates to:
  /// **'已预填测试账号，直接点「登录」即可（仅 debug 构建可用）'**
  String get loginDebugAccountHint;

  /// No description provided for @loginOtherMethodsLabel.
  ///
  /// In zh, this message translates to:
  /// **'其他方式'**
  String get loginOtherMethodsLabel;

  /// No description provided for @loginProviderApple.
  ///
  /// In zh, this message translates to:
  /// **'Apple'**
  String get loginProviderApple;

  /// No description provided for @loginProviderGoogle.
  ///
  /// In zh, this message translates to:
  /// **'Google'**
  String get loginProviderGoogle;

  /// No description provided for @loginProviderFacebook.
  ///
  /// In zh, this message translates to:
  /// **'Facebook'**
  String get loginProviderFacebook;

  /// No description provided for @loginProviderX.
  ///
  /// In zh, this message translates to:
  /// **'X'**
  String get loginProviderX;

  /// No description provided for @loginProviderWeChat.
  ///
  /// In zh, this message translates to:
  /// **'微信'**
  String get loginProviderWeChat;

  /// No description provided for @loginWeChatUnavailableMessage.
  ///
  /// In zh, this message translates to:
  /// **'微信尚未配置、SDK 注册失败或设备未安装微信，本地账本未受影响'**
  String get loginWeChatUnavailableMessage;

  /// No description provided for @loginOfflineButton.
  ///
  /// In zh, this message translates to:
  /// **'先离线使用'**
  String get loginOfflineButton;

  /// No description provided for @loginSyncHint.
  ///
  /// In zh, this message translates to:
  /// **'配置 Firebase 并登录后，可跨设备同步个人与共同账本'**
  String get loginSyncHint;

  /// No description provided for @periodWeekLabel.
  ///
  /// In zh, this message translates to:
  /// **'周'**
  String get periodWeekLabel;

  /// No description provided for @periodMonthLabel.
  ///
  /// In zh, this message translates to:
  /// **'月'**
  String get periodMonthLabel;

  /// No description provided for @periodQuarterLabel.
  ///
  /// In zh, this message translates to:
  /// **'季度'**
  String get periodQuarterLabel;

  /// No description provided for @periodYearLabel.
  ///
  /// In zh, this message translates to:
  /// **'年'**
  String get periodYearLabel;

  /// No description provided for @reportsDateRange.
  ///
  /// In zh, this message translates to:
  /// **'{start} - {end}'**
  String reportsDateRange(String start, String end);

  /// No description provided for @reportsYearPeriod.
  ///
  /// In zh, this message translates to:
  /// **'{year} 年'**
  String reportsYearPeriod(int year);

  /// No description provided for @reportsQuarterPeriod.
  ///
  /// In zh, this message translates to:
  /// **'{year} 年第 {quarter} 季度'**
  String reportsQuarterPeriod(int year, int quarter);

  /// No description provided for @reportsMonthPeriod.
  ///
  /// In zh, this message translates to:
  /// **'{year} 年 {month} 月'**
  String reportsMonthPeriod(int year, int month);

  /// No description provided for @reportsPeriodFilterLabel.
  ///
  /// In zh, this message translates to:
  /// **'报表时间范围'**
  String get reportsPeriodFilterLabel;

  /// No description provided for @reportsTotalIncomeLabel.
  ///
  /// In zh, this message translates to:
  /// **'收入总额'**
  String get reportsTotalIncomeLabel;

  /// No description provided for @reportsTotalExpenseLabel.
  ///
  /// In zh, this message translates to:
  /// **'支出总额'**
  String get reportsTotalExpenseLabel;

  /// No description provided for @reportsBudgetRemainingLabel.
  ///
  /// In zh, this message translates to:
  /// **'预算剩余（本月）'**
  String get reportsBudgetRemainingLabel;

  /// No description provided for @reportsCategoryAmountShare.
  ///
  /// In zh, this message translates to:
  /// **'{amount} · {share}%'**
  String reportsCategoryAmountShare(String amount, String share);

  /// No description provided for @reportsBalanceChangeTitle.
  ///
  /// In zh, this message translates to:
  /// **'余额变化'**
  String get reportsBalanceChangeTitle;

  /// No description provided for @reportsViewBalanceHistoryButton.
  ///
  /// In zh, this message translates to:
  /// **'查看修改记录'**
  String get reportsViewBalanceHistoryButton;

  /// No description provided for @reportsBalanceChangeSummary.
  ///
  /// In zh, this message translates to:
  /// **'本月交易变化 {transactions} · 手动调整 {adjustments}'**
  String reportsBalanceChangeSummary(String transactions, String adjustments);

  /// No description provided for @reportsCurrencySectionTitle.
  ///
  /// In zh, this message translates to:
  /// **'{currency} 统计'**
  String reportsCurrencySectionTitle(String currency);

  /// No description provided for @reportsCurrencyBalanceChangeSummary.
  ///
  /// In zh, this message translates to:
  /// **'{currency}：本月交易变化 {transactions} · 手动调整 {adjustments}'**
  String reportsCurrencyBalanceChangeSummary(
    String currency,
    String transactions,
    String adjustments,
  );

  /// No description provided for @reportsNoBalanceChangeMessage.
  ///
  /// In zh, this message translates to:
  /// **'本月还没有交易或余额调整'**
  String get reportsNoBalanceChangeMessage;

  /// No description provided for @settingsSignedOutLabel.
  ///
  /// In zh, this message translates to:
  /// **'未登录'**
  String get settingsSignedOutLabel;

  /// No description provided for @settingsDemoSessionLabel.
  ///
  /// In zh, this message translates to:
  /// **'{label} · 演示账号（本地模拟）'**
  String settingsDemoSessionLabel(String label);

  /// No description provided for @settingsOfflineSessionLabel.
  ///
  /// In zh, this message translates to:
  /// **'离线模式，未跨设备同步'**
  String get settingsOfflineSessionLabel;

  /// No description provided for @settingsSignedInSessionLabel.
  ///
  /// In zh, this message translates to:
  /// **'{label} · 已登录'**
  String settingsSignedInSessionLabel(String label);

  /// No description provided for @settingsLedgerTitle.
  ///
  /// In zh, this message translates to:
  /// **'我的记账本'**
  String get settingsLedgerTitle;

  /// No description provided for @settingsAppearanceSection.
  ///
  /// In zh, this message translates to:
  /// **'外观'**
  String get settingsAppearanceSection;

  /// No description provided for @settingsThemeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get settingsThemeSystem;

  /// No description provided for @settingsThemeLight.
  ///
  /// In zh, this message translates to:
  /// **'浅色'**
  String get settingsThemeLight;

  /// No description provided for @settingsThemeDark.
  ///
  /// In zh, this message translates to:
  /// **'深色'**
  String get settingsThemeDark;

  /// No description provided for @settingsAccountingSection.
  ///
  /// In zh, this message translates to:
  /// **'记账与分类'**
  String get settingsAccountingSection;

  /// No description provided for @settingsCategoryManagementTitle.
  ///
  /// In zh, this message translates to:
  /// **'分类管理'**
  String get settingsCategoryManagementTitle;

  /// No description provided for @settingsCategoryCount.
  ///
  /// In zh, this message translates to:
  /// **'一级 {categories} 个 · 二级 {subcategories} 个'**
  String settingsCategoryCount(int categories, int subcategories);

  /// No description provided for @settingsAccountManagementTitle.
  ///
  /// In zh, this message translates to:
  /// **'账户管理'**
  String get settingsAccountManagementTitle;

  /// No description provided for @settingsAccountManagementSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'余额、类型与个人/共同归属'**
  String get settingsAccountManagementSubtitle;

  /// No description provided for @settingsDataPrivacySection.
  ///
  /// In zh, this message translates to:
  /// **'数据与隐私'**
  String get settingsDataPrivacySection;

  /// No description provided for @settingsCloudSyncTitle.
  ///
  /// In zh, this message translates to:
  /// **'云端同步'**
  String get settingsCloudSyncTitle;

  /// No description provided for @settingsSyncStatusLoading.
  ///
  /// In zh, this message translates to:
  /// **'正在读取本地同步状态'**
  String get settingsSyncStatusLoading;

  /// No description provided for @settingsSyncStatusWithPending.
  ///
  /// In zh, this message translates to:
  /// **'{status} · {count} 项待同步'**
  String settingsSyncStatusWithPending(String status, int count);

  /// No description provided for @settingsCloudIdentityTitle.
  ///
  /// In zh, this message translates to:
  /// **'跨设备与家庭协作'**
  String get settingsCloudIdentityTitle;

  /// No description provided for @settingsCloudIdentitySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'为当前本地账本启用匿名云端身份'**
  String get settingsCloudIdentitySubtitle;

  /// No description provided for @settingsCloudIdentityUnavailableSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'Firebase 尚未配置，本地功能不受影响'**
  String get settingsCloudIdentityUnavailableSubtitle;

  /// No description provided for @settingsCloudIdentityEnabledMessage.
  ///
  /// In zh, this message translates to:
  /// **'云端身份已启用，现有本地变更将在同步时上传'**
  String get settingsCloudIdentityEnabledMessage;

  /// No description provided for @settingsCloudIdentityFailedMessage.
  ///
  /// In zh, this message translates to:
  /// **'云端身份启用失败，本地账本未受影响'**
  String get settingsCloudIdentityFailedMessage;

  /// No description provided for @settingsLocalRecoveryWarningTitle.
  ///
  /// In zh, this message translates to:
  /// **'当前账本只保存在这台设备'**
  String get settingsLocalRecoveryWarningTitle;

  /// No description provided for @settingsLocalRecoveryWarningMessage.
  ///
  /// In zh, this message translates to:
  /// **'卸载 App、清除应用数据或换机后无法自动恢复。请先导出结构化备份，或启用云端身份。'**
  String get settingsLocalRecoveryWarningMessage;

  /// No description provided for @settingsUsageSection.
  ///
  /// In zh, this message translates to:
  /// **'使用方式'**
  String get settingsUsageSection;

  /// No description provided for @settingsOfflineAccountingTitle.
  ///
  /// In zh, this message translates to:
  /// **'手动离线记账'**
  String get settingsOfflineAccountingTitle;

  /// No description provided for @settingsOfflineAccountingSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'无网络也可以继续记录'**
  String get settingsOfflineAccountingSubtitle;

  /// No description provided for @settingsEnabledLabel.
  ///
  /// In zh, this message translates to:
  /// **'已启用'**
  String get settingsEnabledLabel;

  /// No description provided for @settingsOcrTitle.
  ///
  /// In zh, this message translates to:
  /// **'图片/PDF 结构化预填'**
  String get settingsOcrTitle;

  /// No description provided for @settingsOcrUnavailableSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'Firebase AI 尚未配置，不会自动写入交易'**
  String get settingsOcrUnavailableSubtitle;

  /// No description provided for @settingsOcrAvailableSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'可识别图片/PDF并预填，保存前必须人工确认'**
  String get settingsOcrAvailableSubtitle;

  /// No description provided for @settingsRequiresFirebaseLabel.
  ///
  /// In zh, this message translates to:
  /// **'需配置'**
  String get settingsRequiresFirebaseLabel;

  /// No description provided for @settingsOcrConfigurationMessage.
  ///
  /// In zh, this message translates to:
  /// **'Firebase 项目尚未配置。OCR 启用后也只会预填表单，必须由您检查并手动保存。'**
  String get settingsOcrConfigurationMessage;

  /// No description provided for @settingsOcrAvailableMessage.
  ///
  /// In zh, this message translates to:
  /// **'在记账表单添加图片或 PDF 后，点击识别按钮即可结构化预填。识别结果不会自动保存，低可信度字段会明确提示复核。'**
  String get settingsOcrAvailableMessage;

  /// No description provided for @settingsBankSyncTitle.
  ///
  /// In zh, this message translates to:
  /// **'银行账户同步'**
  String get settingsBankSyncTitle;

  /// No description provided for @settingsBankSyncSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'本产品不提供此功能'**
  String get settingsBankSyncSubtitle;

  /// No description provided for @settingsNotProvidedLabel.
  ///
  /// In zh, this message translates to:
  /// **'不提供'**
  String get settingsNotProvidedLabel;

  /// No description provided for @settingsAboutSection.
  ///
  /// In zh, this message translates to:
  /// **'关于'**
  String get settingsAboutSection;

  /// No description provided for @settingsDataAutonomyTitle.
  ///
  /// In zh, this message translates to:
  /// **'隐私与数据自主权'**
  String get settingsDataAutonomyTitle;

  /// No description provided for @settingsDataAutonomySubtitle.
  ///
  /// In zh, this message translates to:
  /// **'导入、导出和回滚自己的账本数据'**
  String get settingsDataAutonomySubtitle;

  /// No description provided for @settingsSignOutTitle.
  ///
  /// In zh, this message translates to:
  /// **'退出当前账号'**
  String get settingsSignOutTitle;

  /// No description provided for @settingsSignOutSubtitle.
  ///
  /// In zh, this message translates to:
  /// **'本地数据不会被自动删除'**
  String get settingsSignOutSubtitle;

  /// No description provided for @categoryManagementPageTitle.
  ///
  /// In zh, this message translates to:
  /// **'分类管理'**
  String get categoryManagementPageTitle;

  /// 分类加载失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'分类加载失败，请重试'**
  String get categoryLoadErrorMessage;

  /// No description provided for @categoryManagementDescription.
  ///
  /// In zh, this message translates to:
  /// **'设置和记账使用同一套一级/二级分类。'**
  String get categoryManagementDescription;

  /// No description provided for @categoryMyCategoriesTitle.
  ///
  /// In zh, this message translates to:
  /// **'我的分类'**
  String get categoryMyCategoriesTitle;

  /// No description provided for @categoryAddLevel1Button.
  ///
  /// In zh, this message translates to:
  /// **'+ 一级分类'**
  String get categoryAddLevel1Button;

  /// No description provided for @categoryAddLevel2Button.
  ///
  /// In zh, this message translates to:
  /// **'+ 二级分类'**
  String get categoryAddLevel2Button;

  /// No description provided for @categorySharingDescription.
  ///
  /// In zh, this message translates to:
  /// **'个人账户与共同账户的交易使用同一套分类规则。'**
  String get categorySharingDescription;

  /// No description provided for @categoryPickerTitle.
  ///
  /// In zh, this message translates to:
  /// **'选择分类'**
  String get categoryPickerTitle;

  /// No description provided for @categoryUnknownLabel.
  ///
  /// In zh, this message translates to:
  /// **'未知分类'**
  String get categoryUnknownLabel;

  /// No description provided for @entryInvalidExpressionError.
  ///
  /// In zh, this message translates to:
  /// **'请输入正确的金额表达式'**
  String get entryInvalidExpressionError;

  /// No description provided for @entrySavedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'已保存这笔记账'**
  String get entrySavedSnackbar;

  /// No description provided for @entryUpdatedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'已更新这笔记账'**
  String get entryUpdatedSnackbar;

  /// 交易保存失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'保存失败，账本数据没有改变'**
  String get entrySaveFailedMessage;

  /// No description provided for @entryTransferScopeMismatchMessage.
  ///
  /// In zh, this message translates to:
  /// **'个人账户与共同账户不能直接互转，以免家庭同步泄漏私有账户信息'**
  String get entryTransferScopeMismatchMessage;

  /// No description provided for @entryAccountCurrencyMismatchError.
  ///
  /// In zh, this message translates to:
  /// **'所选账户币种必须一致，且要与交易币种相同'**
  String get entryAccountCurrencyMismatchError;

  /// No description provided for @entrySheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'记一笔'**
  String get entrySheetTitle;

  /// No description provided for @entryEditSheetTitle.
  ///
  /// In zh, this message translates to:
  /// **'编辑记账'**
  String get entryEditSheetTitle;

  /// No description provided for @entryCategoryFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get entryCategoryFieldLabel;

  /// No description provided for @entryCategoryPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'请选择分类'**
  String get entryCategoryPlaceholder;

  /// No description provided for @entryAccountFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'账户'**
  String get entryAccountFieldLabel;

  /// No description provided for @entryAccountPlaceholder.
  ///
  /// In zh, this message translates to:
  /// **'请选择账户'**
  String get entryAccountPlaceholder;

  /// No description provided for @entryMerchantFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'商家'**
  String get entryMerchantFieldLabel;

  /// No description provided for @entryDateFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'日期'**
  String get entryDateFieldLabel;

  /// No description provided for @entryNoteFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'备注'**
  String get entryNoteFieldLabel;

  /// No description provided for @entryOptionalHint.
  ///
  /// In zh, this message translates to:
  /// **'可选'**
  String get entryOptionalHint;

  /// No description provided for @entryDialogConfirm.
  ///
  /// In zh, this message translates to:
  /// **'确定'**
  String get entryDialogConfirm;

  /// No description provided for @homeSelectDateRange.
  ///
  /// In zh, this message translates to:
  /// **'选择日期范围'**
  String get homeSelectDateRange;

  /// No description provided for @homeTodayLabel.
  ///
  /// In zh, this message translates to:
  /// **'今天'**
  String get homeTodayLabel;

  /// No description provided for @homeYesterdayLabel.
  ///
  /// In zh, this message translates to:
  /// **'昨天'**
  String get homeYesterdayLabel;

  /// No description provided for @homeTransactionsTitle.
  ///
  /// In zh, this message translates to:
  /// **'交易流水'**
  String get homeTransactionsTitle;

  /// No description provided for @homePeriodFilterLabel.
  ///
  /// In zh, this message translates to:
  /// **'交易时间范围'**
  String get homePeriodFilterLabel;

  /// No description provided for @homeIncomeExpenseSummaryTitle.
  ///
  /// In zh, this message translates to:
  /// **'本期收支'**
  String get homeIncomeExpenseSummaryTitle;

  /// No description provided for @homeIncomeLabel.
  ///
  /// In zh, this message translates to:
  /// **'收入'**
  String get homeIncomeLabel;

  /// No description provided for @homeExpenseLabel.
  ///
  /// In zh, this message translates to:
  /// **'支出'**
  String get homeExpenseLabel;

  /// No description provided for @homeNoSettledActivityMessage.
  ///
  /// In zh, this message translates to:
  /// **'这段时间还没有已结算的收入或支出'**
  String get homeNoSettledActivityMessage;

  /// No description provided for @homeTransactionMeta.
  ///
  /// In zh, this message translates to:
  /// **'{date} · {category}'**
  String homeTransactionMeta(String date, String category);

  /// No description provided for @homeAccountBalancesTitle.
  ///
  /// In zh, this message translates to:
  /// **'账户余额（按币种）'**
  String get homeAccountBalancesTitle;

  /// No description provided for @homeNoAccountsBalanceMessage.
  ///
  /// In zh, this message translates to:
  /// **'还没有账户余额'**
  String get homeNoAccountsBalanceMessage;

  /// No description provided for @transactionActionsTooltip.
  ///
  /// In zh, this message translates to:
  /// **'交易操作'**
  String get transactionActionsTooltip;

  /// No description provided for @transactionEditAction.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get transactionEditAction;

  /// No description provided for @transactionDeleteAction.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get transactionDeleteAction;

  /// No description provided for @transactionDeleteConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'删除交易'**
  String get transactionDeleteConfirmTitle;

  /// No description provided for @transactionDeleteConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'删除后会同步恢复受影响账户的余额，确定继续吗？'**
  String get transactionDeleteConfirmMessage;

  /// No description provided for @transactionDeletedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'交易已删除，账户余额已恢复'**
  String get transactionDeletedSnackbar;

  /// 交易删除失败时不暴露内部异常的提示
  ///
  /// In zh, this message translates to:
  /// **'删除失败，账本数据没有改变'**
  String get transactionDeleteFailedMessage;

  /// No description provided for @seedAccountCash.
  ///
  /// In zh, this message translates to:
  /// **'现金钱包'**
  String get seedAccountCash;

  /// No description provided for @seedAccountCreditCard.
  ///
  /// In zh, this message translates to:
  /// **'信用卡'**
  String get seedAccountCreditCard;

  /// No description provided for @seedAccountChecking.
  ///
  /// In zh, this message translates to:
  /// **'银行卡账本'**
  String get seedAccountChecking;

  /// No description provided for @seedCategoryFood.
  ///
  /// In zh, this message translates to:
  /// **'食品酒水'**
  String get seedCategoryFood;

  /// No description provided for @seedCategoryTransport.
  ///
  /// In zh, this message translates to:
  /// **'行车交通'**
  String get seedCategoryTransport;

  /// No description provided for @seedCategoryHousing.
  ///
  /// In zh, this message translates to:
  /// **'居家物业'**
  String get seedCategoryHousing;

  /// No description provided for @seedCategoryCommunication.
  ///
  /// In zh, this message translates to:
  /// **'交流通讯'**
  String get seedCategoryCommunication;

  /// No description provided for @seedCategoryClothing.
  ///
  /// In zh, this message translates to:
  /// **'衣服饰品'**
  String get seedCategoryClothing;

  /// No description provided for @seedCategoryEntertainment.
  ///
  /// In zh, this message translates to:
  /// **'休闲娱乐'**
  String get seedCategoryEntertainment;

  /// No description provided for @seedCategoryHealth.
  ///
  /// In zh, this message translates to:
  /// **'医疗保健'**
  String get seedCategoryHealth;

  /// No description provided for @seedCategoryEducation.
  ///
  /// In zh, this message translates to:
  /// **'学习进修'**
  String get seedCategoryEducation;

  /// No description provided for @seedSubcategoryFoodMeal.
  ///
  /// In zh, this message translates to:
  /// **'早餐晚餐'**
  String get seedSubcategoryFoodMeal;

  /// No description provided for @seedSubcategoryFoodDrink.
  ///
  /// In zh, this message translates to:
  /// **'烟酒茶'**
  String get seedSubcategoryFoodDrink;

  /// No description provided for @seedSubcategoryFoodSnack.
  ///
  /// In zh, this message translates to:
  /// **'水果零食'**
  String get seedSubcategoryFoodSnack;

  /// No description provided for @seedSubcategoryFoodOther.
  ///
  /// In zh, this message translates to:
  /// **'其他支出'**
  String get seedSubcategoryFoodOther;

  /// No description provided for @seedSubcategoryTransportBus.
  ///
  /// In zh, this message translates to:
  /// **'公交地铁'**
  String get seedSubcategoryTransportBus;

  /// No description provided for @seedSubcategoryTransportTaxi.
  ///
  /// In zh, this message translates to:
  /// **'打车租车'**
  String get seedSubcategoryTransportTaxi;

  /// No description provided for @seedSubcategoryTransportFuel.
  ///
  /// In zh, this message translates to:
  /// **'加油'**
  String get seedSubcategoryTransportFuel;

  /// No description provided for @seedSubcategoryTransportParking.
  ///
  /// In zh, this message translates to:
  /// **'停车'**
  String get seedSubcategoryTransportParking;

  /// No description provided for @seedSubcategoryHousingRent.
  ///
  /// In zh, this message translates to:
  /// **'房租'**
  String get seedSubcategoryHousingRent;

  /// No description provided for @seedSubcategoryHousingUtility.
  ///
  /// In zh, this message translates to:
  /// **'水电煤'**
  String get seedSubcategoryHousingUtility;

  /// No description provided for @seedSubcategoryHousingDaily.
  ///
  /// In zh, this message translates to:
  /// **'日常用品'**
  String get seedSubcategoryHousingDaily;

  /// No description provided for @seedSubcategoryHousingRepair.
  ///
  /// In zh, this message translates to:
  /// **'维修保养'**
  String get seedSubcategoryHousingRepair;

  /// No description provided for @seedSubcategoryCommunicationPhone.
  ///
  /// In zh, this message translates to:
  /// **'手机话费'**
  String get seedSubcategoryCommunicationPhone;

  /// No description provided for @seedSubcategoryCommunicationInternet.
  ///
  /// In zh, this message translates to:
  /// **'上网费'**
  String get seedSubcategoryCommunicationInternet;

  /// No description provided for @seedSubcategoryCommunicationSocial.
  ///
  /// In zh, this message translates to:
  /// **'社交聚会'**
  String get seedSubcategoryCommunicationSocial;

  /// No description provided for @seedSubcategoryCommunicationGift.
  ///
  /// In zh, this message translates to:
  /// **'礼物请客'**
  String get seedSubcategoryCommunicationGift;

  /// No description provided for @seedSubcategoryClothingWear.
  ///
  /// In zh, this message translates to:
  /// **'衣服鞋帽'**
  String get seedSubcategoryClothingWear;

  /// No description provided for @seedSubcategoryClothingBeauty.
  ///
  /// In zh, this message translates to:
  /// **'美容美发'**
  String get seedSubcategoryClothingBeauty;

  /// No description provided for @seedSubcategoryClothingAccessory.
  ///
  /// In zh, this message translates to:
  /// **'饰品'**
  String get seedSubcategoryClothingAccessory;

  /// No description provided for @seedSubcategoryClothingCare.
  ///
  /// In zh, this message translates to:
  /// **'洗护'**
  String get seedSubcategoryClothingCare;

  /// No description provided for @seedSubcategoryEntertainmentMovie.
  ///
  /// In zh, this message translates to:
  /// **'电影演出'**
  String get seedSubcategoryEntertainmentMovie;

  /// No description provided for @seedSubcategoryEntertainmentGame.
  ///
  /// In zh, this message translates to:
  /// **'游戏'**
  String get seedSubcategoryEntertainmentGame;

  /// No description provided for @seedSubcategoryEntertainmentTravel.
  ///
  /// In zh, this message translates to:
  /// **'旅行'**
  String get seedSubcategoryEntertainmentTravel;

  /// No description provided for @seedSubcategoryEntertainmentSport.
  ///
  /// In zh, this message translates to:
  /// **'运动'**
  String get seedSubcategoryEntertainmentSport;

  /// No description provided for @seedSubcategoryHealthMedicine.
  ///
  /// In zh, this message translates to:
  /// **'买药'**
  String get seedSubcategoryHealthMedicine;

  /// No description provided for @seedSubcategoryHealthClinic.
  ///
  /// In zh, this message translates to:
  /// **'看病'**
  String get seedSubcategoryHealthClinic;

  /// No description provided for @seedSubcategoryHealthInsurance.
  ///
  /// In zh, this message translates to:
  /// **'保险'**
  String get seedSubcategoryHealthInsurance;

  /// No description provided for @seedSubcategoryHealthCare.
  ///
  /// In zh, this message translates to:
  /// **'保健'**
  String get seedSubcategoryHealthCare;

  /// No description provided for @seedSubcategoryEducationBook.
  ///
  /// In zh, this message translates to:
  /// **'书籍'**
  String get seedSubcategoryEducationBook;

  /// No description provided for @seedSubcategoryEducationCourse.
  ///
  /// In zh, this message translates to:
  /// **'课程'**
  String get seedSubcategoryEducationCourse;

  /// No description provided for @seedSubcategoryEducationTraining.
  ///
  /// In zh, this message translates to:
  /// **'培训'**
  String get seedSubcategoryEducationTraining;

  /// No description provided for @seedSubcategoryEducationExam.
  ///
  /// In zh, this message translates to:
  /// **'考试'**
  String get seedSubcategoryEducationExam;

  /// No description provided for @loginFailedGeneric.
  ///
  /// In zh, this message translates to:
  /// **'登录未完成，请检查网络或 Firebase 配置后重试'**
  String get loginFailedGeneric;

  /// No description provided for @loginFirebaseUnavailableMessage.
  ///
  /// In zh, this message translates to:
  /// **'Firebase 项目尚未配置，云端登录暂不可用；您仍可先离线使用'**
  String get loginFirebaseUnavailableMessage;

  /// No description provided for @loginAccountConflictMessage.
  ///
  /// In zh, this message translates to:
  /// **'该登录方式已属于另一个账号，本地账本未被覆盖；请先确认账号合并方式'**
  String get loginAccountConflictMessage;

  /// No description provided for @accountLocalOperatorLabel.
  ///
  /// In zh, this message translates to:
  /// **'本地用户'**
  String get accountLocalOperatorLabel;

  /// No description provided for @authAnonymousUserLabel.
  ///
  /// In zh, this message translates to:
  /// **'匿名用户'**
  String get authAnonymousUserLabel;

  /// No description provided for @authUnknownUserLabel.
  ///
  /// In zh, this message translates to:
  /// **'未知用户'**
  String get authUnknownUserLabel;

  /// No description provided for @fileTypeCsvLabel.
  ///
  /// In zh, this message translates to:
  /// **'CSV 文件'**
  String get fileTypeCsvLabel;

  /// No description provided for @fileTypeExcelLabel.
  ///
  /// In zh, this message translates to:
  /// **'Excel 文件'**
  String get fileTypeExcelLabel;

  /// No description provided for @structuredBackupDescription.
  ///
  /// In zh, this message translates to:
  /// **'完整备份包含账户、分类、流水、附件、预算、余额审计、导入批次与映射规则、模板和现金流计划，使用稳定 JSON 结构便于迁移和恢复。'**
  String get structuredBackupDescription;

  /// No description provided for @structuredBackupButton.
  ///
  /// In zh, this message translates to:
  /// **'导出完整结构化备份'**
  String get structuredBackupButton;

  /// No description provided for @structuredBackupSelectRestoreButton.
  ///
  /// In zh, this message translates to:
  /// **'选择 JSON 备份恢复'**
  String get structuredBackupSelectRestoreButton;

  /// No description provided for @structuredBackupFileTypeLabel.
  ///
  /// In zh, this message translates to:
  /// **'记账结构化备份'**
  String get structuredBackupFileTypeLabel;

  /// No description provided for @structuredBackupInvalidMessage.
  ///
  /// In zh, this message translates to:
  /// **'该文件不是有效或受支持的记账备份'**
  String get structuredBackupInvalidMessage;

  /// No description provided for @structuredBackupPreviewSummary.
  ///
  /// In zh, this message translates to:
  /// **'校验通过：{accounts} 个账户、{transactions} 笔交易、{attachments} 个附件、{budgets} 个预算、{adjustments} 条余额审计'**
  String structuredBackupPreviewSummary(
    int accounts,
    int transactions,
    int attachments,
    int budgets,
    int adjustments,
  );

  /// No description provided for @structuredBackupRestoreButton.
  ///
  /// In zh, this message translates to:
  /// **'恢复此备份'**
  String get structuredBackupRestoreButton;

  /// No description provided for @structuredBackupRestoreConfirmTitle.
  ///
  /// In zh, this message translates to:
  /// **'替换全部本地数据'**
  String get structuredBackupRestoreConfirmTitle;

  /// No description provided for @structuredBackupRestoreConfirmMessage.
  ///
  /// In zh, this message translates to:
  /// **'恢复会删除当前本地账本并替换成所选备份。该操作无法直接撤销，请先确认当前数据已经另行备份。'**
  String get structuredBackupRestoreConfirmMessage;

  /// No description provided for @structuredBackupRestoreConfirmButton.
  ///
  /// In zh, this message translates to:
  /// **'确认替换'**
  String get structuredBackupRestoreConfirmButton;

  /// No description provided for @structuredBackupRestoreSuccess.
  ///
  /// In zh, this message translates to:
  /// **'结构化备份已恢复'**
  String get structuredBackupRestoreSuccess;

  /// No description provided for @weChatFileShareButton.
  ///
  /// In zh, this message translates to:
  /// **'发送文件到微信'**
  String get weChatFileShareButton;

  /// No description provided for @weChatFileShareUnavailableMessage.
  ///
  /// In zh, this message translates to:
  /// **'微信尚未配置、SDK 注册失败或设备未安装微信，请继续使用系统分享'**
  String get weChatFileShareUnavailableMessage;

  /// No description provided for @weChatFileShareLaunchFailedMessage.
  ///
  /// In zh, this message translates to:
  /// **'微信未接受文件分享请求，请继续使用系统分享'**
  String get weChatFileShareLaunchFailedMessage;

  /// No description provided for @syncStatusTitle.
  ///
  /// In zh, this message translates to:
  /// **'云端同步'**
  String get syncStatusTitle;

  /// No description provided for @syncNowButton.
  ///
  /// In zh, this message translates to:
  /// **'立即同步'**
  String get syncNowButton;

  /// No description provided for @syncRetryButton.
  ///
  /// In zh, this message translates to:
  /// **'重试失败项'**
  String get syncRetryButton;

  /// No description provided for @syncStatusUnavailable.
  ///
  /// In zh, this message translates to:
  /// **'云端未配置，本地功能可正常使用'**
  String get syncStatusUnavailable;

  /// No description provided for @syncStatusLocalOnly.
  ///
  /// In zh, this message translates to:
  /// **'当前为纯本地账本，尚未启用云端身份'**
  String get syncStatusLocalOnly;

  /// No description provided for @syncStatusOffline.
  ///
  /// In zh, this message translates to:
  /// **'网络不可用，变更已在本地排队'**
  String get syncStatusOffline;

  /// No description provided for @syncStatusQueued.
  ///
  /// In zh, this message translates to:
  /// **'变更已保存在本地，等待上传'**
  String get syncStatusQueued;

  /// No description provided for @syncStatusIdle.
  ///
  /// In zh, this message translates to:
  /// **'已完成同步'**
  String get syncStatusIdle;

  /// No description provided for @syncStatusSyncing.
  ///
  /// In zh, this message translates to:
  /// **'正在同步'**
  String get syncStatusSyncing;

  /// No description provided for @syncStatusConflict.
  ///
  /// In zh, this message translates to:
  /// **'存在需要确认的版本冲突'**
  String get syncStatusConflict;

  /// No description provided for @syncStatusError.
  ///
  /// In zh, this message translates to:
  /// **'同步失败，数据仍保留在本地'**
  String get syncStatusError;

  /// No description provided for @syncPendingCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项待同步'**
  String syncPendingCount(int count);

  /// No description provided for @syncConflictCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 项冲突'**
  String syncConflictCount(int count);

  /// No description provided for @syncLastErrorGeneric.
  ///
  /// In zh, this message translates to:
  /// **'最近一次同步失败，数据仍保留在本地'**
  String get syncLastErrorGeneric;

  /// No description provided for @syncConflictsTitle.
  ///
  /// In zh, this message translates to:
  /// **'待处理冲突'**
  String get syncConflictsTitle;

  /// No description provided for @syncNoConflicts.
  ///
  /// In zh, this message translates to:
  /// **'当前没有待处理冲突'**
  String get syncNoConflicts;

  /// No description provided for @syncConflictEntity.
  ///
  /// In zh, this message translates to:
  /// **'{type} · {id}'**
  String syncConflictEntity(String type, String id);

  /// No description provided for @syncKeepLocalButton.
  ///
  /// In zh, this message translates to:
  /// **'保留本地版本'**
  String get syncKeepLocalButton;

  /// No description provided for @syncUseRemoteButton.
  ///
  /// In zh, this message translates to:
  /// **'使用云端版本'**
  String get syncUseRemoteButton;

  /// No description provided for @syncEntityAccount.
  ///
  /// In zh, this message translates to:
  /// **'账户'**
  String get syncEntityAccount;

  /// No description provided for @syncEntityCategory.
  ///
  /// In zh, this message translates to:
  /// **'分类'**
  String get syncEntityCategory;

  /// No description provided for @syncEntitySubcategory.
  ///
  /// In zh, this message translates to:
  /// **'二级分类'**
  String get syncEntitySubcategory;

  /// No description provided for @syncEntityTransaction.
  ///
  /// In zh, this message translates to:
  /// **'交易'**
  String get syncEntityTransaction;

  /// No description provided for @syncEntityAttachment.
  ///
  /// In zh, this message translates to:
  /// **'附件'**
  String get syncEntityAttachment;

  /// No description provided for @syncEntityBudget.
  ///
  /// In zh, this message translates to:
  /// **'预算'**
  String get syncEntityBudget;

  /// No description provided for @syncEntityBalanceAdjustment.
  ///
  /// In zh, this message translates to:
  /// **'余额审计'**
  String get syncEntityBalanceAdjustment;

  /// No description provided for @syncEntityTransactionTemplate.
  ///
  /// In zh, this message translates to:
  /// **'交易模板'**
  String get syncEntityTransactionTemplate;

  /// No description provided for @syncEntityCashFlowRule.
  ///
  /// In zh, this message translates to:
  /// **'现金流规则'**
  String get syncEntityCashFlowRule;

  /// No description provided for @syncEntityFullLedger.
  ///
  /// In zh, this message translates to:
  /// **'完整账本'**
  String get syncEntityFullLedger;

  /// No description provided for @syncActionFailedGeneric.
  ///
  /// In zh, this message translates to:
  /// **'同步操作失败，请稍后重试'**
  String get syncActionFailedGeneric;

  /// No description provided for @accountSharedOfflineMessage.
  ///
  /// In zh, this message translates to:
  /// **'未加入云端家庭时，共同账户只保存在本机；创建或加入家庭后才会同步给成员。'**
  String get accountSharedOfflineMessage;

  /// No description provided for @familyCloudCollaborationTitle.
  ///
  /// In zh, this message translates to:
  /// **'家庭云端协作'**
  String get familyCloudCollaborationTitle;

  /// No description provided for @familyFirebaseUnavailableMessage.
  ///
  /// In zh, this message translates to:
  /// **'Firebase 尚未配置，家庭邀请和成员同步不可用；本地个人记账、共同账户和导入导出仍可正常使用。'**
  String get familyFirebaseUnavailableMessage;

  /// No description provided for @familyCloudIdentityRequiredMessage.
  ///
  /// In zh, this message translates to:
  /// **'先启用云端身份，才能创建或加入家庭；现有本地账本不会被覆盖。'**
  String get familyCloudIdentityRequiredMessage;

  /// No description provided for @familyEnableCloudIdentityAction.
  ///
  /// In zh, this message translates to:
  /// **'启用云端身份'**
  String get familyEnableCloudIdentityAction;

  /// No description provided for @familyUnknownErrorMessage.
  ///
  /// In zh, this message translates to:
  /// **'家庭操作未完成，请稍后重试'**
  String get familyUnknownErrorMessage;

  /// No description provided for @familyInviteInvalidMessage.
  ///
  /// In zh, this message translates to:
  /// **'邀请码无效或不存在'**
  String get familyInviteInvalidMessage;

  /// No description provided for @familyInviteExpiredMessage.
  ///
  /// In zh, this message translates to:
  /// **'邀请码已过期'**
  String get familyInviteExpiredMessage;

  /// No description provided for @familyInviteUsedMessage.
  ///
  /// In zh, this message translates to:
  /// **'邀请码已被使用'**
  String get familyInviteUsedMessage;

  /// No description provided for @familyInviteRevokedMessage.
  ///
  /// In zh, this message translates to:
  /// **'邀请码已撤销'**
  String get familyInviteRevokedMessage;

  /// No description provided for @familyPermissionDeniedMessage.
  ///
  /// In zh, this message translates to:
  /// **'当前成员没有执行此操作的权限'**
  String get familyPermissionDeniedMessage;

  /// No description provided for @familyAlreadyJoinedMessage.
  ///
  /// In zh, this message translates to:
  /// **'当前账号已经加入一个家庭'**
  String get familyAlreadyJoinedMessage;

  /// No description provided for @familyNotFoundMessage.
  ///
  /// In zh, this message translates to:
  /// **'家庭或成员记录不存在'**
  String get familyNotFoundMessage;

  /// No description provided for @familyNoHouseholdTitle.
  ///
  /// In zh, this message translates to:
  /// **'尚未加入家庭'**
  String get familyNoHouseholdTitle;

  /// No description provided for @familyNoHouseholdMessage.
  ///
  /// In zh, this message translates to:
  /// **'你可以创建一个家庭成为所有者，或使用一次性邀请码加入现有家庭。'**
  String get familyNoHouseholdMessage;

  /// No description provided for @familyCreateAction.
  ///
  /// In zh, this message translates to:
  /// **'创建家庭'**
  String get familyCreateAction;

  /// No description provided for @familyJoinAction.
  ///
  /// In zh, this message translates to:
  /// **'加入家庭'**
  String get familyJoinAction;

  /// No description provided for @familyCreateDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'创建家庭'**
  String get familyCreateDialogTitle;

  /// No description provided for @familyHouseholdNameFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'家庭名称'**
  String get familyHouseholdNameFieldLabel;

  /// No description provided for @familyCreatedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'已创建「{name}」'**
  String familyCreatedSnackbar(String name);

  /// No description provided for @familyJoinDialogTitle.
  ///
  /// In zh, this message translates to:
  /// **'使用邀请码加入'**
  String get familyJoinDialogTitle;

  /// No description provided for @familyInviteCodeFieldLabel.
  ///
  /// In zh, this message translates to:
  /// **'一次性邀请码'**
  String get familyInviteCodeFieldLabel;

  /// No description provided for @familyJoinedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'已加入「{name}」'**
  String familyJoinedSnackbar(String name);

  /// No description provided for @familyMemberCount.
  ///
  /// In zh, this message translates to:
  /// **'{count} 位成员'**
  String familyMemberCount(int count);

  /// No description provided for @familyMembersTitle.
  ///
  /// In zh, this message translates to:
  /// **'家庭成员'**
  String get familyMembersTitle;

  /// No description provided for @familyRoleOwner.
  ///
  /// In zh, this message translates to:
  /// **'所有者'**
  String get familyRoleOwner;

  /// No description provided for @familyRoleMember.
  ///
  /// In zh, this message translates to:
  /// **'成员'**
  String get familyRoleMember;

  /// No description provided for @familyCreateInviteAction.
  ///
  /// In zh, this message translates to:
  /// **'创建一次性邀请'**
  String get familyCreateInviteAction;

  /// No description provided for @familyInviteCreatedTitle.
  ///
  /// In zh, this message translates to:
  /// **'邀请已创建'**
  String get familyInviteCreatedTitle;

  /// No description provided for @familyInviteCreatedDescription.
  ///
  /// In zh, this message translates to:
  /// **'将下面的邀请码发给一位家庭成员。邀请码仅可成功使用一次。'**
  String get familyInviteCreatedDescription;

  /// No description provided for @familyInviteExpiresAt.
  ///
  /// In zh, this message translates to:
  /// **'有效期至 {date}'**
  String familyInviteExpiresAt(String date);

  /// No description provided for @familyRevokeInviteAction.
  ///
  /// In zh, this message translates to:
  /// **'立即撤销'**
  String get familyRevokeInviteAction;

  /// No description provided for @familyInviteDoneAction.
  ///
  /// In zh, this message translates to:
  /// **'完成'**
  String get familyInviteDoneAction;

  /// No description provided for @familyInviteRevokedSnackbar.
  ///
  /// In zh, this message translates to:
  /// **'邀请已撤销'**
  String get familyInviteRevokedSnackbar;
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
