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
  String get categoryDialogSave => 'Save';

  @override
  String get categoryRenameAction => 'Rename';

  @override
  String get categoryRenameLevel1Title => 'Rename category';

  @override
  String get categoryRenameLevel2Title => 'Rename subcategory';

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
  String get categoryDeleteInUseMessage =>
      'This category is still used by transactions, budgets, templates, or cash-flow rules. Rename it or update those records first.';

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
  String categoryRenamedLevel1Snackbar(String name) {
    return 'Renamed category to \"$name\"';
  }

  @override
  String categoryRenamedLevel2Snackbar(String name) {
    return 'Renamed subcategory to \"$name\"';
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
  String get entryAttachmentAttachedLabel => 'Receipt attached';

  @override
  String get entryAttachmentAddLabel => 'Add receipt';

  @override
  String get entryAttachmentRemoveTooltip => 'Remove receipt';

  @override
  String get entryAttachmentTooLarge => 'An attachment cannot exceed 20 MB';

  @override
  String get entryAttachmentPdfFileLabel => 'PDF receipt';

  @override
  String get entryAttachmentPdfActionTooltip => 'Choose a PDF receipt';

  @override
  String get entryAttachmentReadFailedMessage =>
      'The attachment could not be opened. Choose another file and try again.';

  @override
  String get entryAttachmentRetentionPolicy =>
      'Original files stay with this ledger after you save. Remove them here before saving, or delete the transaction later to remove its attachments.';

  @override
  String get entryQuickScanLabel => 'Scan';

  @override
  String get mediaPickerSingleTitle => 'Take Photo or Choose Photo';

  @override
  String get mediaPickerMultiTitle => 'Choose Photos';

  @override
  String get mediaPickerPermissionDenied => 'Photo library access is required';

  @override
  String mediaPickerConfirm(int count) {
    return 'Done ($count)';
  }

  @override
  String get entryOcrActionTooltip => 'Recognize and prefill';

  @override
  String get entryOcrPrefilledMessage =>
      'Recognition results were prefilled. Review every field before saving.';

  @override
  String get entryOcrFailedMessage =>
      'This receipt could not be recognized. Check Firebase setup or choose a clearer file.';

  @override
  String entryOcrLowConfidenceMessage(String fields) {
    return 'Review these low-confidence fields carefully: $fields';
  }

  @override
  String get entryOcrFieldAmount => 'amount';

  @override
  String get entryOcrFieldCurrency => 'currency';

  @override
  String get entryOcrFieldMerchant => 'merchant';

  @override
  String get entryOcrFieldDate => 'date';

  @override
  String get entryOcrFieldCategory => 'category';

  @override
  String get entryStatusFieldLabel => 'Transaction status';

  @override
  String get entryStatusSettledLabel => 'Settled';

  @override
  String get entryStatusPendingLabel => 'Pending';

  @override
  String get entryStatusSettledDescription =>
      'Settled and included in balances, budgets, and reports';

  @override
  String get entryStatusPendingDescription =>
      'Pending only; excluded from balances and totals until settled';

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
  String get accountCurrencyFieldLabel => 'Currency';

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
  String get accountLoadErrorMessage =>
      'Accounts could not be loaded. Try again.';

  @override
  String get accountDialogSave => 'Save';

  @override
  String get accountAdjustBalanceDialogTitle => 'Edit balance';

  @override
  String get accountNewBalanceFieldHint => 'New balance';

  @override
  String get accountBalanceNoteFieldHint => 'Reason for adjustment (optional)';

  @override
  String accountBalanceUpdatedSnackbar(String name, String balance) {
    return '$name balance updated to $balance';
  }

  @override
  String get accountUnknownOperatorLabel => 'Unknown user';

  @override
  String get accountActionsTooltip => 'Account actions';

  @override
  String get accountChangeOwnershipAction => 'Change ownership';

  @override
  String get accountAdjustBalanceAction => 'Edit balance';

  @override
  String get accountArchiveAction => 'Archive account';

  @override
  String get accountArchiveConfirmTitle => 'Archive account';

  @override
  String accountArchiveConfirmMessage(String name) {
    return 'After archiving \"$name\", it will no longer appear in entry forms or the account list. Historical transactions remain available.';
  }

  @override
  String accountArchivedSnackbar(String name) {
    return 'Archived account \"$name\"';
  }

  @override
  String get balanceAdjustmentHistoryPageTitle => 'Balance history';

  @override
  String get balanceAdjustmentHistoryEmptyMessage =>
      'No balance adjustments yet';

  @override
  String get balanceAdjustmentHistoryLoadErrorMessage =>
      'Balance history could not be loaded. Try again.';

  @override
  String balanceAdjustmentNoteLine(String note) {
    return 'Note: $note';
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
  String get budgetLoadErrorMessage =>
      'Budgets could not be loaded. Try again.';

  @override
  String get budgetOverLimitLabel => 'Over limit';

  @override
  String budgetSpentOfLimit(String spent, String limit) {
    return '$spent / $limit';
  }

  @override
  String get budgetEditTooltip => 'Edit budget';

  @override
  String get budgetDeleteTooltip => 'Delete budget';

  @override
  String get homeEmptyTransactionsMessage => 'No transactions in this period';

  @override
  String get homeLoadErrorMessage =>
      'Transactions could not be loaded. Try again.';

  @override
  String get transactionTypeTransferLabel => 'Transfer';

  @override
  String get reportsCustomRangeLabel => 'Custom';

  @override
  String get reportsLoadErrorMessage =>
      'Reports could not be loaded. Try again.';

  @override
  String get reportsNoExpenseMessage => 'No expenses in this period';

  @override
  String get reportsNoActivityMessage =>
      'No settled income or expenses in this period';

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
  String get excelExportFailedMessage =>
      'Export failed. Your ledger was not changed.';

  @override
  String get settingsDataTransferTitle => 'Import / export data';

  @override
  String get settingsDataTransferSubtitle =>
      'CSV / Excel import and export with batch rollback';

  @override
  String get csvTransferPageTitle => 'Import / export data';

  @override
  String get csvImportSectionTitle => 'Import CSV / Excel';

  @override
  String get csvSelectFileButton => 'Select CSV file';

  @override
  String get excelSelectFileButton => 'Select Excel file';

  @override
  String csvPreviewSummary(
    int total,
    int importable,
    int duplicates,
    int failed,
  ) {
    return '$total rows · $importable importable · $duplicates duplicates · $failed failed';
  }

  @override
  String csvConfirmImportButton(int count) {
    return 'Import $count transactions';
  }

  @override
  String csvImportSuccess(int count) {
    return 'Imported $count transactions';
  }

  @override
  String get csvOperationFailed =>
      'The operation failed. Your ledger was not changed.';

  @override
  String get csvRecentBatchesTitle => 'Recent imports';

  @override
  String get csvNoBatchesMessage => 'No import batches can be rolled back';

  @override
  String csvBatchSummary(String date, int count) {
    return '$date · $count transactions';
  }

  @override
  String get csvRollbackTooltip => 'Undo this import';

  @override
  String get csvRollbackDialogTitle => 'Undo import';

  @override
  String csvRollbackDialogMessage(int count) {
    return 'This will delete $count imported transactions and restore the affected account balances.';
  }

  @override
  String get csvRollbackConfirmButton => 'Undo import';

  @override
  String get csvRollbackSuccess => 'Import undone';

  @override
  String get csvExportSectionTitle => 'Export CSV';

  @override
  String get csvExportButton => 'Export and share CSV';

  @override
  String get csvOpenExcelExport =>
      'Need budgets and balance history? Export Excel';

  @override
  String csvIssueLine(int row, String message) {
    return 'Row $row: $message';
  }

  @override
  String csvIssueMissingHeaders(String value) {
    return 'Missing required columns: $value';
  }

  @override
  String get csvIssueInvalidColumnCount =>
      'Column count does not match the header';

  @override
  String csvIssueInvalidDate(String value) {
    return 'Invalid date: $value';
  }

  @override
  String csvIssueInvalidType(String value) {
    return 'Invalid transaction type: $value';
  }

  @override
  String csvIssueInvalidStatus(String value) {
    return 'Invalid transaction status: $value';
  }

  @override
  String csvIssueInvalidAmount(String value) {
    return 'Amount must be a number greater than 0: $value';
  }

  @override
  String get csvIssueInvalidCurrency => 'Currency code is required';

  @override
  String csvIssueCurrencyMismatch(String value) {
    return 'Transaction currency $value does not match the selected account';
  }

  @override
  String get csvIssueMissingCategory =>
      'Expense or income is missing a category';

  @override
  String csvIssueUnknownCategory(String value) {
    return 'Category not found: $value';
  }

  @override
  String csvIssueAmbiguousCategory(String value) {
    return 'Category name is not unique: $value';
  }

  @override
  String get csvIssueMissingAccount => 'Account is required';

  @override
  String csvIssueUnknownAccount(String value) {
    return 'Account not found: $value';
  }

  @override
  String csvIssueAmbiguousAccount(String value) {
    return 'Account name is not unique: $value';
  }

  @override
  String get csvIssueSameTransferAccount =>
      'Source and destination accounts must be different';

  @override
  String get settingsSecuritySectionTitle => 'Local security';

  @override
  String get appLockSettingTitle => 'App lock';

  @override
  String get appLockSettingSubtitle =>
      'Lock after leaving the app and unlock with biometrics or the device passcode';

  @override
  String get appLockTimeoutTitle => 'Lock after';

  @override
  String get appLockTimeoutDialogTitle => 'Choose lock timeout';

  @override
  String get appLockTimeoutImmediately => 'Immediately';

  @override
  String get appLockTimeoutThirtySeconds => '30 seconds';

  @override
  String get appLockTimeoutOneMinute => '1 minute';

  @override
  String get appLockTimeoutFiveMinutes => '5 minutes';

  @override
  String get appLockUnsupportedMessage =>
      'No supported biometrics or device passcode is configured';

  @override
  String get appLockReason => 'Authenticate to access your accounting data';

  @override
  String get appLockScreenTitle => 'Accounting data is locked';

  @override
  String get appLockScreenMessage => 'Authenticate to continue';

  @override
  String get appLockUnlockButton => 'Unlock';

  @override
  String get appLockAuthenticationFailed => 'Authentication failed. Try again.';

  @override
  String get appLockLoadFailed =>
      'Local security settings could not be loaded, so accounting data is temporarily hidden';

  @override
  String get appLockRetryButton => 'Retry';

  @override
  String get raspSettingTitle => 'Runtime protection';

  @override
  String get raspStatusStarting => 'Starting security checks';

  @override
  String get raspStatusUnsupported =>
      'Runtime mobile protection is unavailable on this platform';

  @override
  String get raspStatusFailed => 'Security checks could not start';

  @override
  String get raspStatusNormal => 'No risks detected';

  @override
  String raspStatusIssues(int count) {
    return '$count environment risks detected';
  }

  @override
  String raspWarningMessage(int count) {
    return '$count high-risk environment signals detected. Open Settings for details.';
  }

  @override
  String get raspWarningDismiss => 'Dismiss security warning';

  @override
  String get raspDetailsTitle => 'Runtime environment details';

  @override
  String get raspDetailsMessage =>
      'These signals never delete data or force the app to exit. Confirm that the device environment is trusted before handling sensitive financial information.';

  @override
  String get raspThreatHooks => 'Dynamic injection or hooking tools detected';

  @override
  String get raspThreatDebugger => 'Debugger detected';

  @override
  String get raspThreatNoPasscode => 'No device passcode is configured';

  @override
  String get raspThreatSimulator => 'The app is running in a simulator';

  @override
  String get raspThreatAppIntegrity => 'App integrity verification failed';

  @override
  String get raspThreatObfuscation => 'Code obfuscation is not enabled';

  @override
  String get raspThreatDeviceBinding => 'Device binding is compromised';

  @override
  String get raspThreatUnofficialStore =>
      'The app came from an unrecognized source';

  @override
  String get raspThreatPrivilegedAccess => 'Root or jailbreak risk detected';

  @override
  String get raspThreatSecureHardware => 'Secure hardware is unavailable';

  @override
  String get raspThreatSystemVpn => 'A system VPN is active';

  @override
  String get raspThreatDeveloperMode => 'Developer mode is enabled';

  @override
  String get raspThreatAdb => 'ADB is enabled';

  @override
  String get raspThreatMalware => 'A suspicious or malicious app was detected';

  @override
  String get raspThreatScreenRecording => 'Screen recording detected';

  @override
  String get raspThreatMultipleInstances => 'Multiple app instances detected';

  @override
  String get raspThreatInsecureWifi => 'The current Wi-Fi network is insecure';

  @override
  String get raspThreatTimeSpoofing => 'Device time may be spoofed';

  @override
  String get raspThreatLocationSpoofing => 'Device location may be spoofed';

  @override
  String get raspThreatAutomation => 'Automation control detected';

  @override
  String get accountOwnershipFieldLabel => 'Account ownership';

  @override
  String get accountOwnerIndividualLabel => 'Personal';

  @override
  String get accountOwnerSharedLabel => 'Shared';

  @override
  String get accountOwnershipDialogTitle => 'Change account ownership';

  @override
  String accountKindAndOwner(String kind, String owner) {
    return '$kind · $owner';
  }

  @override
  String accountOwnershipUpdatedSnackbar(String name, String owner) {
    return '\"$name\" is now $owner';
  }

  @override
  String get familySharedLedgerTitle => 'Shared ledger';

  @override
  String get familySharedLedgerDescription =>
      'The shared ledger is isolated by account ownership. Personal accounts and their transactions are never shown to household members; shared accounts are maintained by the active household.';

  @override
  String get familyManageAccountsButton => 'Manage account ownership';

  @override
  String familySharedAccountsTitle(int count) {
    return 'Shared accounts ($count)';
  }

  @override
  String get familyNoSharedAccountsMessage =>
      'No shared accounts yet. Open Accounts and change the accounts you want to share to \"Shared\".';

  @override
  String get familyRecentTransactionsTitle =>
      'Shared activity from the last 90 days';

  @override
  String get familyNoSharedTransactionsMessage =>
      'No shared transactions in the last 90 days';

  @override
  String get familyUnknownAccountLabel => 'Unknown account';

  @override
  String familyTransferAccountLine(String from, String to) {
    return '$from -> $to';
  }

  @override
  String familyTransactionDetailLine(String account, String date) {
    return '$account · $date';
  }

  @override
  String get transactionTypeExpenseLabel => 'Expense';

  @override
  String get transactionTypeIncomeLabel => 'Income';

  @override
  String get transactionTypeBalanceAdjustmentLabel => 'Balance adjustment';

  @override
  String get settingsPlanningTitle => 'Templates and cash flow plans';

  @override
  String get settingsPlanningSubtitle =>
      'Reusable entry details, recurring items, and one-time plans';

  @override
  String get planningPageTitle => 'Templates and plans';

  @override
  String get planningTemplatesTab => 'Entry templates';

  @override
  String get planningRulesTab => 'Cash flow plans';

  @override
  String get templateExplanation =>
      'Templates only prefill the entry form. Review the details and save manually.';

  @override
  String get templateAddButton => 'Add template';

  @override
  String get templateEmptyMessage => 'No entry templates yet';

  @override
  String get templateUseButton => 'Use template';

  @override
  String get templateAddDialogTitle => 'Add entry template';

  @override
  String get templateEditDialogTitle => 'Edit entry template';

  @override
  String get cashFlowRuleExplanation =>
      'Plans are used for forecasts only and never create transactions automatically. Use one-time plans for irregular expenses such as insurance or travel.';

  @override
  String get cashFlowRuleAddButton => 'Add plan';

  @override
  String get cashFlowRuleEmptyMessage => 'No cash flow plans yet';

  @override
  String get cashFlowRuleAddDialogTitle => 'Add cash flow plan';

  @override
  String get cashFlowRuleEditDialogTitle => 'Edit cash flow plan';

  @override
  String get planningNameFieldLabel => 'Name';

  @override
  String get planningTypeFieldLabel => 'Type';

  @override
  String get planningAmountFieldLabel => 'Amount';

  @override
  String get planningAccountFieldLabel => 'Account';

  @override
  String get planningFromAccountFieldLabel => 'From account';

  @override
  String get planningToAccountFieldLabel => 'To account';

  @override
  String get planningCategoryFieldLabel => 'Category';

  @override
  String get planningFrequencyFieldLabel => 'Frequency';

  @override
  String get planningStartDateFieldLabel => 'First or one-time date';

  @override
  String get planningMerchantFieldLabel => 'Merchant (optional)';

  @override
  String get planningNoteFieldLabel => 'Note (optional)';

  @override
  String get planningRequiredFieldsError =>
      'Enter a name, valid amount, account, and category';

  @override
  String get planningTransferCurrencyMismatchError =>
      'Source and destination accounts must use the same currency';

  @override
  String get planningOperationFailed =>
      'The planning operation failed. Your ledger was not changed.';

  @override
  String get planningEditTooltip => 'Edit';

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
  String get cashFlowFrequencyOnce => 'Once';

  @override
  String get cashFlowFrequencyWeekly => 'Weekly';

  @override
  String get cashFlowFrequencyMonthly => 'Monthly';

  @override
  String get cashFlowFrequencyYearly => 'Yearly';

  @override
  String get budgetMonthlySectionTitle => 'This month\'s budgets';

  @override
  String get cashFlowForecastSectionTitle => 'Next 30 days cash flow';

  @override
  String get cashFlowManageRulesButton => 'Manage plans';

  @override
  String get cashFlowNoUpcomingRulesMessage =>
      'No active plans occur in the next 30 days, so no forecast is shown.';

  @override
  String cashFlowCurrencyForecastTitle(String currency) {
    return '$currency forecast';
  }

  @override
  String cashFlowForecastSummary(
    String current,
    String income,
    String expense,
    String projected,
  ) {
    return 'Current balance $current; planned income $income; planned expense $expense; projected in 30 days $projected';
  }

  @override
  String get navigationHome => 'Home';

  @override
  String get navigationReports => 'Reports';

  @override
  String get navigationBudget => 'Budget';

  @override
  String get navigationShared => 'Shared';

  @override
  String get navigationSettings => 'Settings';

  @override
  String get loginWelcomeTitle => 'Welcome back';

  @override
  String get loginWelcomeSubtitle =>
      'Track your own life and share selected accounts with people you trust.';

  @override
  String get loginEmailFieldLabel => 'Email';

  @override
  String get loginEmailFieldHint => 'you@example.com';

  @override
  String get loginPasswordFieldLabel => 'Password';

  @override
  String get loginPasswordFieldHint => 'At least 8 characters';

  @override
  String get loginPrivacyNotice =>
      'Signing in means you agree to the privacy policy';

  @override
  String get loginButton => 'Sign in';

  @override
  String get loginDebugAccountHint =>
      'A test account is prefilled. Tap Sign in to continue (debug builds only).';

  @override
  String get loginOtherMethodsLabel => 'Other methods';

  @override
  String get loginProviderApple => 'Apple';

  @override
  String get loginProviderGoogle => 'Google';

  @override
  String get loginProviderFacebook => 'Facebook';

  @override
  String get loginProviderX => 'X';

  @override
  String get loginProviderWeChat => 'WeChat';

  @override
  String get loginWeChatUnavailableMessage =>
      'WeChat is not configured, SDK registration failed, or WeChat is not installed. Your local ledger was not affected.';

  @override
  String get loginOfflineButton => 'Use offline';

  @override
  String get loginSyncHint =>
      'After Firebase is configured, sign in to sync personal and shared ledgers across devices';

  @override
  String get periodWeekLabel => 'Week';

  @override
  String get periodMonthLabel => 'Month';

  @override
  String get periodQuarterLabel => 'Quarter';

  @override
  String get periodYearLabel => 'Year';

  @override
  String reportsDateRange(String start, String end) {
    return '$start - $end';
  }

  @override
  String reportsYearPeriod(int year) {
    return '$year';
  }

  @override
  String reportsQuarterPeriod(int year, int quarter) {
    return 'Q$quarter $year';
  }

  @override
  String reportsMonthPeriod(int year, int month) {
    return '$month/$year';
  }

  @override
  String get reportsPeriodFilterLabel => 'Report period';

  @override
  String get reportsTotalIncomeLabel => 'Total income';

  @override
  String get reportsTotalExpenseLabel => 'Total expenses';

  @override
  String get reportsBudgetRemainingLabel => 'Budget remaining (this month)';

  @override
  String reportsCategoryAmountShare(String amount, String share) {
    return '$amount · $share%';
  }

  @override
  String get reportsBalanceChangeTitle => 'Balance changes';

  @override
  String get reportsViewBalanceHistoryButton => 'View adjustment history';

  @override
  String reportsBalanceChangeSummary(String transactions, String adjustments) {
    return 'Transactions this month $transactions · manual adjustments $adjustments';
  }

  @override
  String reportsCurrencySectionTitle(String currency) {
    return '$currency summary';
  }

  @override
  String reportsCurrencyBalanceChangeSummary(
    String currency,
    String transactions,
    String adjustments,
  ) {
    return '$currency: transactions this month $transactions · manual adjustments $adjustments';
  }

  @override
  String get reportsNoBalanceChangeMessage =>
      'No transactions or balance adjustments this month';

  @override
  String get settingsSignedOutLabel => 'Signed out';

  @override
  String settingsDemoSessionLabel(String label) {
    return '$label · demo account (local)';
  }

  @override
  String get settingsOfflineSessionLabel =>
      'Offline mode, not synced across devices';

  @override
  String settingsSignedInSessionLabel(String label) {
    return '$label · signed in';
  }

  @override
  String get settingsLedgerTitle => 'My ledger';

  @override
  String get settingsAppearanceSection => 'Appearance';

  @override
  String get settingsThemeSystem => 'System';

  @override
  String get settingsThemeLight => 'Light';

  @override
  String get settingsThemeDark => 'Dark';

  @override
  String get settingsAccountingSection => 'Accounting and categories';

  @override
  String get settingsCategoryManagementTitle => 'Manage categories';

  @override
  String settingsCategoryCount(int categories, int subcategories) {
    return '$categories categories · $subcategories subcategories';
  }

  @override
  String get settingsAccountManagementTitle => 'Manage accounts';

  @override
  String get settingsAccountManagementSubtitle =>
      'Balances, types, and personal/shared ownership';

  @override
  String get settingsDataPrivacySection => 'Data and privacy';

  @override
  String get settingsCloudSyncTitle => 'Cloud sync';

  @override
  String get settingsSyncStatusLoading => 'Reading local sync status';

  @override
  String settingsSyncStatusWithPending(String status, int count) {
    return '$status · $count items pending';
  }

  @override
  String get settingsCloudIdentityTitle =>
      'Cross-device and household collaboration';

  @override
  String get settingsCloudIdentitySubtitle =>
      'Enable an anonymous cloud identity for this local ledger';

  @override
  String get settingsCloudIdentityUnavailableSubtitle =>
      'Firebase is not configured. Local features are unaffected.';

  @override
  String get settingsCloudIdentityEnabledMessage =>
      'Cloud identity enabled. Existing local changes will upload during sync.';

  @override
  String get settingsCloudIdentityFailedMessage =>
      'Cloud identity setup failed. Your local ledger was not affected.';

  @override
  String get settingsLocalRecoveryWarningTitle =>
      'This ledger exists only on this device';

  @override
  String get settingsLocalRecoveryWarningMessage =>
      'Uninstalling the app, clearing app data, or changing devices cannot restore it automatically. Export a structured backup or enable cloud identity first.';

  @override
  String get settingsUsageSection => 'Ways to use';

  @override
  String get settingsOfflineAccountingTitle => 'Manual offline accounting';

  @override
  String get settingsOfflineAccountingSubtitle =>
      'Keep recording without a network connection';

  @override
  String get settingsEnabledLabel => 'Enabled';

  @override
  String get settingsOcrTitle => 'Image/PDF structured prefill';

  @override
  String get settingsOcrUnavailableSubtitle =>
      'Firebase AI is not configured and will never auto-save a transaction';

  @override
  String get settingsOcrAvailableSubtitle =>
      'Images and PDFs can prefill the form, with manual confirmation required';

  @override
  String get settingsRequiresFirebaseLabel => 'Setup required';

  @override
  String get settingsOcrConfigurationMessage =>
      'The Firebase project is not configured. When OCR is enabled, it will only prefill the form; you must review and save it manually.';

  @override
  String get settingsOcrAvailableMessage =>
      'Add an image or PDF in the entry form, then tap Recognize to prefill structured fields. Results are never auto-saved, and low-confidence fields are highlighted for review.';

  @override
  String get settingsBankSyncTitle => 'Bank account sync';

  @override
  String get settingsBankSyncSubtitle =>
      'This product does not provide this feature';

  @override
  String get settingsNotProvidedLabel => 'Not provided';

  @override
  String get settingsAboutSection => 'About';

  @override
  String get settingsDataAutonomyTitle => 'Privacy and data autonomy';

  @override
  String get settingsDataAutonomySubtitle =>
      'Import, export, and roll back your own ledger data';

  @override
  String get settingsSignOutTitle => 'Sign out';

  @override
  String get settingsSignOutSubtitle =>
      'Local data will not be deleted automatically';

  @override
  String get categoryManagementPageTitle => 'Manage categories';

  @override
  String get categoryLoadErrorMessage =>
      'Categories could not be loaded. Try again.';

  @override
  String get categoryManagementDescription =>
      'Settings and entries use the same category hierarchy.';

  @override
  String get categoryMyCategoriesTitle => 'My categories';

  @override
  String get categoryAddLevel1Button => '+ Category';

  @override
  String get categoryAddLevel2Button => '+ Subcategory';

  @override
  String get categorySharingDescription =>
      'Transactions in personal and shared accounts use the same category rules.';

  @override
  String get categoryPickerTitle => 'Select category';

  @override
  String get categoryUnknownLabel => 'Unknown category';

  @override
  String get entryInvalidExpressionError => 'Enter a valid amount expression';

  @override
  String get entrySavedSnackbar => 'Entry saved';

  @override
  String get entryUpdatedSnackbar => 'Entry updated';

  @override
  String get entrySaveFailedMessage =>
      'The entry could not be saved. Your ledger was not changed.';

  @override
  String get entryTransferScopeMismatchMessage =>
      'Personal and shared accounts cannot transfer directly because that could expose private account data during family sync.';

  @override
  String get entryAccountCurrencyMismatchError =>
      'Selected accounts must use the same currency and match the transaction';

  @override
  String get entrySheetTitle => 'Add entry';

  @override
  String get entryEditSheetTitle => 'Edit entry';

  @override
  String get entryCategoryFieldLabel => 'Category';

  @override
  String get entryCategoryPlaceholder => 'Select category';

  @override
  String get entryAccountFieldLabel => 'Account';

  @override
  String get entryAccountPlaceholder => 'Select account';

  @override
  String get entryMerchantFieldLabel => 'Merchant';

  @override
  String get entryDateFieldLabel => 'Date';

  @override
  String get entryNoteFieldLabel => 'Note';

  @override
  String get entryOptionalHint => 'Optional';

  @override
  String get entryDialogConfirm => 'Confirm';

  @override
  String get homeSelectDateRange => 'Select a date range';

  @override
  String get homeTodayLabel => 'Today';

  @override
  String get homeYesterdayLabel => 'Yesterday';

  @override
  String get homeTransactionsTitle => 'Transactions';

  @override
  String get homePeriodFilterLabel => 'Transaction period';

  @override
  String get homeIncomeExpenseSummaryTitle =>
      'Income and expenses in this period';

  @override
  String get homeIncomeLabel => 'Income';

  @override
  String get homeExpenseLabel => 'Expenses';

  @override
  String get homeNoSettledActivityMessage =>
      'No settled income or expenses in this period';

  @override
  String homeTransactionMeta(String date, String category) {
    return '$date · $category';
  }

  @override
  String get homeAccountBalancesTitle => 'Account balances by currency';

  @override
  String get homeNoAccountsBalanceMessage => 'No account balances yet';

  @override
  String get transactionActionsTooltip => 'Transaction actions';

  @override
  String get transactionEditAction => 'Edit';

  @override
  String get transactionDeleteAction => 'Delete';

  @override
  String get transactionDeleteConfirmTitle => 'Delete transaction';

  @override
  String get transactionDeleteConfirmMessage =>
      'This will also restore the affected account balances. Continue?';

  @override
  String get transactionDeletedSnackbar =>
      'Transaction deleted and account balances restored';

  @override
  String get transactionDeleteFailedMessage =>
      'The transaction could not be deleted. Your ledger was not changed.';

  @override
  String get seedAccountCash => 'Cash wallet';

  @override
  String get seedAccountCreditCard => 'Credit card';

  @override
  String get seedAccountChecking => 'Checking account';

  @override
  String get seedCategoryFood => 'Food and drink';

  @override
  String get seedCategoryTransport => 'Transportation';

  @override
  String get seedCategoryHousing => 'Housing';

  @override
  String get seedCategoryCommunication => 'Communication';

  @override
  String get seedCategoryClothing => 'Clothing and personal care';

  @override
  String get seedCategoryEntertainment => 'Leisure and entertainment';

  @override
  String get seedCategoryHealth => 'Healthcare';

  @override
  String get seedCategoryEducation => 'Education';

  @override
  String get seedSubcategoryFoodMeal => 'Meals';

  @override
  String get seedSubcategoryFoodDrink => 'Drinks';

  @override
  String get seedSubcategoryFoodSnack => 'Fruit and snacks';

  @override
  String get seedSubcategoryFoodOther => 'Other food';

  @override
  String get seedSubcategoryTransportBus => 'Public transit';

  @override
  String get seedSubcategoryTransportTaxi => 'Taxi and car rental';

  @override
  String get seedSubcategoryTransportFuel => 'Fuel';

  @override
  String get seedSubcategoryTransportParking => 'Parking';

  @override
  String get seedSubcategoryHousingRent => 'Rent';

  @override
  String get seedSubcategoryHousingUtility => 'Utilities';

  @override
  String get seedSubcategoryHousingDaily => 'Household supplies';

  @override
  String get seedSubcategoryHousingRepair => 'Repairs and maintenance';

  @override
  String get seedSubcategoryCommunicationPhone => 'Mobile phone';

  @override
  String get seedSubcategoryCommunicationInternet => 'Internet';

  @override
  String get seedSubcategoryCommunicationSocial => 'Social events';

  @override
  String get seedSubcategoryCommunicationGift => 'Gifts and hosting';

  @override
  String get seedSubcategoryClothingWear => 'Clothing and shoes';

  @override
  String get seedSubcategoryClothingBeauty => 'Beauty and hair';

  @override
  String get seedSubcategoryClothingAccessory => 'Accessories';

  @override
  String get seedSubcategoryClothingCare => 'Personal care';

  @override
  String get seedSubcategoryEntertainmentMovie => 'Movies and shows';

  @override
  String get seedSubcategoryEntertainmentGame => 'Games';

  @override
  String get seedSubcategoryEntertainmentTravel => 'Travel';

  @override
  String get seedSubcategoryEntertainmentSport => 'Sports';

  @override
  String get seedSubcategoryHealthMedicine => 'Medicine';

  @override
  String get seedSubcategoryHealthClinic => 'Medical visits';

  @override
  String get seedSubcategoryHealthInsurance => 'Insurance';

  @override
  String get seedSubcategoryHealthCare => 'Wellness';

  @override
  String get seedSubcategoryEducationBook => 'Books';

  @override
  String get seedSubcategoryEducationCourse => 'Courses';

  @override
  String get seedSubcategoryEducationTraining => 'Training';

  @override
  String get seedSubcategoryEducationExam => 'Exams';

  @override
  String get loginFailedGeneric =>
      'Sign-in did not complete. Check the network or Firebase configuration and try again.';

  @override
  String get loginFirebaseUnavailableMessage =>
      'Firebase is not configured, so cloud sign-in is unavailable. You can continue offline.';

  @override
  String get loginAccountConflictMessage =>
      'This sign-in method belongs to another account. Your local ledger was not overwritten; resolve the account merge first.';

  @override
  String get accountLocalOperatorLabel => 'Local user';

  @override
  String get authAnonymousUserLabel => 'Anonymous user';

  @override
  String get authUnknownUserLabel => 'Unknown user';

  @override
  String get fileTypeCsvLabel => 'CSV file';

  @override
  String get fileTypeExcelLabel => 'Excel file';

  @override
  String get structuredBackupDescription =>
      'The complete backup includes accounts, categories, transactions, attachments, budgets, balance audits, import batches and mapping rules, templates, and cash-flow plans in a stable JSON format for migration and restore.';

  @override
  String get structuredBackupButton => 'Export complete structured backup';

  @override
  String get structuredBackupSelectRestoreButton =>
      'Choose JSON backup to restore';

  @override
  String get structuredBackupFileTypeLabel => 'Accounting structured backup';

  @override
  String get structuredBackupInvalidMessage =>
      'This file is not a valid or supported accounting backup';

  @override
  String structuredBackupPreviewSummary(
    int accounts,
    int transactions,
    int attachments,
    int budgets,
    int adjustments,
  ) {
    return 'Validated: $accounts accounts, $transactions transactions, $attachments attachments, $budgets budgets, and $adjustments balance audits';
  }

  @override
  String get structuredBackupRestoreButton => 'Restore this backup';

  @override
  String get structuredBackupRestoreConfirmTitle => 'Replace all local data';

  @override
  String get structuredBackupRestoreConfirmMessage =>
      'Restoring deletes the current local ledger and replaces it with the selected backup. This cannot be undone directly. Confirm that the current data is backed up elsewhere first.';

  @override
  String get structuredBackupRestoreConfirmButton => 'Replace data';

  @override
  String get structuredBackupRestoreSuccess => 'Structured backup restored';

  @override
  String get weChatFileShareButton => 'Send file to WeChat';

  @override
  String get weChatFileShareUnavailableMessage =>
      'WeChat is not configured, SDK registration failed, or WeChat is not installed. Use system sharing instead.';

  @override
  String get weChatFileShareLaunchFailedMessage =>
      'WeChat did not accept the file share request. Use system sharing instead.';

  @override
  String get syncStatusTitle => 'Cloud sync';

  @override
  String get syncNowButton => 'Sync now';

  @override
  String get syncRetryButton => 'Retry failed items';

  @override
  String get syncStatusUnavailable =>
      'Cloud is not configured. Local features remain available.';

  @override
  String get syncStatusLocalOnly =>
      'This ledger is local only. Cloud identity is not enabled.';

  @override
  String get syncStatusOffline =>
      'Network unavailable. Changes are queued locally.';

  @override
  String get syncStatusQueued =>
      'Changes are saved locally and waiting to upload.';

  @override
  String get syncStatusIdle => 'Sync complete';

  @override
  String get syncStatusSyncing => 'Syncing';

  @override
  String get syncStatusConflict => 'Version conflicts need your confirmation';

  @override
  String get syncStatusError =>
      'Sync failed. Your data remains stored locally.';

  @override
  String syncPendingCount(int count) {
    return '$count items pending';
  }

  @override
  String syncConflictCount(int count) {
    return '$count conflicts';
  }

  @override
  String get syncLastErrorGeneric =>
      'The latest sync attempt failed. Your data remains stored locally.';

  @override
  String get syncConflictsTitle => 'Pending conflicts';

  @override
  String get syncNoConflicts => 'There are no pending conflicts';

  @override
  String syncConflictEntity(String type, String id) {
    return '$type · $id';
  }

  @override
  String get syncKeepLocalButton => 'Keep local version';

  @override
  String get syncUseRemoteButton => 'Use cloud version';

  @override
  String get syncEntityAccount => 'Account';

  @override
  String get syncEntityCategory => 'Category';

  @override
  String get syncEntitySubcategory => 'Subcategory';

  @override
  String get syncEntityTransaction => 'Transaction';

  @override
  String get syncEntityAttachment => 'Attachment';

  @override
  String get syncEntityBudget => 'Budget';

  @override
  String get syncEntityBalanceAdjustment => 'Balance audit';

  @override
  String get syncEntityTransactionTemplate => 'Transaction template';

  @override
  String get syncEntityCashFlowRule => 'Cash-flow rule';

  @override
  String get syncEntityFullLedger => 'Complete ledger';

  @override
  String get syncActionFailedGeneric =>
      'The sync action failed. Please try again.';

  @override
  String get accountSharedOfflineMessage =>
      'Without a cloud household, shared accounts stay on this device. They sync to members only after you create or join a household.';

  @override
  String get familyCloudCollaborationTitle => 'Household cloud collaboration';

  @override
  String get familyFirebaseUnavailableMessage =>
      'Firebase is not configured, so invitations and member sync are unavailable. Local personal accounting, shared accounts, and import/export remain available.';

  @override
  String get familyCloudIdentityRequiredMessage =>
      'Enable a cloud identity before creating or joining a household. Your existing local ledger will not be overwritten.';

  @override
  String get familyEnableCloudIdentityAction => 'Enable cloud identity';

  @override
  String get familyUnknownErrorMessage =>
      'The household action did not complete. Try again later.';

  @override
  String get familyInviteInvalidMessage =>
      'The invitation code is invalid or does not exist';

  @override
  String get familyInviteExpiredMessage => 'The invitation code has expired';

  @override
  String get familyInviteUsedMessage =>
      'The invitation code has already been used';

  @override
  String get familyInviteRevokedMessage => 'The invitation code was revoked';

  @override
  String get familyPermissionDeniedMessage =>
      'Your household role cannot perform this action';

  @override
  String get familyAlreadyJoinedMessage =>
      'This account already belongs to a household';

  @override
  String get familyNotFoundMessage =>
      'The household or member record does not exist';

  @override
  String get familyNoHouseholdTitle => 'No household yet';

  @override
  String get familyNoHouseholdMessage =>
      'Create a household as its owner, or use a one-time invitation code to join an existing household.';

  @override
  String get familyCreateAction => 'Create household';

  @override
  String get familyJoinAction => 'Join household';

  @override
  String get familyCreateDialogTitle => 'Create a household';

  @override
  String get familyHouseholdNameFieldLabel => 'Household name';

  @override
  String familyCreatedSnackbar(String name) {
    return '\"$name\" created';
  }

  @override
  String get familyJoinDialogTitle => 'Join with an invitation';

  @override
  String get familyInviteCodeFieldLabel => 'One-time invitation code';

  @override
  String familyJoinedSnackbar(String name) {
    return 'Joined \"$name\"';
  }

  @override
  String familyMemberCount(int count) {
    return '$count members';
  }

  @override
  String get familyMembersTitle => 'Household members';

  @override
  String get familyRoleOwner => 'Owner';

  @override
  String get familyRoleMember => 'Member';

  @override
  String get familyCreateInviteAction => 'Create one-time invitation';

  @override
  String get familyInviteCreatedTitle => 'Invitation created';

  @override
  String get familyInviteCreatedDescription =>
      'Send this code to one household member. It can only be used successfully once.';

  @override
  String familyInviteExpiresAt(String date) {
    return 'Valid until $date';
  }

  @override
  String get familyRevokeInviteAction => 'Revoke now';

  @override
  String get familyInviteDoneAction => 'Done';

  @override
  String get familyInviteRevokedSnackbar => 'Invitation revoked';
}
