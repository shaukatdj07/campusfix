import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/constants/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'data/local/local_database.dart';
import 'data/repositories/admin_complaint_repository.dart';
import 'data/repositories/analytics_repository.dart';
import 'data/repositories/auth_repository.dart';
import 'data/repositories/complaint_deletion_repository.dart';
import 'data/repositories/category_admin_repository.dart';
import 'data/repositories/complaint_repository.dart';
import 'data/repositories/firebase_admin_complaint_repository.dart';
import 'data/repositories/feedback_repository.dart';
import 'data/repositories/firebase_analytics_repository.dart';
import 'data/repositories/firebase_auth_repository.dart';
import 'data/repositories/firebase_complaint_deletion_repository.dart';
import 'data/repositories/firebase_category_admin_repository.dart';
import 'data/repositories/firebase_feedback_repository.dart';
import 'data/repositories/firebase_complaint_repository.dart';
import 'data/repositories/firebase_reference_data_repository.dart';
import 'data/local/geocode_cache.dart';
import 'data/repositories/draft_repository.dart';
import 'data/repositories/geocoding_repository.dart';
import 'data/repositories/nominatim_geocoding_repository.dart';
import 'data/repositories/firebase_staff_repository.dart';
import 'data/repositories/firebase_staff_work_repository.dart';
import 'data/repositories/reference_data_repository.dart';
import 'data/repositories/sqlite_draft_repository.dart';
import 'data/repositories/staff_repository.dart';
import 'data/repositories/staff_work_repository.dart';
import 'data/services/firebase_notification_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/image_picker_service.dart';
import 'viewmodels/auth_viewmodel.dart';
import 'viewmodels/drafts_viewmodel.dart';
import 'viewmodels/reference_data_viewmodel.dart';
import 'viewmodels/splash_viewmodel.dart';
import 'views/auth/forgot_password_view.dart';
import 'views/auth/signup_view.dart';
import 'views/student/complaint_form_view.dart';
import 'views/splash/splash_view.dart';

class CampusFixApp extends StatelessWidget {
  const CampusFixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<LocalDatabase>(create: (_) => LocalDatabase()),
        ChangeNotifierProvider<SplashViewModel>(
          create: (ctx) =>
          SplashViewModel(ctx.read<LocalDatabase>())..initialize(),
          lazy: false,
        ),
        Provider<AuthRepository>(create: (_) => FirebaseAuthRepository()),
        Provider<NotificationService>(
          create: (ctx) => FirebaseNotificationService(
            localDatabase: ctx.read<LocalDatabase>(),
          ),
        ),
        ChangeNotifierProvider<AuthViewModel>(
          create: (ctx) => AuthViewModel(
            ctx.read<AuthRepository>(),
            ctx.read<NotificationService>(),
          ),
        ),
        Provider<ReferenceDataRepository>(
          create: (_) => FirebaseReferenceDataRepository(),
        ),
        ChangeNotifierProvider<ReferenceDataViewModel>(
          create: (ctx) =>
              ReferenceDataViewModel(ctx.read<ReferenceDataRepository>()),
        ),
        Provider<ImagePickerService>(create: (_) => ImagePickerService()),
        Provider<GeocodingRepository>(
          create: (ctx) => NominatimGeocodingRepository(
            cache: GeocodeCache(ctx.read<LocalDatabase>()),
          ),
        ),
        Provider<DraftRepository>(
          create: (ctx) => SqliteDraftRepository(ctx.read<LocalDatabase>()),
        ),
        ChangeNotifierProvider<DraftsViewModel>(
          create: (ctx) => DraftsViewModel(ctx.read<DraftRepository>()),
        ),
        Provider<CategoryAdminRepository>(
          create: (_) => FirebaseCategoryAdminRepository(),
        ),
        Provider<StaffRepository>(create: (_) => FirebaseStaffRepository()),
        Provider<FeedbackRepository>(
          create: (_) => FirebaseFeedbackRepository(),
        ),
        Provider<StaffWorkRepository>(
          create: (_) => FirebaseStaffWorkRepository(),
        ),
        Provider<ComplaintDeletionRepository>(
          create: (_) => FirebaseComplaintDeletionRepository(),
        ),
        Provider<AnalyticsRepository>(
          create: (_) => FirebaseAnalyticsRepository(),
        ),
        Provider<AdminComplaintRepository>(
          create: (_) => FirebaseAdminComplaintRepository(),
        ),
        Provider<ComplaintRepository>(
          create: (_) => FirebaseComplaintRepository(),
        ),
      ],
      child: MaterialApp(
        title: 'CampusFix',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (context, child) {
          final media = MediaQuery.of(context);
          return MediaQuery(
            data: media.copyWith(
              textScaler: media.textScaler
                  .clamp(minScaleFactor: 0.9, maxScaleFactor: 1.3),
            ),
            child: child!,
          );
        },
        initialRoute: AppRoutes.splash,
        routes: {
          AppRoutes.splash: (_) => const SplashView(),
          AppRoutes.signUp: (_) => const SignUpView(),
          AppRoutes.forgotPassword: (_) => const ForgotPasswordView(),
          AppRoutes.submitComplaint: (_) => const ComplaintFormView(),
        },
      ),
    );
  }
}