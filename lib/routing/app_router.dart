import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../features/admin/presentation/admin_home_shell.dart';
import '../features/admin/presentation/admin_login_screen.dart';
import '../features/bills/presentation/bill_detail_screen.dart';
import '../features/bills/presentation/electricity_meters_screen.dart';
import '../features/documents/presentation/owner_documents_screen.dart';
import '../features/reports/presentation/owner_reports_screen.dart';
import '../features/tenancies/presentation/owner_tenancies_screen.dart';
import '../features/tenancies/presentation/tenancy_detail_screen.dart';
import '../core/providers/core_providers.dart';
import '../features/auth/presentation/forgot_password_screen.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/profile_sessions_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/deposits/presentation/deposits_screen.dart';
import '../features/expenses/presentation/owner_expenses_screen.dart';
import '../features/maintenance/presentation/maintenance_screen.dart';
import '../features/messages/presentation/messages_screen.dart';
import '../features/notifications/presentation/notifications_screen.dart';
import '../features/owner_dashboard/presentation/owner_home_shell.dart';
import '../features/owner_dashboard/presentation/owner_property_detail_screen.dart';
import '../features/payment_collection/presentation/owner_rent_collection_screen.dart';
import '../features/support/presentation/support_screen.dart';
import '../features/tenant_portal/presentation/tenant_home_shell.dart';
import '../features/tenant_portal/presentation/tenant_join_screen.dart';
import '../shared/models/domain_models.dart';

class _SplashWaitScreen extends StatelessWidget {
  const _SplashWaitScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: CircularProgressIndicator(),
      ),
    );
  }
}

final goRouterProvider = Provider<GoRouter>((ref) {
  final authState = ref.watch(authNotifierProvider);

  return GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      if (authState.isBootstrapping) return '/boot';

      final user = authState.user;
      final loc = state.matchedLocation;
      final isAuthRoute =
          loc == '/login' || loc == '/register' || loc == '/forgot-password' || loc == '/admin-login' || loc == '/boot';

      if (user == null) {
        return isAuthRoute && loc != '/boot' ? null : '/login';
      }

      if (isAuthRoute) {
        if (user.role == UserRole.superAdmin) return '/admin';
        return user.role == UserRole.owner ? '/owner' : '/tenant';
      }

      if (loc.startsWith('/admin') && user.role != UserRole.superAdmin) {
        return user.role == UserRole.owner ? '/owner' : '/tenant';
      }
      if (loc.startsWith('/owner') && user.role != UserRole.owner) {
        return user.role == UserRole.superAdmin ? '/admin' : '/tenant';
      }
      if (loc.startsWith('/tenant') && user.role != UserRole.tenant) {
        return user.role == UserRole.superAdmin ? '/admin' : '/owner';
      }

      return null;
    },
    routes: [
      GoRoute(
        path: '/boot',
        builder: (_, __) => const _SplashWaitScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (_, __) => const LoginScreen(),
      ),
      GoRoute(
        path: '/register',
        builder: (_, __) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordScreen(),
      ),
      GoRoute(
        path: '/admin-login',
        builder: (_, __) => const AdminLoginScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (_, __) => const AdminHomeShell(),
      ),
      GoRoute(
        path: '/owner',
        builder: (_, __) => const OwnerHomeShell(),
      ),
      GoRoute(
        path: '/owner/properties/:propertyId',
        builder: (_, state) => OwnerPropertyDetailScreen(
          propertyId: state.pathParameters['propertyId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/owner/expenses',
        builder: (_, __) => const OwnerExpensesScreen(),
      ),
      GoRoute(
        path: '/owner/rent-collection',
        builder: (_, __) => const OwnerRentCollectionScreen(),
      ),
      GoRoute(
        path: '/owner/tenancies',
        builder: (_, __) => const OwnerTenanciesScreen(),
      ),
      GoRoute(
        path: '/owner/documents',
        builder: (_, __) => const DocumentsVaultScreen(),
      ),
      GoRoute(
        path: '/owner/meters',
        builder: (_, __) => const ElectricityMetersScreen(),
      ),
      GoRoute(
        path: '/owner/reports',
        builder: (_, __) => const OwnerReportsScreen(),
      ),
      GoRoute(
        path: '/tenancies/:tenancyId',
        builder: (_, state) => TenancyDetailScreen(
          tenancyId: state.pathParameters['tenancyId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/bills/:billId',
        builder: (_, state) => BillDetailScreen(
          billId: state.pathParameters['billId'] ?? '',
        ),
      ),
      GoRoute(
        path: '/tenant',
        builder: (_, __) => const TenantHomeShell(),
      ),
      GoRoute(
        path: '/tenant/join',
        builder: (_, __) => const TenantJoinScreen(),
      ),
      GoRoute(
        path: '/maintenance',
        builder: (_, __) => const MaintenanceScreen(),
      ),
      GoRoute(
        path: '/messages',
        builder: (_, __) => const MessagesScreen(),
      ),
      GoRoute(
        path: '/deposits',
        builder: (_, __) => const DepositsLedgerScreen(),
      ),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/support',
        builder: (_, __) => const SupportScreen(),
      ),
      GoRoute(
        path: '/profile',
        builder: (_, __) => const ProfileSessionsScreen(),
      ),
    ],
  );
});
