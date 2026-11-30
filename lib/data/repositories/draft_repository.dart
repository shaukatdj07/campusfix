import '../../models/complaint_draft.dart';

class DraftException implements Exception {
  const DraftException(this.message);
  final String message;

  @override
  String toString() => message;
}

abstract class DraftRepository {
  /// Drafts of one student, newest first. Missing photo files are dropped.
  Future<List<ComplaintDraft>> getDrafts(String studentId);

  /// Inserts or updates a draft. Photos are copied into app storage so they
  /// survive the system clearing its temporary cache. Returns the saved draft.
  Future<ComplaintDraft> saveDraft(ComplaintDraft draft);

  /// Removes the draft and its stored photos.
  Future<void> deleteDraft(int id, {required String studentId});
}
