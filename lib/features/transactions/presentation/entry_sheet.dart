import 'dart:async';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';

import '../../../core/categories/category_display_name.dart';
import '../../../core/categories/category_providers.dart';
import '../../../core/firebase/firebase_runtime.dart';
import '../../../core/ocr/receipt_extraction_service.dart';
import '../../../core/screenshots/latest_screenshot_gateway.dart';
import '../../../core/screenshots/screenshot_suggestion.dart';
import '../../../core/theme/app_theme.dart';
import '../../../l10n/app_localizations.dart';
import '../../accounts/application/account_providers.dart';
import '../../accounts/domain/account.dart';
import '../../accounts/presentation/account_display_name.dart';
import '../application/entry_controller.dart';
import '../domain/transaction.dart';
import '../domain/transaction_repository.dart';
import 'category_picker_sheet.dart';
import 'currency_picker_sheet.dart';
import 'media_picker_page.dart';

/// "记一笔"底部弹窗：支出/收入/转账 tab + 计算器式金额键盘 + 一列字段行
/// (分类/账户/成员/商家/备注)，日期/项目默认收在底部胶囊里、点开才展开
/// 成列表里的一行，对齐产品调研截图的排版。
/// [initialAttachment] 由"最新截图"全局悬浮提示（见 app_shell.dart）传入，
/// 打开时直接把该截图预附为凭证图片展示；不传时（原有 FAB 入口）行为不变。
/// [prefill] 来自记账模板，只预填字段，不会自动保存正式交易。
Future<void> showEntrySheet(
  BuildContext context, {
  String? transactionId,
  ScreenshotSuggestion? initialAttachment,
  TransactionPrefill? prefill,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22.r)),
    ),
    builder: (context) => _EntrySheetContent(
      transactionId: transactionId,
      initialAttachment: initialAttachment,
      prefill: prefill,
    ),
  );
}

class _EntrySheetContent extends ConsumerStatefulWidget {
  const _EntrySheetContent({
    this.transactionId,
    this.initialAttachment,
    this.prefill,
  });

  final String? transactionId;
  final ScreenshotSuggestion? initialAttachment;
  final TransactionPrefill? prefill;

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
  TransactionStatus _status = TransactionStatus.settled;
  bool _saving = false;
  bool _ocrRunning = false;
  String? _attachmentFeedback;
  bool _attachmentFeedbackIsError = false;
  Set<ReceiptField> _lowConfidenceFields = {};
  DateTime _date = DateTime.now();
  final _merchantController = TextEditingController();
  final _noteController = TextEditingController();
  final _noteFocus = FocusNode();

