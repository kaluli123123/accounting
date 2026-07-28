import '../../../l10n/app_localizations.dart';
import '../domain/account.dart';

/// 返回内置账户的本地化名称；用户自建账户保留其原始名称。
String accountDisplayName(AppLocalizations l10n, Account account) {
  return switch (account.id) {
    'acc_cash' => l10n.seedAccountCash,
    'acc_credit_card' => l10n.seedAccountCreditCard,
    'acc_checking' => l10n.seedAccountChecking,
    _ => account.name,
  };
}
