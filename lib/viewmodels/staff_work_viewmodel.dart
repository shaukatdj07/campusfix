import 'package:flutter/foundation.dart';

import '../core/constants/app_config.dart';
import '../data/repositories/complaint_repository.dart';
import '../data/repositories/staff_work_repository.dart';
import '../data/services/image_picker_service.dart';
import '../models/complaint.dart';
import '../models/complaint_status.dart';
import '../models/complaint_workflow.dart';
import '../models/photo_source.dart';
import '../models/work_update.dart';

/// Department staff actions on one complaint. Action methods return null on
/// success or a message to show.
class StaffWorkViewModel extends ChangeNotifier {
  StaffWorkViewModel(this._repository, this._imagePicker, this._staffId);

  static const String _notAllowed =
      'This action is not available for the current status.';

  final StaffWorkRepository _repository;
  final ImagePickerService _imagePicker;
  final String _staffId;

  List<String> _photos = const [];
  bool _isBusy = false;
  String? _photoError;

  List<String> get photos => List.unmodifiable(_photos);
  bool get isBusy => _isBusy;
  String? get photoError => _photoError;

  Future<void> addPhotos(PhotoSource source) async {
    final remaining = AppConfig.maxResolutionImages - _photos.length;
    if (_isBusy || remaining <= 0) return;
    _photoError = null;
    try {
      final picked = await _imagePicker.pick(source, remaining: remaining);
      _photos = [..._photos, ...picked];
    } on ImagePickException catch (e) {
      _photoError = e.message;
    } catch (e) {
      debugPrint('Image pick failed: $e');
      _photoError = 'Could not open your photos. Please try again.';
    }
    notifyListeners();
  }

  void removePhoto(int index) {
    if (_isBusy || index < 0 || index >= _photos.length) return;
    _photos = [..._photos]..removeAt(index);
    _photoError = null;
    notifyListeners();
  }

  Future<String?> accept(Complaint c) {
    if (!ComplaintWorkflow.canAccept(c.status)) {
      return Future.value(_notAllowed);
    }
    return _apply(WorkUpdate(
      complaintId: c.id,
      expectedStatus: c.status,
      newStatus: ComplaintStatus.inProgress,
      remarks: 'Work accepted.',
    ));
  }

  Future<String?> addNote(Complaint c, String note) {
    if (!ComplaintWorkflow.canAddNote(c.status)) {
      return Future.value(_notAllowed);
    }
    return _apply(WorkUpdate(
      complaintId: c.id,
      expectedStatus: c.status,
      newStatus: c.status,
      remarks: note.trim(),
    ));
  }

  Future<String?> resolve(Complaint c, String note) async {
    if (!ComplaintWorkflow.canResolve(c.status)) return _notAllowed;
    final trimmed = note.trim();
    final error = await _apply(WorkUpdate(
      complaintId: c.id,
      expectedStatus: c.status,
      newStatus: ComplaintStatus.resolved,
      remarks: trimmed.isEmpty ? 'Work completed.' : 'Work completed: $trimmed',
      resolutionImagePaths: _photos,
    ));
    if (error == null) {
      _photos = const [];
      notifyListeners();
    }
    return error;
  }

  Future<String?> _apply(WorkUpdate update) async {
    if (_isBusy) return 'Please wait a moment.';
    _isBusy = true;
    notifyListeners();
    try {
      await _repository.applyUpdate(update, staffId: _staffId);
      return null;
    } on ComplaintException catch (e) {
      return e.message;
    } catch (e) {
      debugPrint('Staff update failed: $e');
      return 'Could not save the change. Please try again.';
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
