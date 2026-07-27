import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/screenshots/screenshot_suggestion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/account.dart';
import '../application/entry_controller.dart';
import '../domain/transaction.dart';
import 'category_picker_sheet.dart';
import 'currency_picker_sheet.dart';

/// "记一笔"底部弹窗：支出/收入/转账 tab + 计算器式金额键盘 + 一列字段行
/// (分类/账户/成员/商家/备注)，日期/项目默认收在底部胶囊里、点开才展开
/// 成列表里的一行，对齐产品调研截图的排版。
/// 还没有接 Firestore(见 CLAUDE.md/AGENTS.md"尚未完成"一节)，保存时只
/// 弹出确认提示并关闭弹窗，和原型自身的 alert() 占位程度一致。
///
/// [initialAttachment] 由"最新截图"全局悬浮提示（见 app_shell.dart）传入，
/// 打开时直接把该截图预附为凭证图片展示；不传时（原有 FAB 入口）行为不变。
Future<void> showEntrySheet(
  BuildContext context, {
  ScreenshotSuggestion? initialAttachment,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) =>
        _EntrySheetContent(initialAttachment: initialAttachment),
  );
}

const _projects = ['日常开销', '装修', '旅行', '其他'];
const _typeLabels = ['支出', '收入', '转账'];

class _EntrySheetContent extends ConsumerStatefulWidget {
  const _EntrySheetContent({this.initialAttachment});

  final ScreenshotSuggestion? initialAttachment;

  @override
  ConsumerState<_EntrySheetContent> createState() => _EntrySheetContentState();
}

class _EntrySheetContentState extends ConsumerState<_EntrySheetContent> {
  int _typeIndex = 0;
  String _expression = '';
  String _displayValue = '0.00';
  bool _evaluated = false;
  CategoryPickResult? _selectedCategory;
  CurrencyOption _currency = currencyOptions.firstWhere((c) => c.code == 'CNY');
  Account? _account;
  Account? _toAccount;
  bool _saving = false;
  String? _member;
  String? _project;
  DateTime _date = DateTime.now();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();
  final _noteFocus = FocusNode();

  // 由"最新截图"悬浮提示预附的凭证图片；只做展示，不做 OCR 自动识别
  // (见 CLAUDE.md"OCR/AI 识别结果只能预填表单不能自动写入交易记录"一条)。
  ScreenshotSuggestion? _attachedScreenshot;

  // 日期/项目默认收在底部胶囊里，点一下才在上面展开成一行；点这一行的 ×
  // 再收回底部胶囊。分类/账户/成员/商家/备注是恒定展示的核心字段，不参与
  // 这套展开/收起。
  bool _dateExpanded = false;
  bool _projectExpanded = false;

  // 记录"金额末尾的字符是不是刚由某个 +/- 或 ×/÷ 键写入的"：连续点同一个
  // 双态键要替换掉末尾这一个运算符并在 first/second 间切换；一旦被数字、
  // 退格或切到另一个双态键打断，下一次点击都要重新从 first 开始，不能沿用
  // 上一段残留的符号(否则输入新数字后第一下点击可能直接跳出 "-"/"÷")。
  String? _lastDualOperatorKey;
  String? _lastDualOperatorSymbol;

  @override
  void initState() {
    super.initState();
    // 备注拿到焦点时系统软键盘会弹出，这里只负责在焦点变化时触发重建；
    // 真正"要不要显示自定义键盘"的判断放在 build() 里读 hasFocus，避免
    // 维护一份重复的布尔状态。商家/成员改成弹对话框编辑(_promptText)，
    // 不再有常驻的输入框和焦点需要跟踪。
    _noteFocus.addListener(_handleTextFieldFocusChange);
    _attachedScreenshot = widget.initialAttachment;
  }

  void _handleTextFieldFocusChange() => setState(() {});

  /// 备注输入框在拿焦点，即系统软键盘已经弹出，这种情况下要收起自定义
  /// 计算器键盘：两套键盘不能同屏抢空间。
  bool get _systemKeyboardActive => _noteFocus.hasFocus;

