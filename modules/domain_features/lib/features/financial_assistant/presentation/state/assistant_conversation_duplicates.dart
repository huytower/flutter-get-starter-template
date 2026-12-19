part of 'assistant_conversation.dart';

extension AssistantConversationDuplicates on AssistantConversation {
  Future<void> continueRecording() async {
    if (!canContinue || hasBusy || !_hasDuplicate) return;
    final approved = List<TransactionEntity>.of(_duplicateMatches);
    canContinue = false;
    _hasDuplicate = false;
    _duplicateMatches = [];
    messages.removeWhere((message) => message.hasDuplicate);
    await _run(
      PrjLocaleKeys.assistant_checking,
      (current) => this._check(current, approvedDuplicates: approved),
    );
  }

  void cancelDuplicate() {
    if (!_hasDuplicate || hasBusy) return;
    _clearRequest();
    _retryInterpret = null;
    _stage(null);
  }
}