  List<TransactionAttachmentDraft> _attachments = [];
  bool _attachmentEdited = false;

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
    // 维护一份重复的布尔状态。商家改成弹对话框编辑(_promptText)，
    // 不再有常驻的输入框和焦点需要跟踪。
    _noteFocus.addListener(_handleTextFieldFocusChange);
    final screenshot = widget.initialAttachment;
    if (screenshot != null && screenshot.thumbnail != null) {
      _attachments = [
        TransactionAttachmentDraft(
          fileName:
              'screenshot_${screenshot.createdAt.millisecondsSinceEpoch}.jpg',
          mimeType: 'image/jpeg',
          bytes: screenshot.thumbnail!,
        ),
      ];
      unawaited(_upgradeScreenshotAttachment(screenshot));
    }
    final transactionId = widget.transactionId;
    if (transactionId != null) {
      unawaited(_loadPersistedAttachments(transactionId));
    }
    final prefill = widget.prefill;
    if (prefill != null) {
      _typeIndex = prefill.type.index.clamp(0, 2);
      _displayValue = prefill.amount.toStringAsFixed(2);
      _evaluated = true;
      _currency = currencyOptions.firstWhere(
        (currency) => currency.code == prefill.currencyCode,
        orElse: () => _currency,
      );
      _date = prefill.occurredAt ?? _date;
      _status = prefill.status;
      if (prefill.categoryId != null) {
        _selectedCategory = CategoryPickResult(
          categoryId: prefill.categoryId!,
          categoryName: prefill.categoryLabel ?? prefill.categoryId!,
          subcategoryName: '',
        );
      }
      _merchantController.text = prefill.merchant ?? '';
      _noteController.text = prefill.note ?? '';
      unawaited(_resolvePrefillAccounts(prefill));
    }
  }

  /// 将模板中的账户 ID 解析成当前账户实体；账户已不存在时保持未选择，
  /// 让用户在保存前重新指定，避免静默写入错误账户。
  Future<void> _resolvePrefillAccounts(TransactionPrefill prefill) async {
    final accounts = await ref.read(accountListProvider.future);
    if (!mounted) return;
    Account? findAccount(String? id) {
      if (id == null) return null;
      for (final account in accounts) {
        if (account.id == id) return account;
      }
      return null;
    }

    setState(() {
      _account = findAccount(
        prefill.type == TransactionType.transfer
            ? prefill.fromAccountId
            : prefill.accountId,
      );
      _toAccount = findAccount(prefill.toAccountId);
    });
  }

  void _handleTextFieldFocusChange() => setState(() {});

  /// 仅在用户已选择使用截图后读取原图，并替换检测阶段的低清缩略图。
  Future<void> _upgradeScreenshotAttachment(
    ScreenshotSuggestion screenshot,
  ) async {
    final original = await const LatestScreenshotGateway().fetchOriginalBytes(
      screenshot.assetId,
    );
    if (!mounted ||
        _attachmentEdited ||
        original == null ||
        original.bytes.length > maxTransactionAttachmentBytes) {
      return;
    }
    setState(() {
      final extension = switch (original.mimeType) {
        'image/png' => 'png',
        'image/webp' => 'webp',
        _ => 'jpg',
      };
      _attachments = [
        TransactionAttachmentDraft(
          fileName:
              'screenshot_${screenshot.createdAt.millisecondsSinceEpoch}.$extension',
          mimeType: original.mimeType,
          bytes: original.bytes,
        ),
      ];
    });
  }

  /// 编辑交易时加载原有附件；若用户已经手动选择或移除附件，则不覆盖新选择。
  Future<void> _loadPersistedAttachments(String transactionId) async {
    final attachments = await ref
        .read(entryControllerProvider.notifier)
        .loadAttachments(transactionId);
    if (!mounted || _attachmentEdited) return;
    setState(() {
      _attachments = attachments
          .map(
            (attachment) => TransactionAttachmentDraft(
              fileName: attachment.fileName,
              mimeType: attachment.mimeType,
              bytes: attachment.bytes,
              ocrCandidateJson: attachment.ocrCandidateJson,
            ),
          )
          .toList();
    });
  }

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
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppLocalizations.of(context)!.entryInvalidExpressionError,
            ),
          ),
        );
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

  /// 校验必填项后新增或更新交易；仓库负责在单个事务内同步账户余额。
  Future<void> _save() async {
    if (_saving) return;
    final l10n = AppLocalizations.of(context)!;
    void notify(String message) =>
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(message)));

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
      if (_account!.currencyCode != _toAccount!.currencyCode) {
        notify(l10n.entryAccountCurrencyMismatchError);
        return;
      }
    } else if (_account == null) {
      notify(l10n.entryAccountRequiredError);
      return;
    } else if (_account!.currencyCode != _currency.code) {
      notify(l10n.entryAccountCurrencyMismatchError);
      return;
    }

    setState(() => _saving = true);
    try {
      await ref
          .read(entryControllerProvider.notifier)
          .saveEntry(
            transactionId: widget.transactionId,
            type: type,
            amount: amount,
            currencyCode: _currency.code,
            occurredAt: _date,
            status: _status,
            categoryId: type == TransactionType.transfer
                ? null
                : _selectedCategory?.categoryId,
            accountId: type == TransactionType.transfer ? null : _account?.id,
            fromAccountId: type == TransactionType.transfer
                ? _account?.id
                : null,
            toAccountId: type == TransactionType.transfer
                ? _toAccount?.id
                : null,
            merchant: _merchantController.text.trim().isEmpty
                ? null
                : _merchantController.text.trim(),
            note: _noteController.text.trim().isEmpty
                ? null
                : _noteController.text.trim(),
            attachments: _attachments,
          );
    } on TransferAccountScopeMismatch {
      if (mounted) {
        notify(l10n.entryTransferScopeMismatchMessage);
      }
      return;
    } catch (error) {
      debugPrint('Entry save failed: $error');
      if (mounted) {
        notify(l10n.entrySaveFailedMessage);
      }
      return;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
    if (!mounted) return;
    Navigator.of(context).pop();
    notify(
      widget.transactionId == null
          ? l10n.entrySavedSnackbar
          : l10n.entryUpdatedSnackbar,
    );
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

  Future<void> _openCategoryPicker() async {
    final picked = await showCategoryPicker(context);
    if (picked != null) setState(() => _selectedCategory = picked);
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
    if (!mounted) return;
    final l10n = AppLocalizations.of(context)!;
    if (isDestination &&
        _account != null &&
        picked.currencyCode != _account!.currencyCode) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.entryAccountCurrencyMismatchError)),
      );
      return;
    }
    setState(() {
      if (isDestination) {
        _toAccount = picked;
      } else {
        _account = picked;
        _toAccount = _toAccount?.currencyCode == picked.currencyCode
            ? _toAccount
            : null;
      }
      _currency = currencyOptions.firstWhere(
        (currency) => currency.code == picked.currencyCode,
        orElse: () => CurrencyOption(
          code: picked.currencyCode,
          symbol: picked.currencyCode,
        ),
      );
    });
  }

  Future<void> _editMerchant() async {
    final l10n = AppLocalizations.of(context)!;
    final result = await _promptText(
      context,
      title: l10n.entryMerchantFieldLabel,
      initialValue: _merchantController.text,
    );
    if (result != null) setState(() => _merchantController.text = result);
  }

  /// 金额旁"扫一扫"快捷入口：选好图片后替换当前附件，并通过项目统一的
  /// Firebase AI 结构化提取服务预填；结果只停留在表单，仍需用户主动保存。
  Future<void> _quickScanAttachment() async {
    final picked = await MediaPickerPage.open(context, multiSelect: false);
    if (picked == null || picked.isEmpty || !mounted) return;
    final image = picked.first;
    final l10n = AppLocalizations.of(context)!;
    if (image.bytes.length > maxTransactionAttachmentBytes) {
      setState(() {
        _attachmentFeedback = l10n.entryAttachmentTooLarge;
        _attachmentFeedbackIsError = true;
      });
      return;
    }
    final attachment = TransactionAttachmentDraft(
      fileName: image.fileName,
      mimeType: image.mimeType,
      bytes: image.bytes,
    );
    setState(() {
      _attachmentEdited = true;
      _attachments = [attachment];
      _attachmentFeedback = null;
    });
    await _extractAttachment();
  }

  /// 底部"添加凭证"：自定义选图页多选模式，选好的图片追加到现有附件里。
  Future<void> _pickAttachments() async {
    final picked = await MediaPickerPage.open(context, multiSelect: true);
    if (picked == null || picked.isEmpty || !mounted) return;
    final l10n = AppLocalizations.of(context)!;
    final accepted = <TransactionAttachmentDraft>[];
    var skipped = 0;
    for (final image in picked) {
      if (image.bytes.length > maxTransactionAttachmentBytes) {
        skipped++;
        continue;
      }
      accepted.add(
        TransactionAttachmentDraft(
          fileName: image.fileName,
          mimeType: image.mimeType,
          bytes: image.bytes,
        ),
      );
    }
    if (accepted.isNotEmpty) {
      setState(() {
        _attachmentEdited = true;
        _attachments = [..._attachments, ...accepted];
        _attachmentFeedback = null;
      });
    }
    if (skipped > 0 && mounted) {
      setState(() {
        _attachmentFeedback = l10n.entryAttachmentTooLarge;
        _attachmentFeedbackIsError = true;
      });
    }
  }

  /// 从系统文件选择器追加一份 PDF 凭证，后续沿用图片相同的留存、移除与
  /// Firebase AI 预填流程。
  Future<void> _pickPdfAttachment() async {
    final l10n = AppLocalizations.of(context)!;
    try {
      final file = await openFile(
        acceptedTypeGroups: [
          XTypeGroup(
            label: l10n.entryAttachmentPdfFileLabel,
            extensions: const ['pdf'],
            mimeTypes: const ['application/pdf'],
          ),
        ],
      );
      if (file == null || !mounted) return;
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.length > maxTransactionAttachmentBytes) {
        setState(() {
          _attachmentFeedback = l10n.entryAttachmentTooLarge;
          _attachmentFeedbackIsError = true;
        });
        return;
      }
      setState(() {
        _attachmentEdited = true;
        _attachments = [
          ..._attachments,
          TransactionAttachmentDraft(
            fileName: file.name,
            mimeType: 'application/pdf',
            bytes: bytes,
          ),
        ];
        _attachmentFeedback = null;
      });
    } catch (error) {
      debugPrint('PDF attachment selection failed: $error');
      if (!mounted) return;
      setState(() {
        _attachmentFeedback = l10n.entryAttachmentReadFailedMessage;
        _attachmentFeedbackIsError = true;
      });
    }
  }

  void _removeAttachment() {
    setState(() {
      _attachmentEdited = true;
      _attachments = [];
      _attachmentFeedback = null;
    });
  }

  /// 识别当前附件并只更新表单字段；任何结果都必须由用户再次检查并点保存。
  Future<void> _extractAttachment() async {
    if (_ocrRunning || _attachments.isEmpty) return;
    final l10n = AppLocalizations.of(context)!;
    if (!FirebaseRuntime.isAvailable) {
      setState(() {
        _attachmentFeedback = l10n.settingsOcrConfigurationMessage;
        _attachmentFeedbackIsError = true;
      });
      return;
    }
    setState(() {
      _ocrRunning = true;
      _attachmentFeedback = null;
    });
    try {
      final attachment = _attachments.first;
      final result = await const ReceiptExtractionService().extract(
        bytes: attachment.bytes,
        mimeType: attachment.mimeType,
      );
      if (!mounted) return;
      setState(() {
        _attachments = [
          TransactionAttachmentDraft(
            fileName: attachment.fileName,
            mimeType: attachment.mimeType,
            bytes: attachment.bytes,
            ocrCandidateJson: result.toJsonString(),
          ),
          ..._attachments.skip(1),
        ];
      });
      await _applyExtractionResult(result);
      if (!mounted) return;
      setState(() {
        _attachmentFeedback = l10n.entryOcrPrefilledMessage;
        _attachmentFeedbackIsError = false;
      });
    } catch (error) {
      debugPrint('Receipt extraction failed: $error');
      if (!mounted) return;
      setState(() {
        _attachmentFeedback = l10n.entryOcrFailedMessage;
        _attachmentFeedbackIsError = true;
      });
    } finally {
      if (mounted) setState(() => _ocrRunning = false);
    }
  }

  /// 把 Firebase AI 返回的结构化候选套到表单字段；调用方负责决定何时展示
  /// "识别完成"提示，且本方法不会保存交易。
  Future<void> _applyExtractionResult(ReceiptExtractionResult result) async {
    final l10n = AppLocalizations.of(context)!;
    final categories = await ref.read(categoryListProvider.future);
    if (!mounted) return;
    CategoryPickResult? matchedCategory;
    final expectedCategory = result.categoryName?.trim().toLowerCase();
    if (expectedCategory != null) {
      for (final category in categories) {
        final displayName = categoryDisplayName(l10n, category);
        if (displayName.toLowerCase() == expectedCategory ||
            category.name.toLowerCase() == expectedCategory) {
          matchedCategory = CategoryPickResult(
            categoryId: category.id,
            categoryName: displayName,
            subcategoryName: '',
          );
          break;
        }
      }
    }
    setState(() {
      if (result.amount != null) {
        _displayValue = result.amount!.toStringAsFixed(2);
        _evaluated = true;
      }
      if (result.currencyCode != null) {
        _currency = currencyOptions.firstWhere(
          (currency) => currency.code == result.currencyCode,
          orElse: () => CurrencyOption(
            code: result.currencyCode!,
            symbol: result.currencyCode!,
          ),
        );
      }
      if (result.merchant != null) {
        _merchantController.text = result.merchant!;
      }
      if (result.note != null) {
        _noteController.text = result.note!;
      }
      if (result.occurredAt != null) {
        _date = result.occurredAt!;
      }
      if (matchedCategory != null) {
        _selectedCategory = matchedCategory;
      }
      _lowConfidenceFields = result.lowConfidenceFields;
    });
  }

  String _lowConfidenceLabel(AppLocalizations l10n) {
    final labels = _lowConfidenceFields.map(
      (field) => switch (field) {
        ReceiptField.amount => l10n.entryOcrFieldAmount,
        ReceiptField.currency => l10n.entryOcrFieldCurrency,
        ReceiptField.merchant => l10n.entryOcrFieldMerchant,
        ReceiptField.date => l10n.entryOcrFieldDate,
        ReceiptField.category => l10n.entryOcrFieldCategory,
      },
    );
    return l10n.entryOcrLowConfidenceMessage(labels.join(', '));
  }

  /// 商家是可选项：没填时显示成小胶囊，点击后走原有 [_editMerchant] 弹窗；
  /// 已填时展示成和其他字段一致的整行，右侧 x 清空后自动变回胶囊。
  Widget _buildMerchantSection(AppLocalizations l10n) {
    if (_merchantController.text.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 10.h),
        child: Align(
          alignment: Alignment.centerLeft,
          child: InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: _editMerchant,
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
              decoration: BoxDecoration(
                color: AppColors.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 14.sp,
                    color: AppColors.accent,
                  ),
                  SizedBox(width: 4.w),
                  Text(
                    l10n.entryMerchantFieldLabel,
                    style: TextStyle(fontSize: 12.sp, color: AppColors.accent),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return _FieldRow(
      icon: Icons.storefront_outlined,
      label: l10n.entryMerchantFieldLabel,
      value: _merchantController.text,
      onTap: _editMerchant,
      onClear: () => setState(_merchantController.clear),
    );
  }

  /// 添加凭证入口挪到表单最下方，支持多选追加：缩略图(带数量角标) +
  /// 手动"识别并预填"(Firebase AI，只作用于第一张) + 移除全部。保留与
  /// 删除策略在选中附件后直接显示，避免用户误以为原图会被上传或永久保留。
  Widget _buildAttachmentSection(AppLocalizations l10n) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 12.h),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.receipt_long_outlined,
                size: 18.sp,
                color: AppColors.muted,
              ),
              SizedBox(width: 8.w),
              Expanded(
                child: Text(
                  l10n.entryAttachmentAddLabel,
                  style: TextStyle(fontSize: 14.sp),
                ),
              ),
              _PhotoCaptureButton(
                attachment: _attachments.isEmpty ? null : _attachments.first,
                count: _attachments.length,
                onTap: _pickAttachments,
              ),
              IconButton(
                onPressed: _pickPdfAttachment,
                tooltip: l10n.entryAttachmentPdfActionTooltip,
                icon: const Icon(Icons.picture_as_pdf_outlined),
              ),
              if (_attachments.isNotEmpty)
                IconButton(
                  onPressed: _ocrRunning ? null : _extractAttachment,
                  tooltip: l10n.entryOcrActionTooltip,
                  icon: _ocrRunning
                      ? SizedBox.square(
                          dimension: 20.sp,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.auto_awesome),
                ),
              if (_attachments.isNotEmpty)
                IconButton(
                  onPressed: _removeAttachment,
                  tooltip: l10n.entryAttachmentRemoveTooltip,
                  icon: const Icon(Icons.close),
                ),
            ],
          ),
          if (_attachments.isNotEmpty)
            Padding(
              padding: EdgeInsets.only(top: 4.h, left: 26.w),
              child: Text(
                l10n.entryAttachmentRetentionPolicy,
                style: TextStyle(color: AppColors.muted, fontSize: 12.sp),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final media = MediaQuery.of(context);
    final colors = Theme.of(context).colorScheme;
    final isTransfer = _typeIndex == TransactionType.transfer.index;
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
                        widget.transactionId == null
                            ? l10n.entrySheetTitle
                            : l10n.entryEditSheetTitle,
                        style: TextStyle(
                          fontSize: 20.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 12.h),
                      _TypeTabs(
                        labels: [
                          l10n.transactionTypeExpenseLabel,
                          l10n.transactionTypeIncomeLabel,
                          l10n.transactionTypeTransferLabel,
                        ],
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
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '${_currency.symbol} $_displayValue',
                                      style: TextStyle(
                                        fontSize: 40.sp,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                _QuickScanButton(onTap: _quickScanAttachment),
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
                            if (_lowConfidenceFields.isNotEmpty)
                              Semantics(
                                liveRegion: true,
                                child: ListTile(
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 12.w,
                                  ),
                                  tileColor: colors.errorContainer,
                                  textColor: colors.onErrorContainer,
                                  iconColor: colors.onErrorContainer,
                                  leading: const Icon(
                                    Icons.fact_check_outlined,
                                  ),
                                  title: Text(_lowConfidenceLabel(l10n)),
                                ),
                              ),
                            if (!isTransfer)
                              _FieldRow(
                                icon: Icons.grid_view_rounded,
                                label: l10n.entryCategoryFieldLabel,
                                value:
                                    _selectedCategory?.displayLabel.replaceAll(
                                      ' / ',
                                      ' > ',
                                    ) ??
                                    l10n.entryCategoryPlaceholder,
                                placeholder: _selectedCategory == null,
                                onTap: _openCategoryPicker,
                              ),
                            _FieldRow(
                              icon: isTransfer
                                  ? Icons.north_east_rounded
                                  : Icons.credit_card_outlined,
                              label: l10n.entryAccountFieldLabel,
                              value: _account == null
                                  ? l10n.entryAccountPlaceholder
                                  : _accountLabel(l10n, _account!),
                              placeholder: _account == null,
                              onTap: _pickAccount,
                            ),
                            if (isTransfer)
                              _FieldRow(
                                icon: Icons.south_west_rounded,
                                label: l10n.entryToAccountFieldLabel,
                                value: _toAccount == null
                                    ? l10n.entryToAccountPlaceholder
                                    : _accountLabel(l10n, _toAccount!),
                                placeholder: _toAccount == null,
                                onTap: () => _pickAccount(isDestination: true),
                              ),
                            _FieldRow(
                              icon: Icons.calendar_today_outlined,
                              label: l10n.entryDateFieldLabel,
                              value: MaterialLocalizations.of(context)
                                  .formatMediumDate(_date),
                              onTap: _pickDate,
                            ),
                            SwitchListTile.adaptive(
                              contentPadding: EdgeInsets.zero,
                              secondary: Icon(
                                Icons.schedule_outlined,
                                size: 18.sp,
                                color: AppColors.muted,
                              ),
                              title: Text(
                                l10n.entryStatusFieldLabel,
                                style: TextStyle(fontSize: 14.sp),
                              ),
                              subtitle: Text(
                                _status == TransactionStatus.settled
                                    ? l10n.entryStatusSettledDescription
                                    : l10n.entryStatusPendingDescription,
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 11.sp,
                                ),
                              ),
                              value: _status == TransactionStatus.settled,
                              onChanged: (settled) => setState(
                                () => _status = settled
                                    ? TransactionStatus.settled
                                    : TransactionStatus.pending,
                              ),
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
                                      l10n.entryNoteFieldLabel,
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
                                        hintText: l10n.entryOptionalHint,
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
                            _buildMerchantSection(l10n),
                            if (_attachmentFeedback case final message?)
                              Semantics(
                                liveRegion: true,
                                child: Padding(
                                  padding: EdgeInsets.only(top: 6.h),
                                  child: Text(
                                    message,
                                    style: TextStyle(
                                      color: _attachmentFeedbackIsError
                                          ? AppColors.danger
                                          : AppColors.accent,
                                      fontSize: 12.sp,
                                    ),
                                  ),
                                ),
                              ),
                            _buildAttachmentSection(l10n),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (!_systemKeyboardActive)
                SafeArea(
                  top: false,
                  minimum: EdgeInsets.fromLTRB(18.w, 8.h, 18.w, 18.h),
                  child: _EntryKeypad(
                    onDigit: _appendKey,
                    onBackspace: _backspace,
                    onClear: _clear,
                    onDualOperator: _dualOperator,
                    currency: _currency,
                    equalOrSaveLabel: _evaluated
                        ? AppLocalizations.of(context)!.accountDialogSave
                        : '=',
                    onEqualOrSave: _saving ? null : _evaluateOrSave,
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
  final l10n = AppLocalizations.of(context)!;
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
            child: Text(l10n.categoryDialogCancel),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogContext).pop(controller.text.trim()),
            child: Text(l10n.entryDialogConfirm),
          ),
        ],
      ),
    );
  } finally {
    controller.dispose();
  }
}

