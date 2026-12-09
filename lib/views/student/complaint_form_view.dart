import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/app_config.dart';
import '../../core/theme/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/app_button.dart';
import '../../core/widgets/app_dialog.dart';
import '../../core/widgets/app_dropdown_field.dart';
import '../../core/widgets/app_text_field.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_banner.dart';
import '../../core/widgets/error_state.dart';
import '../../core/widgets/fade_slide_in.dart';
import '../../core/widgets/form_section.dart';
import '../../core/widgets/image_upload_field.dart';
import '../../core/widgets/loading_indicator.dart';
import '../../core/widgets/location_field.dart';
import '../../data/repositories/complaint_repository.dart';
import '../../data/repositories/draft_repository.dart';
import '../../data/services/image_picker_service.dart';
import '../../models/complaint_draft.dart';
import '../../models/picked_location.dart';
import '../../viewmodels/auth_viewmodel.dart';
import '../../viewmodels/complaint_form_viewmodel.dart';
import '../../viewmodels/reference_data_viewmodel.dart';
import 'location_picker_view.dart';

class ComplaintFormView extends StatelessWidget {
  const ComplaintFormView({super.key, this.draft});

  final ComplaintDraft? draft;

  @override
  Widget build(BuildContext context) {
    final studentId = context.read<AuthViewModel>().user!.userId;
    return ChangeNotifierProvider<ComplaintFormViewModel>(
      create: (ctx) => ComplaintFormViewModel(
        ctx.read<ComplaintRepository>(),
        ctx.read<ImagePickerService>(),
        ctx.read<DraftRepository>(),
        studentId,
        initialDraft: draft,
      ),
      child: _FormScaffold(draft: draft),
    );
  }
}

enum _ExitChoice { save, discard, keepEditing }

class _FormScaffold extends StatefulWidget {
  const _FormScaffold({this.draft});

  final ComplaintDraft? draft;

  @override
  State<_FormScaffold> createState() => _FormScaffoldState();
}

