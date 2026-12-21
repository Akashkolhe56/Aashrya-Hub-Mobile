import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:aashrya_hub_mobile/config/app_config.dart';
import 'package:aashrya_hub_mobile/core/network/api_client.dart';
import 'package:aashrya_hub_mobile/core/preview/local_preview_store.dart';
import 'package:aashrya_hub_mobile/core/utils/formatters.dart';
import 'package:aashrya_hub_mobile/features/admin/presentation/admin_login_screen.dart';
import 'package:aashrya_hub_mobile/features/auth/presentation/login_screen.dart';
import 'package:aashrya_hub_mobile/features/auth/presentation/register_screen.dart';
import 'package:aashrya_hub_mobile/shared/models/domain_models.dart';
import 'package:aashrya_hub_mobile/shared/widgets/app_widgets.dart';
import 'package:aashrya_hub_mobile/theme/app_theme.dart';

void main() {
  test('INR paise formatter formats whole and decimal rupees accurately', () {
    expect(formatInrFromPaise(1200000), '₹12,000');
    expect(formatInrFromPaise(125050), '₹1,250.50');
    expect(formatInrFromPaise(null), '₹0');
  });

  test('PortfolioOverview and BillModel parse backend JSON payloads cleanly', () {
    final overview = PortfolioOverview.fromJson(const {
      'totalProperties': 3,
      'totalUnits': 12,
      'occupiedUnits': 9,
      'vacantUnits': 3,
      'activeTenantsCount': 9,
      'totalBilledPaise': 9000000,
      'totalCollectedPaise': 7500000,
      'totalOutstandingPaise': 1500000,
      'overdueRentPaise': 500000,
    });

    expect(overview.totalProperties, 3);
    expect(overview.activeTenants, 9);
    expect(overview.totalCollectedPaise, 7500000);

    final bill = BillModel.fromJson(const {
      'id': 'bill_1',
      'billNumber': 'AH-2026-001',
      'dueDate': '2026-05-15',
      'status': 'PARTIALLY_PAID',
      'totalAmountPaise': 1200000,
      'paidAmountPaise': 500000,
      'balancePaise': 700000,
      'unitCode': 'Flat 201',
    });
    expect(bill.outstandingAmountPaise, 700000);
    expect(bill.unitNumber, 'Flat 201');
    expect(bill.status, 'PARTIALLY_PAID');
  });

  test('Expense, Maintenance, Messaging, GatewayAccount, and Deposit models parse backend JSON cleanly', () {
    final expense = ExpenseModel.fromJson(const {
      'id': 'exp_1',
      'categoryId': 'cat_repairs',
      'amountPaise': 250000,
      'expenseDate': '2026-06-05',
      'paymentMethod': 'UPI',
      'description': 'Water pump repair',
      'propertyName': 'Ganga Residency',
    });
    expect(expense.amountPaise, 250000);
    expect(expense.propertyName, 'Ganga Residency');

    final ticket = MaintenanceModel.fromJson(const {
      'id': 'mnt_1',
      'title': 'Leaking pipe',
      'category': 'PLUMBING',
      'priority': 'HIGH',
      'description': 'Bathroom sink pipe leaking',
      'status': 'IN_PROGRESS',
      'createdAt': '2026-06-01T10:00:00Z',
      'comments': [
        {
          'id': 'c1',
          'authorRole': 'OWNER',
          'message': 'Plumber assigned for tomorrow morning',
          'createdAt': '2026-06-01T11:00:00Z',
        }
      ],
    });
    expect(ticket.comments.length, 1);
    expect(ticket.status, 'IN_PROGRESS');

    final conv = ConversationModel.fromJson(const {
      'id': 'conv_1',
      'tenancyId': 'ten_1',
      'subject': 'May Bill Query',
      'unreadCount': 2,
    });
    expect(conv.unreadCount, 2);

    final gw = GatewayAccountModel.fromJson(const {
      'id': 'gw_1',
      'provider': 'CASHFREE',
      'accountHolderName': 'Aarav Sharma',
      'onboardingStatus': 'APPROVED',
      'settlementStatus': 'ACTIVE',
      'isGatewayVerified': true,
      'bankAccountLast4': '9012',
      'bankIfsc': 'HDFC0000104',
    });
    expect(gw.isGatewayVerified, isTrue);
    expect(gw.bankAccountLast4, '9012');

    final dep = DepositModel.fromJson(const {
      'id': 'dep_1',
      'expectedAmountPaise': 2400000,
      'heldAmountPaise': 2400000,
      'deductedAmountPaise': 200000,
      'refundedAmountPaise': 0,
      'status': 'HELD',
    });
    expect(dep.availableHeldPaise, 2200000);

    final doc = DocumentModel.fromJson(const {
      'id': 'doc_1',
      'category': 'TENANT_KYC',
      'originalFilename': 'aadhaar_front.pdf',
      'mimeType': 'application/pdf',
      'sizeBytes': 45012,
      'isSensitive': 1,
      'createdAt': '2026-06-05T10:00:00Z',
    });
    expect(doc.fileName, 'aadhaar_front.pdf');
    expect(doc.isSensitive, isTrue);

    final ntf = NotificationModel.fromJson(const {
      'id': 'ntf_1',
      'title': 'Rent Bill Published',
      'body': 'Bill ASH-202606 is due on 15 Jun 2026.',
      'isRead': 0,
      'createdAt': '2026-06-10T09:00:00Z',
    });
    expect(ntf.isRead, isFalse);

    final sess = SessionModel.fromJson(const {
      'id': 'sess_1',
      'devicePlatform': 'ANDROID',
      'isCurrent': true,
      'createdAt': '2026-06-01T00:00:00Z',
      'expiresAt': '2026-07-01T00:00:00Z',
    });
    expect(sess.isCurrent, isTrue);

    final billDetail = BillDetailModel.fromJson(const {
      'id': 'bill_1',
      'billNumber': 'ASH-202606-ABC',
      'dueDate': '2026-06-15',
      'status': 'PUBLISHED',
      'billingPeriodStart': '2026-05-15',
      'billingPeriodEnd': '2026-06-14',
      'subtotalPaise': 900000,
      'taxPaise': 0,
      'discountPaise': 0,
      'previousOutstandingPaise': 0,
      'totalAmountPaise': 900000,
      'paidAmountPaise': 0,
      'balancePaise': 900000,
      'items': [
        {
          'id': 'bi_1',
          'itemType': 'BASE_RENT',
          'description': 'Monthly Rent',
          'quantity': 1,
          'unitRatePaise': 900000,
          'amountPaise': 900000,
        },
      ],
      'payments': [],
    });
    expect(billDetail.items.length, 1);
    expect(billDetail.items.first.amountPaise, 900000);

    final meter = ElectricityMeterModel.fromJson(const {
      'id': 'mtr_1',
      'unitId': 'unit_1',
      'meterNumber': 'MTR-101',
      'label': 'Main Meter',
      'ratePerUnitPaise': 800,
    });
    expect(meter.meterNumber, 'MTR-101');
  });

  testWidgets('LoginScreen renders email/phone fields and Sign In button', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const LoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in to your account'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Create Owner or Tenant Account'), findsOneWidget);
  });

  testWidgets('OfflineBanner and ErrorStateCard render retry affordances cleanly', (tester) async {
    var retried = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              OfflineBanner(onRetry: () => retried = true),
              ErrorStateCard(
                error: ApiException(
                  message: 'Backend unreachable',
                  code: 'OFFLINE_NETWORK_ERROR',
                  isOffline: true,
                ),
                onRetry: () => retried = true,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('Backend Unavailable (Offline)'), findsOneWidget);
    await tester.tap(find.text('Retry').last);
    expect(retried, isTrue);
  });

  testWidgets('RegisterScreen exposes only Owner and Tenant roles and AdminLoginScreen is isolated', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const RegisterScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Property Owner'), findsOneWidget);
    expect(find.text('Tenant'), findsOneWidget);
    expect(find.text('Super Admin'), findsNothing);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.lightTheme,
          home: const AdminLoginScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Super Admin Sign In'), findsOneWidget);
    expect(find.text('RESTRICTED PLATFORM CONSOLE'), findsOneWidget);
  });

  test('LocalPreviewStore serves Owner and Tenant preview workflows when non-production', () async {
    expect(AppConfig.allowLocalPreview, isTrue);

    LocalPreviewStore.instance.startPreview(UserRole.owner);
    final overview = await LocalPreviewStore.instance.handle('GET', '/properties/portfolio/overview');
    expect(overview['totalProperties'], 3);

    final createdProp = await LocalPreviewStore.instance.handle('POST', '/properties', data: {
      'category': 'RESIDENTIAL',
      'propertySubtype': 'PG',
      'name': 'Preview Villa',
      'addressLine1': 'Road 4',
      'city': 'Pune',
      'state': 'Maharashtra',
      'postalCode': '411001',
    });
    expect((createdProp['property'] as Map)['name'], 'Preview Villa');

    LocalPreviewStore.instance.startPreview(UserRole.tenant);
    final myBills = await LocalPreviewStore.instance.handle('GET', '/bills/my');
    expect((myBills['bills'] as List).isNotEmpty, isTrue);

    LocalPreviewStore.instance.exitPreview();
    expect(LocalPreviewStore.instance.isActive, isFalse);
  });
}
