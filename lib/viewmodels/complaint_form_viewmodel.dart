import 'package:flutter/foundation.dart';

import '../core/constants/app_config.dart';
import '../core/utils/ticket_id_generator.dart';
import '../data/repositories/complaint_repository.dart';
import '../data/repositories/draft_repository.dart';
import '../data/services/image_picker_service.dart';
import '../models/complaint_draft.dart';
import '../models/complaint_submission.dart';
import '../models/photo_source.dart';
import '../models/picked_location.dart';

class ComplaintFormViewModel extends ChangeNotifier {
  ComplaintFormViewModel(
    this._repository,
    this._imagePicker,
    this._draftRepository,
    this._studentId, {
    ComplaintDraft? initialDraft,
  }) {
    if (initialDraft != null) {
      _draftId = initialDraft.id;
      _categoryId = initialDraft.categoryId;
      _building = initialDraft.building;
      _imagePaths = List.of(initialDraft.imagePaths);
      _location = initialDraft.location;
    }
  }

  final ComplaintRepository _repository;
  final ImagePickerService _imagePicker;
  final DraftRepository _draftRepository;
  final String _studentId;

  int? _draftId;
  String? _categoryId;
  String? _building;
  PickedLocation? _location;
  List<String> _imagePaths = const [];
  bool _isSubmitting = false;
  bool _isSavingDraft = false;
  String? _errorMessage;
  String? _imageError;
  SubmissionResult? _result;

  // Created once per form so a retry reuses the same id and cannot create a
  // second ticket if an earlier attempt was queued by Firestore.
  String? _ticketId;

  String? get categoryId => _categoryId;
  String? get building => _building;
  PickedLocation? get location => _location;
  List<String> get imagePaths => List.unmodifiable(_imagePaths);
  bool get isSubmitting => _isSubmitting;
  bool get isSavingDraft => _isSavingDraft;
  bool get isBusy => _isSubmitting || _isSavingDraft;
  String? get errorMessage => _errorMessage;
  String? get imageError => _imageError;
  SubmissionResult? get result => _result;

  void setCategory(String? value) {
    _categoryId = value;
    notifyListeners();
  }

  void setBuilding(String? value) {
    _building = value;
    notifyListeners();
  }

  void setLocation(PickedLocation? value) {
    _location = value;
    notifyListeners();
  }

  Future<void> addPhotos(PhotoSource source) async {
    final remaining = AppConfig.maxComplaintImages - _imagePaths.length;
    if (isBusy || remaining <= 0) return;
    _imageError = null;
    try {
      final picked = await _imagePicker.pick(source, remaining: remaining);
      _imagePaths = [..._imagePaths, ...picked];
    } on ImagePickException catch (e) {
      _imageError = e.message;
    } catch (e) {
      debugPrint('Image pick failed: $e');
      _imageError = 'Could not open your photos. Please try again.';
    }
    notifyListeners();
  }

  void removePhoto(int index) {
    if (isBusy || index < 0 || index >= _imagePaths.length) return;
    _imagePaths = [..._imagePaths]..removeAt(index);
    _imageError = null;
    notifyListeners();
  }

  /// Saves the form on this device. Returns null on success, otherwise a
  /// message to show the user.
  Future<String?> saveDraft({
    required String title,
    required String description,
    required String roomNumber,
  }) async {
    if (isBusy) return 'Please wait a moment.';

    final draft = ComplaintDraft(
      id: _draftId,
      studentId: _studentId,
      updatedAt: DateTime.now(),
      title: title.trim(),
      description: description.trim(),
      categoryId: _categoryId,
      building: _building,
      roomNumber: roomNumber.trim(),
      imagePaths: _imagePaths,
      location: _location,
    );
    if (!draft.hasContent) return 'Add some details before saving a draft.';

    _isSavingDraft = true;
    notifyListeners();
    try {
      final saved = await _draftRepository.saveDraft(draft);
      _draftId = saved.id;
      _imagePaths = List.of(saved.imagePaths);
      return null;
    } on DraftException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Saving draft failed: $e');
      return 'Could not save the draft. Please try again.';
    } finally {
      _isSavingDraft = false;
      notifyListeners();
    }
  }

  Future<void> submit({
    required String title,
    required String description,
    required String roomNumber,
  }) async {
    final categoryId = _categoryId;
    final building = _building;
    if (isBusy || categoryId == null || building == null) return;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _ticketId ??= TicketIdGenerator.generate();
      _result = await _repository.submitComplaint(
        ComplaintSubmission(
          ticketId: _ticketId!,
          title: title.trim(),
          description: description.trim(),
          categoryId: categoryId,
          building: building,
          roomNumber: roomNumber.trim(),
          imagePaths: _imagePaths,
          latitude: _location?.latitude,
          longitude: _location?.longitude,
        ),
        studentId: _studentId,
      );
      await _removeSubmittedDraft();
    } on ComplaintException catch (e) {
      _errorMessage = e.message;
    } catch (e) {
      debugPrint('Submit failed: $e');
      _errorMessage = 'Something went wrong. Please try again.';
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<void> _removeSubmittedDraft() async {
    final id = _draftId;
    if (id == null) return;
    try {
      await _draftRepository.deleteDraft(id, studentId: _studentId);
      _draftId = null;
    } catch (e) {
      // The complaint is already sent; a leftover draft is harmless.
      debugPrint('Could not remove submitted draft: $e');
    }
  }
}
