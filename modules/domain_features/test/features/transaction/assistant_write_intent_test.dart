import 'package:domain_features/features/financial_assistant/domain/entities/assistant_write_intent.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('natural income with an amount is a record request', () {
    expect(
      AssistantWriteIntent.authorizes(
        'Nhận 200K tiền trợ cấp vào ví Ngân hàng.',
      ),
      isTrue,
    );
    for (final text in [
      'Nhận thông báo',
      'Nhận',
      'Kiểm tra nhận 200K chưa',
      'Không nhận 200K',
    ]) {
      expect(AssistantWriteIntent.authorizes(text), isFalse, reason: text);
    }
  });

  test('explicit expense requests can authorize recording', () {
    expect(
      AssistantWriteIntent.authorizes(
        'Chi tiêu: 85.000 đ 12:15 12/12/2020; ví: Tiền mặt; note: đi ăn trưa',
      ),
      isTrue,
    );
    expect(
      AssistantWriteIntent.authorizes(
        'Kiểm tra khoản ăn trưa, nếu chưa có thì ghi vào ví Tiền mặt',
      ),
      isTrue,
    );
  });

  test(
    'lookups, refusals and an attachment alone cannot authorize writing',
    () {
      for (final input in [
        '',
        'Kiểm tra đã ghi 85.000 đ tiền ăn trưa chưa',
        'Đừng ghi khoản chi này',
        'Please check whether I need to record lunch',
        'Do not record lunch yet',
      ]) {
        expect(AssistantWriteIntent.authorizes(input), isFalse, reason: input);
      }
    },
  );

  test(
    'record requests and lookup requests are distinct in every app locale',
    () {
      const requests = [
        (
          'Ghi khoản thu 200.000 đ vào ví Tiền mặt',
          'Hôm nay tôi đã ghi khoản ăn trưa chưa?',
        ),
        (r'Log $85 for lunch from Cash', 'Check if I logged lunch'),
        ('현금 지갑에서 점심값 8500원 기록해 줘', '점심값이 기록됐는지 알려 줘'),
        ('現金の財布から昼食代850円を記録して', '昼食代を記録していますか？'),
        ('记录一笔支出：午餐85元，用现金', '午餐记录过了吗？'),
      ];
      for (final (record, lookup) in requests) {
        expect(AssistantWriteIntent.authorizes(record), isTrue, reason: record);
        expect(AssistantWriteIntent.isReadOnly(lookup), isTrue, reason: lookup);
        expect(
          AssistantWriteIntent.authorizes(lookup),
          isFalse,
          reason: lookup,
        );
      }
    },
  );

  test('explicit conditional requests can record after a lookup', () {
    for (final request in [
      '확인해 줘. 없으면 기록해 줘',
      '確認して、なければ記録して',
      '查一下，如果没有就记录',
    ]) {
      expect(AssistantWriteIntent.authorizes(request), isTrue, reason: request);
    }
  });

  test('negated requests remain read-only', () {
    for (final request in ['거래를 기록하지 마세요', 'この取引を記録しないでください', '请不要记录这笔交易']) {
      expect(AssistantWriteIntent.isReadOnly(request), isTrue, reason: request);
      expect(
        AssistantWriteIntent.authorizes(request),
        isFalse,
        reason: request,
      );
    }
  });

  test('date replies can be handled locally in every app locale', () {
    for (final (accept, decline) in [
      ('Đồng ý', 'Không đồng ý'),
      ('Yes!', 'Cancel'),
      ('네.', '아니요'),
      ('はい。', 'いいえ'),
      ('同意。', '不同意'),
    ]) {
      expect(AssistantWriteIntent.acceptsDate(accept), isTrue, reason: accept);
      expect(AssistantWriteIntent.declines(decline), isTrue, reason: decline);
      expect(
        AssistantWriteIntent.acceptsDate(decline),
        isFalse,
        reason: decline,
      );
    }
  });
}
