part of 'assistant_conversation.dart';

extension AssistantConversationSubmission on AssistantConversation {
  // Suggestions are local and optional. Sending always reloads the book.
  Future<void> _prepareDraft() async {
    final current = _scope();
    final initial = draftCatalog;
    try {
      final book = (await _loadCatalog()).tryGetSuccess();
      if (book == null || !current() || !identical(initial, draftCatalog))
        return;
      _publishDraftCatalog(book);
    } on Exception {
      // The regular send flow reports catalog failures and offers retry.
    }
  }

  /// Keeps the submitted draft in the editor if the task stops or the book changes.
  Future<bool> submitDraft(
    String text,
    String language, {
    CcAiImage? image,
  }) async {
    if (hasBusy || _hasDisposed) return false;
    final current = _scope();
    final stop = Completer<bool>();
    _draftStop = stop;
    try {
      return await Future.any([
        send(text, language, image: image).then((_) => current()),
        stop.future,
      ]);
    } finally {
      if (identical(_draftStop, stop)) _draftStop = null;
    }
  }

  void stop() {
    if (!canStop) return;
    _invalidateDraft();
    _clearRequest();
    _retryInterpret = null;
    _say(PrjLocaleKeys.assistant_cancelled);
    _stage(null);
  }

  void _invalidateDraft() {
    _generation++;
    _draftStop?.complete(false);
    _draftStop = null;
  }
}