class _FormScaffoldState extends State<_FormScaffold> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title;
  late final TextEditingController _description;
  late final TextEditingController _room;

  /// Form content at the last save (or at the start). Used to detect
  /// unsaved changes when the user leaves.
  late String _savedSignature;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(text: widget.draft?.title);
    _description = TextEditingController(text: widget.draft?.description);
    _room = TextEditingController(text: widget.draft?.roomNumber);
    _savedSignature = _signature(context.read<ComplaintFormViewModel>());

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ref = context.read<ReferenceDataViewModel>();
      if (ref.status == ReferenceDataStatus.idle ||
          ref.status == ReferenceDataStatus.error) {
        ref.load();
      }
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _room.dispose();
    super.dispose();
  }

  String _signature(ComplaintFormViewModel vm) => [
        _title.text.trim(),
        _description.text.trim(),
        _room.text.trim(),
        vm.categoryId,
        vm.building,
        vm.imagePaths.join(','),
        vm.location?.latitude,
        vm.location?.longitude,
      ].join('\u0001');

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    await context.read<ComplaintFormViewModel>().submit(
          title: _title.text,
          description: _description.text,
          roomNumber: _room.text,
        );
  }

  /// Returns true when the draft was saved.
  Future<bool> _saveDraft() async {
    FocusScope.of(context).unfocus();
    final vm = context.read<ComplaintFormViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final error = await vm.saveDraft(
      title: _title.text,
      description: _description.text,
      roomNumber: _room.text,
    );
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(error ?? 'Draft saved on this device.'),
      ));
    if (error == null && mounted) {
      setState(() => _savedSignature = _signature(vm));
    }
    return error == null;
  }

  Future<void> _pickLocation() async {
    final vm = context.read<ComplaintFormViewModel>();
    final picked = await Navigator.of(context).push<PickedLocation>(
      MaterialPageRoute(
        builder: (_) => LocationPickerView(initial: vm.location),
      ),
    );
    if (picked != null) vm.setLocation(picked);
  }

  Future<void> _handleBack(bool didPop) async {
    if (didPop) return;
    final vm = context.read<ComplaintFormViewModel>();
    final navigator = Navigator.of(context);
    if (vm.isBusy) return;

    if (_signature(vm) == _savedSignature) {
      navigator.pop();
      return;
    }

    final choice = await showAppDialog<_ExitChoice>(
      context: context,
      title: 'Leave this form?',
      message: 'You have changes that are not saved.',
      actions: const [
        AppDialogAction(label: 'Keep editing', value: _ExitChoice.keepEditing),
        AppDialogAction(label: 'Discard changes', value: _ExitChoice.discard),
        AppDialogAction(
            label: 'Save draft', value: _ExitChoice.save, isPrimary: true),
      ],
    );
    if (!mounted) return;

    if (choice == _ExitChoice.discard) {
      navigator.pop();
    } else if (choice == _ExitChoice.save) {
      if (await _saveDraft()) navigator.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ComplaintFormViewModel>();
    final ref = context.watch<ReferenceDataViewModel>();

    final Widget body;
    if (vm.result != null) {
      body = _SuccessView(
        ticketId: vm.result!.ticketId,
        queuedOffline: vm.result!.queuedOffline,
      );
    } else if (ref.status == ReferenceDataStatus.idle ||
        ref.status == ReferenceDataStatus.loading) {
      body = const LoadingIndicator();
    } else if (ref.status == ReferenceDataStatus.error) {
      body = ErrorState(
        message: ref.errorMessage ?? 'Something went wrong.',
        onRetry: ref.load,
      );
    } else if (ref.categories.isEmpty || ref.buildings.isEmpty) {
      body = const EmptyState(
        icon: Icons.settings_outlined,
        title: 'Complaints are not available yet',
        message:
            'Categories or buildings have not been set up. Ask an administrator.',
      );
    } else {
      body = _buildForm(context, vm, ref);
    }

    return PopScope(
      canPop: vm.result != null,
      onPopInvokedWithResult: (didPop, _) => _handleBack(didPop),
      child: Scaffold(
        appBar: AppBar(
          title:
              Text(vm.result != null ? 'Complaint submitted' : 'New complaint'),
        ),
        body: SafeArea(child: body),
      ),
    );
  }

  Widget _buildForm(
    BuildContext context,
    ComplaintFormViewModel vm,
    ReferenceDataViewModel ref,
  ) {
    final busy = vm.isBusy;

    // A draft may point at a category or building that no longer exists.
    final categoryValue =
        ref.categories.any((c) => c.id == vm.categoryId) ? vm.categoryId : null;
    final buildingValue =
        ref.buildings.any((b) => b.name == vm.building) ? vm.building : null;

    return SingleChildScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: ResponsiveCenter(
        maxWidth: 560,
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Report an issue',
                  style: Theme.of(context).textTheme.headlineMedium),
              const SizedBox(height: 4),
              Text('Tell us what is wrong and where, and we will route it.',
                  style: Theme.of(context).textTheme.bodyMedium),
              const SizedBox(height: 20),
              AnimatedSize(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                alignment: Alignment.topCenter,
                child: vm.errorMessage == null
                    ? const SizedBox(width: double.infinity)
                    : Padding(
                        padding: const EdgeInsets.only(bottom: 16),
                        child: ErrorBanner(message: vm.errorMessage!),
                      ),
              ),
              FadeSlideIn(
                child: FormSection(
                  icon: Icons.report_problem_outlined,
                  title: 'The issue',
                  children: [
                    AppDropdownField<String>(
                      label: 'Category',
                      value: categoryValue,
                      enabled: !busy,
                      items: [
                        for (final c in ref.categories)
                          DropdownMenuItem(
                            value: c.id,
                            child:
                                Text(c.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: vm.setCategory,
                      validator: (v) => Validators.selection(v, 'category'),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Title',
                      controller: _title,
                      textInputAction: TextInputAction.next,
                      validator: Validators.complaintTitle,
                      enabled: !busy,
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Description (optional)',
                      controller: _description,
                      maxLines: 4,
                      validator: Validators.complaintDescription,
                      enabled: !busy,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 60),
                child: FormSection(
                  icon: Icons.place_outlined,
                  title: 'Where is it',
                  children: [
                    AppDropdownField<String>(
                      label: 'Building',
                      value: buildingValue,
                      enabled: !busy,
                      items: [
                        for (final b in ref.buildings)
                          DropdownMenuItem(
                            value: b.name,
                            child:
                                Text(b.name, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: vm.setBuilding,
                      validator: (v) => Validators.selection(v, 'building'),
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      label: 'Room number',
                      controller: _room,
                      textInputAction: TextInputAction.done,
                      validator: Validators.roomNumber,
                      enabled: !busy,
                    ),
                    const SizedBox(height: 20),
                    LocationField(
                      location: vm.location,
                      enabled: !busy,
                      onPick: _pickLocation,
                      onRemove: () => vm.setLocation(null),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FadeSlideIn(
                delay: const Duration(milliseconds: 120),
                child: FormSection(
                  icon: Icons.photo_camera_outlined,
                  title: 'Evidence',
                  children: [
                    ImageUploadField(
                      imagePaths: vm.imagePaths,
                      maxImages: AppConfig.maxComplaintImages,
                      enabled: !busy,
                      errorText: vm.imageError,
                      onPick: vm.addPhotos,
                      onRemove: vm.removePhoto,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              AppButton(
                label: 'Submit complaint',
                isLoading: vm.isSubmitting,
                onPressed: busy ? null : _submit,
              ),
              const SizedBox(height: 12),
              AppButton(
                label: 'Save draft',
                icon: Icons.save_outlined,
                style: AppButtonStyle.outlined,
                isLoading: vm.isSavingDraft,
                onPressed: busy ? null : _saveDraft,
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _SuccessView extends StatelessWidget {
  const _SuccessView({required this.ticketId, required this.queuedOffline});

  final String ticketId;
  final bool queuedOffline;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = queuedOffline ? AppColors.warning : AppColors.success;
    final soft = queuedOffline ? const Color(0xFFFFF3DC) : const Color(0xFFDFF5EB);

    return Center(
      child: SingleChildScrollView(
        child: ResponsiveCenter(
          maxWidth: 420,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.6, end: 1),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.elasticOut,
                  builder: (context, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Container(
                    width: 96,
                    height: 96,
                    decoration: BoxDecoration(color: soft, shape: BoxShape.circle),
                    child: Icon(
                      queuedOffline
                          ? Icons.cloud_off_rounded
                          : Icons.check_rounded,
                      size: 52,
                      color: color,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              FadeSlideIn(
                delay: const Duration(milliseconds: 150),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      queuedOffline
                          ? 'Saved on this device'
                          : 'Complaint submitted',
                      style: theme.textTheme.headlineMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      queuedOffline
                          ? 'You appear to be offline. It will be sent when your connection returns.'
                          : 'An administrator will review it soon.',
                      style: theme.textTheme.bodyMedium,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            Text('Ticket ID', style: theme.textTheme.bodySmall),
                            const SizedBox(height: 4),
                            SelectableText(ticketId,
                                style: theme.textTheme.titleLarge?.copyWith(
                                    letterSpacing: 1,
                                    color: AppColors.accent),
                                textAlign: TextAlign.center),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),
                    AppButton(
                      label: 'Back to home',
                      onPressed: () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
