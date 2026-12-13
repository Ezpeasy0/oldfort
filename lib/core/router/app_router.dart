import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/admin/presentation/admin_article_edit_page.dart';
import '../../features/admin/presentation/admin_articles_page.dart';
import '../../features/admin/presentation/admin_rooms_page.dart';
import '../../features/admin/presentation/admin_users_page.dart';
import '../../features/admin/presentation/support_inbox_page.dart';
import '../../features/articles/presentation/article_detail_page.dart';
import '../../features/articles/presentation/articles_page.dart';
import '../../features/auth/presentation/login_page.dart';
import '../../features/auth/presentation/otp_page.dart';
import '../../features/auth/presentation/pdpa_page.dart';
import '../../features/auth/presentation/register_info_page.dart';
import '../../features/auth/presentation/splash_page.dart';
import '../../features/chat/presentation/chat_hub_page.dart';
import '../../features/chat/presentation/chat_room_page.dart';
import '../../features/chat/presentation/group_settings_page.dart';
import '../../features/chat/presentation/private_chats_page.dart';
import '../../features/friends/presentation/friends_page.dart';
import '../../features/memoryandhearingtest/presentation/memory_and_hearing_test_page.dart';
import '../../features/friends/presentation/user_profile_page.dart';
import '../../features/healthassessment/presentation/health_assessment_page.dart';
import '../../features/home/presentation/home_page.dart';
import '../../features/reminders/data/reminder_repository.dart';
import '../../features/reminders/presentation/reminder_hub_page.dart';
import '../../features/reminders/presentation/reminder_list_page.dart';
import '../../features/reminders/presentation/water_reminder_page.dart';
import '../../features/settings/presentation/change_phone_page.dart';
import '../../features/settings/presentation/display_settings_page.dart';
import '../../features/settings/presentation/profile_page.dart';
import '../../features/settings/presentation/settings_page.dart';
import '../../features/support/presentation/support_start_page.dart';
import '../session/session_controller.dart';

class AppRoutes {
  AppRoutes._();

  static const splash = '/splash';
  static const login = '/login';
  static const otp = '/otp';
  static const registerInfo = '/register-info';
  static const pdpa = '/pdpa';
  static const home = '/home';
  static const settings = '/settings';
  static const profile = '/settings/profile';
  static const changePhone = '/settings/profile/phone';
  static const display = '/settings/display';
  static const friends = '/friends';
  static const memoryAndHearingTest = '/memory-and-hearing-test';
  static const userProfile = '/user/:uid';
  static const reminders = '/reminders';
  static const medicationReminder = '/reminders/medication';
  static const waterReminder = '/reminders/water';
  static const exerciseReminder = '/reminders/exercise';
  static const healthAssessment = '/health-assessment';
  static const chat = '/chat';
  static const communityRooms = '/chat/community';
  static const privateChats = '/chat/private';
  static const createGroup = '/chat/private/new-group';
  static const chatRoom = '/chat/room/:chatId';
  static const groupSettings = '/chat/room/:chatId/settings';
  static const support = '/support';
  static const adminSupport = '/admin/support';
  static const adminUsers = '/admin/users';
  static const adminUserDetail = '/admin/users/:uid';
  static const adminRooms = '/admin/rooms';
  static const articles = '/articles';
  static const article = '/articles/:articleId';
  static const adminArticles = '/admin/articles';
  static const adminArticleNew = '/admin/articles/new';
  static const adminArticleEdit = '/admin/articles/:articleId';

  static String userProfilePath(String uid) => '/user/$uid';
  static String chatRoomPath(String chatId) => '/chat/room/$chatId';
  static String groupSettingsPath(String chatId) =>
      '/chat/room/$chatId/settings';
  static String adminUserDetailPath(String uid) => '/admin/users/$uid';
  static String articlePath(String id) => '/articles/$id';
  static String adminArticleEditPath(String id) => '/admin/articles/$id';
}

class OtpArgs {
  const OtpArgs({
    required this.phoneNumber,
    required this.verificationId,
    this.resendToken,
  });

  final String phoneNumber;
  final String verificationId;
  final int? resendToken;
}

class RegisterDraft {
  const RegisterDraft({
    required this.firstName,
    required this.lastName,
    required this.nickname,
  });

  final String firstName;
  final String lastName;
  final String nickname;
}

const _authFlow = {AppRoutes.login, AppRoutes.otp};
const _onboarding = {AppRoutes.registerInfo, AppRoutes.pdpa};