class _TypeTabs extends StatelessWidget {
  const _TypeTabs({
    required this.labels,
    required this.selectedIndex,
    required this.onSelected,
  });

  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(4.w),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12.r),
      ),
      child: Row(
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Semantics(
                selected: selectedIndex == i,
                child: TextButton(
                  onPressed: () => onSelected(i),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    backgroundColor: selectedIndex == i
                        ? Theme.of(context).colorScheme.primary
                        : Colors.transparent,
                    foregroundColor: selectedIndex == i
                        ? Theme.of(context).colorScheme.onPrimary
                        : Theme.of(context).colorScheme.onSurface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9.r),
                    ),
                  ),
                  child: Text(labels[i], textAlign: TextAlign.center),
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
    required this.equalOrSaveLabel,
    required this.onEqualOrSave,
  });

  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onClear;
  final void Function(String key, String first, String second) onDualOperator;
  final CurrencyOption currency;
  final String equalOrSaveLabel;
  final VoidCallback? onEqualOrSave;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final operatorColor = colors.primary;
    Widget keyContainer(
      Widget child,
      VoidCallback? onTap, {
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
              color: background ?? colors.surfaceContainerLow,
              border: Border.all(color: colors.outlineVariant),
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
          style: TextStyle(
            fontSize: 18.sp,
            color: foreground ?? colors.onSurface,
          ),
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
              foreground: operatorColor,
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
              foreground: operatorColor,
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
              foreground: operatorColor,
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
                      color: operatorColor,
                    ),
                  ),
                  SizedBox(height: 1.h),
                  Text(
                    currency.code,
                    style: TextStyle(fontSize: 9.sp, color: operatorColor),
                  ),
                ],
              ),
              null,
            ),
            key('0', () => onDigit('0')),
            key('.', () => onDigit('.')),
            keyContainer(
              onEqualOrSave == null
                  ? CircularProgressIndicator.adaptive(
                      backgroundColor: colors.onPrimary,
                    )
                  : Text(
                      equalOrSaveLabel,
                      style: TextStyle(
                        color: colors.onPrimary,
                        fontSize: 18.sp,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
              onEqualOrSave,
              background: colors.primary,
            ),
          ],
        ),
      ],
    );
  }
}

