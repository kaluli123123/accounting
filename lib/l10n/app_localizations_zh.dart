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
}