final routerProvider = Provider<GoRouter>((ref) {
  final session = ref.watch(sessionProvider);

  final router = GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: session,
    redirect: (context, state) {
      final location = state.matchedLocation;
      return switch (session.status) {
        SessionStatus.loading || SessionStatus.error =>
          location == AppRoutes.splash ? null : AppRoutes.splash,
        SessionStatus.signedOut =>
          _authFlow.contains(location) ? null : AppRoutes.login,
        SessionStatus.needsProfile =>
          _onboarding.contains(location) ? null : AppRoutes.registerInfo,
        SessionStatus.ready =>
          (location == AppRoutes.splash ||
                  _authFlow.contains(location) ||
                  _onboarding.contains(location))
              ? AppRoutes.home
              : null,
      };
    },
    routes: [
      GoRoute(
        path: AppRoutes.splash,
        builder: (context, state) => const SplashPage(),
      ),
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.otp,
        builder: (context, state) {
          final args = state.extra as OtpArgs?;
          if (args == null) return const LoginPage();
          return OtpPage(args: args);
        },
      ),
      GoRoute(
        path: AppRoutes.registerInfo,
        builder: (context, state) => const RegisterInfoPage(),
      ),
      GoRoute(
        path: AppRoutes.pdpa,
        builder: (context, state) {
          final draft = state.extra as RegisterDraft?;
          if (draft == null) return const RegisterInfoPage();
          return PdpaPage(draft: draft);
        },
      ),
      GoRoute(
        path: AppRoutes.home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: AppRoutes.settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.profile,
        builder: (context, state) => const ProfilePage(),
      ),
      GoRoute(
        path: AppRoutes.changePhone,
        builder: (context, state) => const ChangePhonePage(),
      ),
      GoRoute(
        path: AppRoutes.display,
        builder: (context, state) => const DisplaySettingsPage(),
      ),
      GoRoute(
        path: AppRoutes.friends,
        builder: (context, state) => const FriendsPage(),
      ),
      GoRoute(
        path: AppRoutes.memoryAndHearingTest,
        builder: (context, state) => const MemoryAndHearingTestPage(),
      ),
      GoRoute(
        path: AppRoutes.userProfile,
        builder: (context, state) =>
            UserProfilePage(uid: state.pathParameters['uid']!),
      ),
      GoRoute(
        path: AppRoutes.reminders,
        builder: (context, state) => const ReminderHubPage(),
      ),
      GoRoute(
        path: AppRoutes.medicationReminder,
        builder: (context, state) =>
            const ReminderListPage(kind: ReminderKind.medication),
      ),
      GoRoute(
        path: AppRoutes.waterReminder,
        builder: (context, state) => const WaterReminderPage(),
      ),
      GoRoute(
        path: AppRoutes.exerciseReminder,
        builder: (context, state) =>
            const ReminderListPage(kind: ReminderKind.exercise),
      ),
      GoRoute(
        path: AppRoutes.healthAssessment,
        builder: (context, state) => const HealthAssessmentPage(),
      ),
      GoRoute(
        path: AppRoutes.chat,
        builder: (context, state) => const ChatHubPage(),
      ),
      GoRoute(
        path: AppRoutes.communityRooms,
        builder: (context, state) => const CommunityRoomsPage(),
      ),
      GoRoute(
        path: AppRoutes.privateChats,
        builder: (context, state) => const PrivateChatsPage(),
      ),
      GoRoute(
        path: AppRoutes.createGroup,
        builder: (context, state) => const CreateGroupPage(),
      ),
      GoRoute(
        path: AppRoutes.chatRoom,
        builder: (context, state) =>
            ChatRoomPage(chatId: state.pathParameters['chatId']!),
      ),
      GoRoute(
        path: AppRoutes.groupSettings,
        builder: (context, state) =>
            GroupSettingsPage(chatId: state.pathParameters['chatId']!),
      ),
      GoRoute(
        path: AppRoutes.support,
        builder: (context, state) => const SupportStartPage(),
      ),
      GoRoute(
        path: AppRoutes.adminSupport,
        builder: (context, state) => const SupportInboxPage(),
      ),
      GoRoute(
        path: AppRoutes.adminUsers,
        builder: (context, state) => const AdminUsersPage(),
      ),
      GoRoute(
        path: AppRoutes.adminUserDetail,
        builder: (context, state) =>
            AdminUserDetailPage(uid: state.pathParameters['uid']!),
      ),
      GoRoute(
        path: AppRoutes.adminRooms,
        builder: (context, state) => const AdminRoomsPage(),
      ),
      GoRoute(
        path: AppRoutes.articles,
        builder: (context, state) => const ArticlesPage(),
      ),
      GoRoute(
        path: AppRoutes.article,
        builder: (context, state) =>
            ArticleDetailPage(articleId: state.pathParameters['articleId']!),
      ),
      GoRoute(
        path: AppRoutes.adminArticles,
        builder: (context, state) => const AdminArticlesPage(),
      ),
      GoRoute(
        path: AppRoutes.adminArticleNew,
        builder: (context, state) => const AdminArticleEditPage(),
      ),
      GoRoute(
        path: AppRoutes.adminArticleEdit,
        builder: (context, state) =>
            AdminArticleEditPage(articleId: state.pathParameters['articleId']!),
      ),
    ],
  );

  ref.onDispose(router.dispose);
  return router;
});
