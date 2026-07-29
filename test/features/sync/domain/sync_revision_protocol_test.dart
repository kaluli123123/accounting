import 'package:flutter_test/flutter_test.dart';

import 'package:accounting/features/sync/domain/sync_models.dart';
import 'package:accounting/features/sync/domain/sync_revision_protocol.dart';

void main() {
  group('syncMutationFingerprint', () {
    test('结果始终是定长 16 位小写十六进制字符串', () {
      final hexPattern = RegExp(r'^[0-9a-f]{16}$');
      for (var i = 0; i < 500; i++) {
        final fingerprint = syncMutationFingerprint(SyncOperation.upsert, {
          'n': i,
          'note': 'item-$i',
        });
        expect(
          fingerprint,
          matches(hexPattern),
          reason: '第 $i 次输入产生的指纹格式不对: $fingerprint',
        );
      }
    });

    test('相同输入产生相同指纹，不同输入产生不同指纹', () {
      const payload = {'amount': 12.5, 'merchant': '咖啡'};
      final first = syncMutationFingerprint(SyncOperation.upsert, payload);
      final second = syncMutationFingerprint(SyncOperation.upsert, payload);
      final different = syncMutationFingerprint(SyncOperation.delete, payload);

      expect(first, second);
      expect(first, isNot(different));
    });
  });
}
