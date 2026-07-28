/// 记账金额展示所需的币种元数据；币种由所选账户决定，不提供虚构汇率。
class CurrencyOption {
  const CurrencyOption({required this.code, required this.symbol});

  final String code;
  final String symbol;
}

const currencyOptions = <CurrencyOption>[
  CurrencyOption(code: 'CNY', symbol: '¥'),
  CurrencyOption(code: 'USD', symbol: r'$'),
  CurrencyOption(code: 'EUR', symbol: '€'),
  CurrencyOption(code: 'GBP', symbol: '£'),
];