  @override
  void dispose() {
    _noteFocus.dispose();
    _merchantController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _appendKey(String value) {
    setState(() {
      // 已经按过 "=" 求值(_evaluated)时，下一次按数字键是重新开始输入一个
      // 新数字，不能拼接在旧的结果字符串后面(否则 "6-6=" 的结果 "0.00" 后面
      // 再按 6 会拼成 "0.006" 这种乱码)；还没求值过的初始 "0.00" 同理。
      if (_evaluated || _displayValue == '0.00') {
        _displayValue = value;
        _expression = '';
      } else {
        _displayValue += value;
      }
      _evaluated = false;
      _lastDualOperatorKey = null;
      _lastDualOperatorSymbol = null;
    });
  }

  void _clear() {
    setState(() {
      _displayValue = '0.00';
      _expression = '';
      _evaluated = false;
      _lastDualOperatorKey = null;
      _lastDualOperatorSymbol = null;
    });
  }

  void _backspace() {
    setState(() {
      _displayValue = _displayValue.isEmpty
          ? '0.00'
          : (_displayValue.substring(0, _displayValue.length - 1).isEmpty
                ? '0.00'
                : _displayValue.substring(0, _displayValue.length - 1));
      _evaluated = false;
      _lastDualOperatorKey = null;
      _lastDualOperatorSymbol = null;
    });
  }

  /// 按钮图标固定显示 "+ / −"(或 "× / ÷")，写入金额表达式末尾的运算符
  /// 遵循："每次点击默认是 first(+ 或 ×)，只有紧接着再点同一个键才会切换
  /// 成 second(− 或 ÷)"：连续点同一个键时替换掉上一次写入的符号并在两者间
  /// 切换；一旦中间插入过数字/退格，或改点另一个双态键，都视为全新的一次
  /// 点击，重新从 first 开始，不沿用上一段残留的符号。
  void _dualOperator(String key, String first, String second) {
    final continuing = _lastDualOperatorKey == key;
    final next = continuing && _lastDualOperatorSymbol == first
        ? second
        : first;
    setState(() {
      if (continuing && _displayValue.isNotEmpty) {
        _displayValue =
            _displayValue.substring(0, _displayValue.length - 1) + next;
      } else if (_displayValue == '0.00' && !_evaluated) {
        _displayValue = next;
      } else {
        _displayValue += next;
      }
      _evaluated = false;
      _lastDualOperatorKey = key;
      _lastDualOperatorSymbol = next;
    });
  }

  void _evaluateOrSave() {
    if (!_evaluated) {
      final result = _evaluateExpression(_displayValue);
      if (result == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('请输入正确的金额表达式')));
        return;
      }
      setState(() {
        _expression = '$_displayValue =';
        _displayValue = result.toStringAsFixed(2);
        _evaluated = true;
      });
    } else {
      unawaited(_save());
    }
  }

  /// 校验必填项后真正持久化这笔记账：写入 `Transaction` 并联动更新账户
  /// 余额(转账改两个账户)。校验失败时只提示、不关闭弹窗。
  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    void notify(String message) =>
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));

    final amount = double.tryParse(_displayValue);
    if (amount == null || amount <= 0) {
      notify(l10n.entryInvalidAmountError);
      return;
    }
    final type = TransactionType.values[_typeIndex];
    if (type != TransactionType.transfer && _selectedCategory == null) {
      notify(l10n.entryCategoryRequiredError);
      return;
    }
    if (type == TransactionType.transfer) {
      if (_account == null || _toAccount == null) {
        notify(l10n.entryAccountRequiredError);
        return;
      }
      if (_account!.id == _toAccount!.id) {
        notify(l10n.entrySameAccountError);
        return;
      }
    } else if (_account == null) {
      notify(l10n.entryAccountRequiredError);
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(entryControllerProvider.notifier).saveEntry(
            type: type,
            amount: amount,
            currencyCode: _currency.code,
            occurredAt: _date,
            categoryId: type == TransactionType.transfer ? null : _selectedCategory?.categoryId,
            accountId: type == TransactionType.transfer ? null : _account?.id,
            fromAccountId: type == TransactionType.transfer ? _account?.id : null,
            toAccountId: type == TransactionType.transfer ? _toAccount?.id : null,
            merchant: _merchantController.text.trim().isEmpty
                ? null
                : _merchantController.text.trim(),
            note: _noteController.text.trim().isEmpty ? null : _noteController.text.trim(),
          );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    notify('已保存这笔记账');
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked != null) setState(() => _date = picked);
  }

  String get _dateLabel =>
      '${_date.year}-${_date.month.toString().padLeft(2, '0')}-${_date.day.toString().padLeft(2, '0')}';

  /// 底部"日期"胶囊收起时显示的文案：当前日期就是今天则显示"今天 MM月DD日"，
  /// 否则只显示 MM月DD日，不强行套用"今天"这个词。
  String get _dateChipLabel {
    final now = DateTime.now();
    final isToday =
        _date.year == now.year &&
        _date.month == now.month &&
        _date.day == now.day;
    final monthDay =
        '${_date.month.toString().padLeft(2, '0')}月${_date.day.toString().padLeft(2, '0')}日';
    return isToday ? '今天 $monthDay' : monthDay;
  }

  Future<void> _openCategoryPicker() async {
    final picked = await showCategoryPicker(context);
    if (picked != null) setState(() => _selectedCategory = picked);
  }

  Future<void> _openCurrencyPicker() async {
    final picked = await showCurrencyPicker(context, _currency.code);
    if (picked != null) {
      setState(
        () => _currency = currencyOptions.firstWhere((c) => c.code == picked),
      );
    }
  }

  /// 账户选择弹窗：数据来自真实的 [accountListProvider](Task 3/4)，不再是
  /// 硬编码的账户名列表。`isDestination` 为真时选的是转账的"转入账户"。
  /// 弹窗内容用 [_AccountPickerSheet] 直接 `ref.watch`，和
  /// `category_picker_sheet.dart` 的 `_CategoryPickerContent` 是同一套
  /// 处理方式：不在打开弹窗前用 `ref.read(...future)` 预取一次，避免
  /// provider 首次订阅的时序问题导致弹窗一直不出现。
  Future<void> _pickAccount({bool isDestination = false}) async {
    final picked = await showModalBottomSheet<Account>(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (context) => const _AccountPickerSheet(),
    );
    if (picked == null) return;
    setState(() {
      if (isDestination) {
        _toAccount = picked;
      } else {
        _account = picked;
      }
    });
  }

  Future<void> _pickProject() async {
    final picked = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final project in _projects)
              ListTile(
                title: Text(project),
                onTap: () => Navigator.of(context).pop(project),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _project = picked);
  }

  Future<void> _editMerchant() async {
    final result = await _promptText(
      context,
      title: '商家',
      initialValue: _merchantController.text,
    );
    if (result != null) setState(() => _merchantController.text = result);
  }

  Future<void> _editMember() async {
    final result = await _promptText(
      context,
      title: '成员',
      initialValue: _member ?? '',
    );
    if (result != null) {
      setState(() => _member = result.isEmpty ? null : result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    // Sheet 固定高度、顶部只留一小段"露出"间距，让它始终读作浮层而不是
    // 整页；键盘弹起时 viewInsets.bottom 变大，这里先扣掉，外层 Padding
    // 再把同样高度补回作为键盘让位空间，两者相消，总高度恒为
    // "屏幕高度 - 顶部露出"，不会因为不同设备的键盘高度不同而溢出。
    final sheetHeight =
        media.size.height - media.viewInsets.bottom - media.padding.top - 48.h;
    // 点掉空白处收起系统软键盘；商户/备注失焦后 _systemKeyboardActive
    // 变 false，自定义计算器键盘会自动重新出现，两套键盘不会同屏抢位置。
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusScope.of(context).unfocus(),
      child: Padding(
        padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
        child: SizedBox(
          height: sheetHeight,
          child: Column(
            children: [
              // 表单内容在这里独立滚动；计算器键盘固定钉在最下方(见本方法
              // 末尾 _systemKeyboardActive 判断)，不会随着滚动查看商户/
              // 备注/共同支出而被滚出屏幕。
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 8.h),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '记一笔',
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _TypeTabs(
                        selectedIndex: _typeIndex,
                        onSelected: (i) => setState(() => _typeIndex = i),
                      ),
                      Column(
                        children: [
                          // 清空操作改成长按数字键盘的 ⌫ 键触发(见 _EntryKeypad)，
                          // 这里不再展示独立的"清空"文字按钮。
                          Padding(
                            padding: EdgeInsets.only(top: 14.h),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Center(
                                    child: Text(
                                      '${_currency.symbol} $_displayValue',
                                      style: TextStyle(
                                        fontSize: 40.sp,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                ),
                                _PhotoCaptureButton(
                                  attachedThumbnail:
                                      _attachedScreenshot?.thumbnail,
                                  onTap: () => ScaffoldMessenger.of(context)
                                      .showSnackBar(
                                        const SnackBar(content: Text('拍照识别')),
                                      ),
                                ),
                              ],
                            ),
                          ),
                          if (_expression.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(top: 6.h),
                              child: Text(
                                _expression,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 12.sp,
                                ),
                              ),
                            ),
                          SizedBox(height: 8.h),
                        ],
                      ),
                      Container(
                        decoration: BoxDecoration(
                          border: Border(
                            top: BorderSide(color: AppColors.line),
                          ),
                        ),
                        child: Column(
                          children: [
                            _FieldRow(
                              icon: Icons.grid_view_rounded,
                              label: '分类',
                              value: _selectedCategory
                                      ?.displayLabel
                                      .replaceAll(' / ', ' > ') ??
                                  '请选择分类',
                              placeholder: _selectedCategory == null,
                              onTap: _openCategoryPicker,
                            ),
                            _FieldRow(
                              icon: Icons.credit_card_outlined,
                              label: '账户',
                              value: _account == null
                                  ? '请选择账户'
                                  : '${_account!.name} (${_currency.code})',
                              placeholder: _account == null,
                              onTap: _pickAccount,
                            ),
                            if (_typeIndex == 2)
                              _FieldRow(
                                icon: Icons.credit_card_outlined,
                                label: AppLocalizations.of(context)!.entryToAccountFieldLabel,
                                value: _toAccount == null
                                    ? AppLocalizations.of(context)!.entryToAccountPlaceholder
                                    : '${_toAccount!.name} (${_currency.code})',
                                placeholder: _toAccount == null,
                                onTap: () => _pickAccount(isDestination: true),
                              ),
                            _FieldRow(
                              icon: Icons.person_outline,
                              label: '成员',
                              value: _member ?? '(无成员)',
                              placeholder: _member == null,
                              onTap: _editMember,
                              onClear: _member == null
                                  ? null
                                  : () => setState(() => _member = null),
                            ),
                            _FieldRow(
                              icon: Icons.storefront_outlined,
                              label: '商家',
                              value: _merchantController.text.isEmpty
                                  ? '(无商家)'
                                  : _merchantController.text,
                              placeholder: _merchantController.text.isEmpty,
                              onTap: _editMerchant,
                              onClear: _merchantController.text.isEmpty
                                  ? null
                                  : () => setState(_merchantController.clear),
                            ),
                            if (_dateExpanded)
                              _FieldRow(
                                icon: Icons.calendar_today_outlined,
                                label: '日期',
                                value: _dateLabel,
                                onTap: _pickDate,
                                onClear: () =>
                                    setState(() => _dateExpanded = false),
                              ),
                            if (_projectExpanded)
                              _FieldRow(
                                icon: Icons.folder_outlined,
                                label: '项目',
                                value: _project ?? '请选择项目',
                                placeholder: _project == null,
                                onTap: _pickProject,
                                onClear: () => setState(() {
                                  _projectExpanded = false;
                                  _project = null;
                                }),
                              ),
                            Padding(
                              padding: EdgeInsets.symmetric(vertical: 12.h),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Icon(
                                    Icons.description_outlined,
                                    size: 18.sp,
                                    color: AppColors.muted,
                                  ),
                                  SizedBox(width: 8.w),
                                  SizedBox(
                                    width: 56.w,
                                    child: Text(
                                      '备注',
                                      style: TextStyle(fontSize: 14.sp),
                                    ),
                                  ),
                                  Expanded(
                                    child: TextField(
                                      controller: _noteController,
                                      focusNode: _noteFocus,
                                      maxLines: null,
                                      textAlign: TextAlign.right,
                                      style: TextStyle(fontSize: 14.sp),
                                      decoration: InputDecoration(
                                        isDense: true,
                                        border: InputBorder.none,
                                        hintText: '可选',
                                        hintStyle: TextStyle(
                                          fontSize: 14.sp,
                                          color: AppColors.muted,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (!_dateExpanded || !_projectExpanded) ...[
                        SizedBox(height: 12.h),
                        Wrap(
                          spacing: 8.w,
                          runSpacing: 8.h,
                          children: [
                            if (!_dateExpanded)
                              _OptionalFieldChip(
                                label: _dateChipLabel,
                                onTap: () =>
                                    setState(() => _dateExpanded = true),
                              ),
                            if (!_projectExpanded)
                              _OptionalFieldChip(
                                label: '项目',
                                onTap: () =>
                                    setState(() => _projectExpanded = true),
                              ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (!_systemKeyboardActive)
                Padding(
                  padding: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 18.h),
                  child: _EntryKeypad(
                    onDigit: _appendKey,
                    onBackspace: _backspace,
                    onClear: _clear,
                    onDualOperator: _dualOperator,
                    currency: _currency,
                    onCurrencyTap: _openCurrencyPicker,
                    equalOrSaveLabel: _evaluated ? '保存' : '=',
                    onEqualOrSave: _evaluateOrSave,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 只支持 +-*/ 四则运算、无括号的简单表达式求值，服务于计算器式金额输入。
double? _evaluateExpression(String expression) {
  final tokens = <String>[];
  final buffer = StringBuffer();
  for (final char in expression.split('')) {
    if ('+-*/'.contains(char)) {
      if (buffer.isEmpty) return null;
      tokens.add(buffer.toString());
      tokens.add(char);
      buffer.clear();
    } else {
      buffer.write(char);
    }
  }
  if (buffer.isEmpty) return null;
  tokens.add(buffer.toString());

  final numbers = <double>[double.tryParse(tokens[0]) ?? double.nan];
  final operators = <String>[];
  for (var i = 1; i < tokens.length; i += 2) {
    final n = double.tryParse(tokens[i + 1]);
    if (n == null || n.isNaN) return null;
    operators.add(tokens[i]);
    numbers.add(n);
  }
  if (numbers.any((n) => n.isNaN)) return null;

  // 第一遍：先算乘除
  final resultNumbers = <double>[numbers.first];
  final resultOperators = <String>[];
  for (var i = 0; i < operators.length; i++) {
    final op = operators[i];
    final next = numbers[i + 1];
    if (op == '*' || op == '/') {
      if (op == '/' && next == 0) return null;
      resultNumbers[resultNumbers.length - 1] = op == '*'
          ? resultNumbers.last * next
          : resultNumbers.last / next;
    } else {
      resultOperators.add(op);
      resultNumbers.add(next);
    }
  }

  // 第二遍：再算加减
  var total = resultNumbers.first;
  for (var i = 0; i < resultOperators.length; i++) {
    total = resultOperators[i] == '+'
        ? total + resultNumbers[i + 1]
        : total - resultNumbers[i + 1];
  }
  return total;
}

/// 弹一个"标题+单行输入框"的对话框，用于编辑商家/成员这类简单文本字段。
/// 取消返回 null；点确定返回去掉首尾空白后的文本(可能是空字符串)。
Future<String?> _promptText(
  BuildContext context, {
  required String title,
  required String initialValue,
}) async {
  final controller = TextEditingController(text: initialValue);
  try {
    return await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: const Text('确定'),
          ),
        ],
      ),
    );
  } finally {
    controller.dispose();
  }
}

class _TypeTabs extends StatelessWidget {
  const _TypeTabs({required this.selectedIndex, required this.onSelected});

  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: const Color(0xFFE8EEE9),
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          for (var i = 0; i < _typeLabels.length; i++)
            Expanded(
              child: GestureDetector(
                onTap: () => onSelected(i),
                child: Container(
                  padding: EdgeInsets.symmetric(vertical: 9.h),
                  decoration: BoxDecoration(
                    color: selectedIndex == i
                        ? Colors.white
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(9.r),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    _typeLabels[i],
                    style: TextStyle(
                      fontSize: 14.sp,
                      fontWeight: FontWeight.w700,
                      color: selectedIndex == i
                          ? AppColors.accent
                          : AppColors.muted,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EntryKeypad extends StatelessWidget {
  const _EntryKeypad({
    required this.onDigit,
    required this.onBackspace,
    required this.onClear,
    required this.onDualOperator,
    required this.currency,
    required this.onCurrencyTap,
    required this.equalOrSaveLabel,
    required this.onEqualOrSave,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final void Function(String key, String first, String second) onDualOperator;
  final CurrencyOption currency;
  final VoidCallback onCurrencyTap;
  final String equalOrSaveLabel;
  final VoidCallback onEqualOrSave;

  static const _operatorColor = Color(0xFF3D4385);

  @override
  Widget build(BuildContext context) {
    Widget keyContainer(
      Widget child,
      VoidCallback onTap, {
      VoidCallback? onLongPress,
      Color? background,
    }) {
      return Expanded(
        child: InkWell(
          onTap: onTap,
          onLongPress: onLongPress,
          child: Container(
            height: 50.h,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: background ?? Colors.white,
              border: Border.all(color: const Color(0xFFECEFED)),
            ),
            child: child,
          ),
        ),
      );
    }

    Widget key(
      String label,
      VoidCallback onTap, {
      VoidCallback? onLongPress,
      Color? background,
      Color? foreground,
    }) {
      return keyContainer(
        Text(
          label,
          style: TextStyle(fontSize: 18.sp, color: foreground ?? AppColors.ink),
        ),
        onTap,
        onLongPress: onLongPress,
        background: background,
      );
    }

    return Column(
      children: [
        Row(
          children: [
            key('7', () => onDigit('7')),
            key('8', () => onDigit('8')),
            key('9', () => onDigit('9')),
            // 长按退格键即清空，不再单独展示"清空"按钮。
            key(
              '⌫',
              onBackspace,
              onLongPress: onClear,
              foreground: _operatorColor,
            ),
          ],
        ),
        Row(
          children: [
            key('4', () => onDigit('4')),
            key('5', () => onDigit('5')),
            key('6', () => onDigit('6')),
            key(
              '+ / −',
              () => onDualOperator('plusminus', '+', '-'),
              foreground: _operatorColor,
            ),
          ],
        ),
        Row(
          children: [
            key('1', () => onDigit('1')),
            key('2', () => onDigit('2')),
            key('3', () => onDigit('3')),
            key(
              '× / ÷',
              () => onDualOperator('muldiv', '*', '/'),
              foreground: _operatorColor,
            ),
          ],
        ),
        Row(
          children: [
            keyContainer(
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    currency.symbol,
                    style: TextStyle(
                      fontSize: 16.sp,
                      fontWeight: FontWeight.w700,
                      color: _operatorColor,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    currency.name,
                    style: TextStyle(fontSize: 9.sp, color: _operatorColor),
                  ),
                ],
              ),
              onCurrencyTap,
            ),
            key('0', () => onDigit('0')),
            key('.', () => onDigit('.')),
            key(
              equalOrSaveLabel,
              onEqualOrSave,
              background: const Color(0xFFFFD84D),
              foreground: const Color(0xFF5A4B00),
            ),
          ],
        ),
      ],
    );
  }
}

/// 账户选择弹窗内容：直接 `ref.watch(accountListProvider)`，加载中/出错都有
/// 对应展示，和 `category_picker_sheet.dart` 的处理方式一致。
class _AccountPickerSheet extends ConsumerWidget {
  const _AccountPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accountsAsync = ref.watch(accountListProvider);
    return SafeArea(
      child: accountsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, st) => Padding(
          padding: const EdgeInsets.all(24),
          child: Text('账户加载失败：$e'),
        ),
        data: (accounts) => Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final account in accounts)
              ListTile(
                title: Text(account.name),
                onTap: () => Navigator.of(context).pop(account),
              ),
          ],
        ),
      ),
    );
  }
}

/// "分类/账户/成员/商家/日期/项目"这类字段的统一展示行：图标 + 标签 +
/// 右对齐的值，点一下打开对应的编辑方式；onClear 非空时才在最右边显示
/// 一个 × (没有值可清时不展示，避免孤零零地悬着)。
class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    this.placeholder = false,
    this.onClear,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final bool placeholder;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.line)),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18.sp, color: AppColors.muted),
            SizedBox(width: 8.w),
            SizedBox(
              width: 56.w,
              child: Text(label, style: TextStyle(fontSize: 14.sp)),
            ),
            Expanded(
              child: Text(
                value,
                textAlign: TextAlign.right,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14.sp,
                  color: placeholder ? AppColors.muted : AppColors.ink,
                ),
              ),
            ),
            if (onClear != null) ...[
              SizedBox(width: 6.w),
              InkWell(
                onTap: onClear,
                child: Icon(Icons.close, size: 16.sp, color: AppColors.muted),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// 底部"日期/项目"这类可选字段的收起态：一个小胶囊，点一下把对应字段
/// 展开成上面的 _FieldRow。
class _OptionalFieldChip extends StatelessWidget {
  const _OptionalFieldChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(999.r),
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 8.h),
        decoration: BoxDecoration(
          color: const Color(0xFFE8EEE9),
          borderRadius: BorderRadius.circular(999.r),
        ),
        child: Text(label, style: TextStyle(fontSize: 13.sp)),
      ),
    );
  }
}

/// 金额右侧的"拍照"占位按钮，对应原型截图里金额区右上角的相机图标；
/// 拍照识别 OCR 功能还没做(见 CLAUDE.md 路线图 P1)，先只弹提示。
/// [attachedThumbnail] 非空时（由"最新截图"悬浮提示预附，见 showEntrySheet
/// 的 initialAttachment）改显示这张截图缩略图和"已附截图"文案，点击行为
/// 不变，仍是占位 SnackBar。
class _PhotoCaptureButton extends StatelessWidget {
  const _PhotoCaptureButton({required this.onTap, this.attachedThumbnail});

  final VoidCallback onTap;
  final Uint8List? attachedThumbnail;

  @override
  Widget build(BuildContext context) {
    final thumbnail = attachedThumbnail;
    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: onTap,
      child: Container(
        width: 56.w,
        padding: EdgeInsets.symmetric(vertical: 8.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: AppColors.line),
        ),
        child: thumbnail == null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.accent,
                    size: 20.sp,
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    '拍照',
                    style: TextStyle(fontSize: 10.sp, color: AppColors.muted),
                  ),
                ],
              )
            : Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8.r),
                    child: Image.memory(
                      thumbnail,
                      width: 28.w,
                      height: 28.w,
                      fit: BoxFit.cover,
                    ),
                  ),
                  SizedBox(height: 2.h),
                  Text(
                    AppLocalizations.of(context)!.screenshotSuggestionAttachedLabel,
                    style: TextStyle(fontSize: 9.sp, color: AppColors.muted),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
      ),
    );
  }
}