/// 账户选择弹窗内容：直接 `ref.watch(accountListProvider)`，加载中/出错都有
/// 对应展示，和 `category_picker_sheet.dart` 的处理方式一致。
String _accountLabel(AppLocalizations l10n, Account account) {
  final owner = account.ownerType == AccountOwnerType.shared
      ? l10n.accountOwnerSharedLabel
      : l10n.accountOwnerIndividualLabel;
  return '${accountDisplayName(l10n, account)} · $owner · ${account.currencyCode}';
}

class _AccountPickerSheet extends ConsumerWidget {
  const _AccountPickerSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final accountsAsync = ref.watch(accountListProvider);
    return SafeArea(
      child: accountsAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(24),
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, st) => Padding(
          padding: const EdgeInsets.all(24),
          child: Text(AppLocalizations.of(context)!.accountLoadErrorMessage),
        ),
        data: (accounts) => ListView(
          shrinkWrap: true,
          children: [
            for (final account in accounts)
              ListTile(
                title: Text(_accountLabel(l10n, account)),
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
        constraints: const BoxConstraints(minHeight: 48),
        padding: EdgeInsets.symmetric(vertical: 12.h),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Theme.of(context).dividerColor),
          ),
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
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: placeholder ? FontWeight.w400 : FontWeight.w600,
                  color: placeholder
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
            if (onClear == null)
              const Icon(Icons.chevron_right_rounded, size: 20),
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

/// 显示交易附件入口；图片展示缩略图，PDF 展示文件图标；[count] 大于 1 时
/// 右上角叠一个数量角标，提示当前不止一张附件。
class _PhotoCaptureButton extends StatelessWidget {
  const _PhotoCaptureButton({
    required this.onTap,
    this.attachment,
    this.count = 0,
  });

  final VoidCallback onTap;
  final TransactionAttachmentDraft? attachment;
  final int count;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: 56.w,
            padding: EdgeInsets.symmetric(vertical: 8.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14.r),
              border: Border.all(color: AppColors.line),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (attachment?.mimeType.startsWith('image/') == true)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8.r),
                    child: Image.memory(
                      attachment!.bytes,
                      width: 28.w,
                      height: 28.w,
                      fit: BoxFit.cover,
                    ),
                  )
                else
                  Icon(
                    attachment == null
                        ? Icons.attach_file
                        : Icons.picture_as_pdf_outlined,
                    size: 28.sp,
                  ),
                SizedBox(height: 2.h),
                Text(
                  attachment == null
                      ? AppLocalizations.of(context)!.entryAttachmentAddLabel
                      : AppLocalizations.of(context)!
                            .entryAttachmentAttachedLabel,
                  style: TextStyle(fontSize: 9.sp, color: AppColors.muted),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          if (count > 1)
            Positioned(
              right: -4.w,
              top: -4.h,
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 1.h),
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '$count',
                  style: TextStyle(fontSize: 9.sp, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// 金额旁的"扫一扫"快捷入口：固定相机图标，和 [_PhotoCaptureButton] 同款
/// 外框样式，但不展示附件缩略图,那是底部"添加凭证"区域的职责。
class _QuickScanButton extends StatelessWidget {
  const _QuickScanButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.photo_camera_outlined, size: 28.sp),
            SizedBox(height: 2.h),
            Text(
              AppLocalizations.of(context)!.entryQuickScanLabel,
              style: TextStyle(fontSize: 9.sp, color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
