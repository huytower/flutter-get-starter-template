import 'assistant_operation.dart';

/// Classifies the user's own words as a possible authorization. The model
/// still has to resolve an explicit record intent and a single transaction.
abstract final class AssistantWriteIntent {
  static bool isReadOnly(String text) =>
      _negative.hasMatch(text) ||
      (_lookup.hasMatch(text) && !_conditionalWrite.hasMatch(text));

  static bool authorizes(String text) =>
      !isReadOnly(text) &&
      (_record.hasMatch(text) ||
          _conditionalWrite.hasMatch(text) ||
          AssistantOperation.prefix(text) != null);

  static bool acceptsDate(String text) => _acceptDate.hasMatch(text.trim());

  static bool declines(String text) => _decline.hasMatch(text.trim());

  static final _negative = RegExp(
    r"\b(?:don['’]t|never|do not)\b|đừng ghi|không (?:được |cần )?ghi|chưa ghi vội"
    r'|đừng chuyển|không (?:được |cần )?chuyển|chưa chuyển'
    r'|(?:기록|저장|등록)\s*(?:하지\s*마|안\s*해도)|(?:기록|저장|등록)\s*말고'
    r'|(?:記録|記帳|登録)(?:は)?(?:しないで|しなくて|せず)'
    r'|(?:不要|别|別|不用|无需|無需|不必|先不)[^。！？!?]{0,12}(?:记|記|录|錄|存)',
    caseSensitive: false,
  );

  static final _lookup = RegExp(
    r'^\s*(?:(?:hãy |giúp mình |giúp tôi |please )?)'
    r'(?:kiểm tra|kiếm|xem|tìm|check\b|search\b|find\b|did i\b|is there\b|show me\b|look up\b)'
    r'|đã (?:ghi|lưu)[^.!?]{0,70}chưa\b|có (?:ghi|lưu)[^.!?]{0,70}không\b'
    r'|(?:기록|저장|등록)\s*(?:했는지|됐는지|되어 있는지|되었나요|했나요|됐나요|됐나|했나)'
    r'|(?:확인|조회|검색)(?:해|하|할|을|\s|[?:：])'
    r'|(?:記録|記帳|登録)(?:したか|しましたか|したことがあるか|していますか|されているか|されていますか|済みか|済みですか)'
    r'|(?:確認|照会|検索)(?:して|する|できますか|[:：])'
    r'|查(?:询|詢|一下|一查|看|找)|核[对對]'
    r'|(?:是否|有没有|有沒有)[^。！？!?]{0,12}(?:记|記|录|錄)'
    r'|(?:记|記|录|錄)(?:过了?|過了?|了)(?:吗|嗎|没|沒)',
    caseSensitive: false,
  );

  static final _conditionalWrite = RegExp(
    r'nếu chưa[^.!?]{0,80}(?:thì ghi|thì lưu|hãy ghi|hãy lưu)'
    r'|\bif (?:missing|not|there is no)[^.!?]{0,80}(?:record|save|add|log)\b'
    r'|없으면[^.!?。！？]{0,35}(?:기록|저장|등록)(?:해|하세)'
    r'|(?:なければ|なかったら|未記録なら)[^.!?。！？]{0,35}(?:記録|記帳|登録)して'
    r'|(?:如果|若)(?:还|還)?(?:没有|沒有|没|沒|未)[^。！？!?]{0,30}(?:就|请|請)(?:帮我|幫我)?(?:记|記|录|錄)',
    caseSensitive: false,
  );

  static final _record = RegExp(
    r'^\s*(?:nhận|chuyển(?: tiền)?|điều chuyển|transfer)\s+(?=\d)|'
    r'(?:^|[^\p{L}])(?:ghi|lưu|tạo|thêm|chi tiêu|chi|thu nhập|thu|record|log|save|add|create)(?=$|[^\p{L}])'
    r'|(?:기록|저장|등록)(?:해|하세|\s*[:：])'
    r'|(?:記録|記帳|登録)(?:して|してください|[:：])'
    r'|(?:帮我|幫我|请|請)(?:记|記|录入|錄入|添加)'
    r'|^\s*(?:(?:记录|記錄|记账|記帳|录入|錄入)(?=[:：\s\d]|一[笔筆]|[这這]一?[笔筆]|以下)|记一笔|記一筆|记下|記下)',
    unicode: true,
    caseSensitive: false,
  );

  static final _acceptDate = RegExp(
    r'^(?:đồng ý|được|ok(?:ay)?|yes|chấp nhận|네|예|동의(?:해요|합니다)?|좋아요'
    r'|はい|同意(?:します)?|大丈夫です|お願いします|可以|好的|好|用这个日期|用這個日期)[.!。！\s]*$',
    caseSensitive: false,
  );

  static final _decline = RegExp(
    r'^(?:không|hủy|huỷ|cancel|no|không đồng ý|아니요|아니오|취소(?:해 주세요)?'
    r'|いいえ|キャンセル(?:してください)?|不|不行|不同意|取消)[.!。！\s]*$',
    caseSensitive: false,
  );
}
