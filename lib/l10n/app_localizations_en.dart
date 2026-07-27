// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Accounting';

  @override
  String get categoryDialogCancel => 'Cancel';

  @override
  String get categoryDialogAdd => 'Add';

  @override
  String get categoryDialogDelete => 'Delete';

  @override
  String get categoryNameFieldHint => 'Category name';

  @override
  String get categoryNameRequiredError => 'Please enter a category name';

  @override
  String get categoryAddLevel1Title => 'Add category';

  @override
  String get categoryAddLevel2Title => 'Add subcategory';

  @override
  String get categoryDeleteLevel1Title => 'Delete category';

  @override
  String categoryDeleteLevel1Message(String name) {
    return 'Delete \"$name\"? Its subcategories will be deleted too.';
  }

  @override
  String get categoryDeleteLevel2Title => 'Delete subcategory';

  @override
  String categoryDeleteLevel2Message(String name) {
    return 'Delete \"$name\"?';
  }

  @override
  String categoryAddedLevel1Snackbar(String name) {
    return 'Added category \"$name\"';
  }

  @override
  String categoryDeletedLevel1Snackbar(String name) {
    return 'Deleted category \"$name\"';
  }

  @override
  String categoryAddedLevel2Snackbar(String name) {
    return 'Added subcategory \"$name\"';
  }

  @override
  String categoryDeletedLevel2Snackbar(String name) {
    return 'Deleted subcategory \"$name\"';
  }

  @override
  String get categoryEmptyStateMessage =>
      'No categories yet. Tap \"+ Category\" above to create one.';

  @override
  String get categoryEditModeEnter => 'Edit';

  @override
  String get categoryEditModeExit => 'Done';

  @override
  String get screenshotSuggestionMessage =>
      'New screenshot detected - use it for this entry?';

  @override
  String get screenshotSuggestionUseAction => 'Use';

  @override
  String get screenshotSuggestionAttachedLabel => 'Screenshot attached';

  @override
  String get screenshotDetectionSettingTitle => 'Auto-detect screenshots';

  @override
  String get screenshotDetectionSettingSubtitle =>
      'Suggest using your latest screenshot when you return to the app';

  @override
  String get accountManagementPageTitle => 'Accounts';

  @override
  String get accountAddButtonLabel => '+ Add account';

  @override
  String get accountAddDialogTitle => 'Add account';

  @override
  String get accountDialogCancel => 'Cancel';

  @override
  String get accountDialogAdd => 'Add';

  @override
  String get accountNameFieldHint => 'Account name';

  @override
  String get accountNameRequiredError => 'Please enter an account name';

  @override
  String get accountInitialBalanceFieldHint =>
      'Initial balance (optional, default 0)';

  @override
  String get accountInitialBalanceInvalidError => 'Please enter a valid amount';

  @override
  String get accountKindLabelCash => 'Cash';

  @override
  String get accountKindLabelChecking => 'Checking';

  @override
  String get accountKindLabelCreditCard => 'Credit card';

  @override
  String accountAddedSnackbar(String name) {
    return 'Added account \"$name\"';
  }

  @override
  String get accountEmptyStateMessage =>
      'No accounts yet. Tap the button below to create one.';

  @override
  String accountLoadErrorMessage(String error) {
    return 'Failed to load accounts: $error';
  }

  @override
  String get accountDialogSave => 'Save';

  @override
  String get accountAdjustBalanceDialogTitle => 'Edit balance';

  @override
  String get accountNewBalanceFieldHint => 'New balance';

  @override
  String accountBalanceUpdatedSnackbar(String name, String balance) {
    return '$name balance updated to ¥$balance';
  }

  @override
  String get accountUnknownOperatorLabel => 'Unknown user';

  @override
  String get balanceAdjustmentHistoryPageTitle => 'Balance history';

  @override
  String get balanceAdjustmentHistoryEmptyMessage =>
      'No balance adjustments yet';

  @override
  String balanceAdjustmentHistoryLoadErrorMessage(String error) {
    return 'Failed to load: $error';
  }

  @override
  String balanceAdjustmentDetailLine(
    String previous,
    String next,
    String operator,
  ) {
    return '$previous -> $next - $operator';
  }

  @override
  String get entryInvalidAmountError => 'Please enter a valid amount';

  @override
  String get entryCategoryRequiredError => 'Please select a category first';

  @override
  String get entryAccountRequiredError => 'Please select an account first';

  @override
  String get entrySameAccountError =>
      'Source and destination accounts cannot be the same';

  @override
  String get entryToAccountFieldLabel => 'To account';

  @override
  String get entryToAccountPlaceholder => 'Select destination account';

  @override
  String get budgetAddButtonLabel => '+ Add budget';

  @override
  String get budgetAddDialogTitle => 'Add budget';

  @override
  String get budgetEditDialogTitle => 'Edit budget amount';

  @override
  String get budgetAmountFieldHint => 'Budget amount';

  @override
  String get budgetCategoryRequiredError => 'Please select a category first';

  @override
  String get budgetAmountInvalidError => 'Please enter a valid budget amount';

  @override
  String get budgetDialogCancel => 'Cancel';

  @override
  String get budgetDialogSave => 'Save';

  @override
  String get budgetDialogDelete => 'Delete';

  @override
  String get budgetDeleteConfirmTitle => 'Delete budget';

  @override
  String budgetDeleteConfirmMessage(String category) {
    return 'Delete the budget for \"$category\"?';
  }

  @override
  String get budgetEmptyStateMessage =>
      'No budgets yet. Tap the button below to create one.';

  @override
  String budgetLoadErrorMessage(String error) {
    return 'Failed to load budgets: $error';
  }

  @override
  String get budgetOverLimitLabel => 'Over limit';

  @override
  String budgetSpentOfLimit(String spent, String limit) {
    return '¥ $spent / $limit';
  }

  @override
  String get homeEmptyTransactionsMessage => 'No transactions in this period';

  @override
  String homeLoadErrorMessage(String error) {
    return 'Failed to load: $error';
  }

  @override
  String get transactionTypeTransferLabel => 'Transfer';

  @override
  String get reportsCustomRangeLabel => 'Custom';

  @override
  String reportsLoadErrorMessage(String error) {
    return 'Failed to load: $error';
  }

  @override
  String get reportsNoExpenseMessage => 'No expenses in this period';

  @override
  String get excelExportPageTitle => 'Export Excel';

  @override
  String get excelExportRangeSectionTitle => 'Select time range';

  @override
  String get excelExportRangeWeekLabel => 'Week';

  @override
  String get excelExportRangeMonthLabel => 'Month';

  @override
  String get excelExportRangeQuarterLabel => 'Quarter';

  @override
  String get excelExportRangeYearLabel => 'Year';

  @override
  String get excelExportRangeCustomLabel => 'Custom';

  @override
  String get excelExportPickCustomRangeLabel => 'Select date range';

  @override
  String get excelExportDataSectionTitle => 'Select data to export';

  @override
  String get excelExportTransactionsLabel => 'Transactions';

  @override
  String get excelExportBudgetsLabel => 'Budgets';

  @override
  String get excelExportBalanceLabel => 'Balance';

  @override
  String get excelExportSelectAtLeastOneError =>
      'Please select at least one data type to export';

  @override
  String get excelExportButtonLabel => 'Export';

  @override
  String excelExportFailedMessage(String error) {
    return 'Export failed: $error';
  }
}
