import 'dart:convert';
import '../../shared/models/domain_models.dart';

/// Stateful in-memory preview engine active ONLY when APP_ENV != 'production'
/// and the user explicitly chooses "Explore Owner/Tenant Preview".
/// Never used for live payments or production data persistence.
class LocalPreviewStore {
  LocalPreviewStore._();

  static final LocalPreviewStore instance = LocalPreviewStore._();

  UserRole? _activeRole;
  bool get isActive => _activeRole != null;
  UserRole? get activeRole => _activeRole;

  late Map<String, dynamic> _ownerUser;
  late Map<String, dynamic> _tenantUser;
  late List<Map<String, dynamic>> _properties;
  late List<Map<String, dynamic>> _units;
  late List<Map<String, dynamic>> _tenancies;
  late List<Map<String, dynamic>> _bills;
  late List<Map<String, dynamic>> _payments;
  late List<Map<String, dynamic>> _meters;
  late List<Map<String, dynamic>> _readings;
  late List<Map<String, dynamic>> _deposits;
  late List<Map<String, dynamic>> _documents;
  late List<Map<String, dynamic>> _expenses;
  late List<Map<String, dynamic>> _maintenance;
  late List<Map<String, dynamic>> _conversations;
  late Map<String, List<Map<String, dynamic>>> _messagesByConv;
  late List<Map<String, dynamic>> _notifications;
  late Map<String, dynamic> _prefs;
  late List<Map<String, dynamic>> _tickets;
  late List<Map<String, dynamic>> _sessions;
  late Map<String, dynamic> _gatewayAccount;
  int _seq = 100;

  String _nextId(String prefix) {
    _seq += 1;
    return '${prefix}_preview_$_seq';
  }

  void startPreview(UserRole role) {
    assert(role == UserRole.owner || role == UserRole.tenant);
    _seed();
    _activeRole = role;
  }

  void exitPreview() {
    _activeRole = null;
  }

  void _seed() {
    _ownerUser = {
      'id': 'usr_owner_preview',
      'role': 'OWNER',
      'fullName': 'Aarav Mehta',
      'email': 'aarav.mehta@aashrya-preview.local',
      'phone': '+919820011223',
      'status': 'ACTIVE',
      'profile': {
        'fullName': 'Aarav Mehta',
        'businessName': 'Mehta Urban Estates',
        'city': 'Pune',
        'state': 'Maharashtra',
        'postalCode': '411014',
        'address': 'Lane 5, Viman Nagar',
      },
    };

    _tenantUser = {
      'id': 'usr_tenant_preview',
      'role': 'TENANT',
      'fullName': 'Rohan Kulkarni',
      'email': 'rohan.kulkarni@aashrya-preview.local',
      'phone': '+919890044556',
      'status': 'ACTIVE',
      'profile': {
        'fullName': 'Rohan Kulkarni',
        'occupation': 'Senior Product Engineer',
        'permanentAddress': 'Kothrud, Pune',
        'emergencyContactName': 'Sunita Kulkarni',
        'emergencyContactPhone': '+919890044000',
      },
    };

    _properties = [
      {
        'id': 'prop_res_prev',
        'ownerId': 'usr_owner_preview',
        'category': 'RESIDENTIAL',
        'propertySubtype': 'APARTMENT',
        'name': 'Shanti Residency',
        'description': '24-unit family & working-professional apartment complex with solar hot water.',
        'addressLine1': 'Plot 18, Viman Nagar',
        'city': 'Pune',
        'state': 'Maharashtra',
        'postalCode': '411014',
        'country': 'IN',
        'status': 'ACTIVE',
      },
      {
        'id': 'prop_com_prev',
        'ownerId': 'usr_owner_preview',
        'category': 'COMMERCIAL',
        'propertySubtype': 'RETAIL_COMPLEX',
        'name': 'Aashrya Commercial Arcade',
        'description': 'Ground & first floor retail shops with high street frontage.',
        'addressLine1': 'MG Road, Camp',
        'city': 'Pune',
        'state': 'Maharashtra',
        'postalCode': '411001',
        'country': 'IN',
        'status': 'ACTIVE',
      },
      {
        'id': 'prop_wh_prev',
        'ownerId': 'usr_owner_preview',
        'category': 'WAREHOUSE',
        'propertySubtype': 'DIVISIBLE_WAREHOUSE',
        'name': 'Chakan Industrial Depot',
        'description': 'PEB industrial storage with 3-phase power & dual dock levelers.',
        'addressLine1': 'MIDC Phase 2, Chakan',
        'city': 'Pune',
        'state': 'Maharashtra',
        'postalCode': '410501',
        'country': 'IN',
        'totalAreaValue': 12000,
        'totalAreaUnit': 'SQFT',
        'warehouseSummary': {
          'totalArea': 12000,
          'measurementUnit': 'SQFT',
          'availableArea': 4500,
          'leasedArea': 7500,
        },
        'warehouseFacilities': [
          {'id': 'wf_1', 'facilityType': 'LOADING_DOCK', 'label': 'Hydraulic Bay Dock 1', 'details': '20ft container height'},
          {'id': 'wf_2', 'facilityType': 'POWER_BACKUP', 'label': '125 kVA DG + 3-Phase', 'details': 'Auto-changeover'},
        ],
        'status': 'ACTIVE',
      },
    ];

    _units = [
      {
        'id': 'unit_101',
        'propertyId': 'prop_res_prev',
        'unitCode': 'Room 101',
        'floorLabel': '1st Floor',
        'areaValue': 620,
        'areaUnit': 'SQFT',
        'monthlyRentPaise': 1400000,
        'securityDepositPaise': 2800000,
        'electricityRatePaise': 900,
        'maintenanceChargePaise': 80000,
        'occupancyCapacity': 2,
        'occupancyStatus': 'OCCUPIED',
        'activeInvitationCode': 'INV-PREVIEW-101',
      },
      {
        'id': 'unit_102',
        'propertyId': 'prop_res_prev',
        'unitCode': 'Room 102',
        'floorLabel': '1st Floor',
        'areaValue': 580,
        'areaUnit': 'SQFT',
        'monthlyRentPaise': 1250000,
        'securityDepositPaise': 2500000,
        'electricityRatePaise': 900,
        'maintenanceChargePaise': 80000,
        'occupancyCapacity': 2,
        'occupancyStatus': 'VACANT',
        'activeInvitationCode': 'INV-DEMO-102',
      },
      {
        'id': 'unit_shop_1',
        'propertyId': 'prop_com_prev',
        'unitCode': 'Shop G-01',
        'floorLabel': 'Ground Floor',
        'areaValue': 450,
        'areaUnit': 'SQFT',
        'monthlyRentPaise': 3200000,
        'securityDepositPaise': 9600000,
        'electricityRatePaise': 1100,
        'maintenanceChargePaise': 150000,
        'occupancyCapacity': 5,
        'commercialUsageCategory': 'Pharmacy & Clinic',
        'occupancyStatus': 'OCCUPIED',
        'activeInvitationCode': 'INV-PREVIEW-G01',
      },
      {
        'id': 'unit_bay_a',
        'propertyId': 'prop_wh_prev',
        'unitCode': 'Bay North-A',
        'floorLabel': 'Ground',
        'areaValue': 7500,
        'areaUnit': 'SQFT',
        'monthlyRentPaise': 11250000,
        'securityDepositPaise': 30000000,
        'electricityRatePaise': 1000,
        'maintenanceChargePaise': 450000,
        'occupancyCapacity': 10,
        'isDivisible': true,
        'occupancyStatus': 'OCCUPIED',
        'activeInvitationCode': 'INV-PREVIEW-BAYA',
      },
      {
        'id': 'unit_bay_b',
        'propertyId': 'prop_wh_prev',
        'unitCode': 'Bay South-B',
        'floorLabel': 'Ground',
        'areaValue': 4500,
        'areaUnit': 'SQFT',
        'monthlyRentPaise': 6750000,
        'securityDepositPaise': 18000000,
        'electricityRatePaise': 1000,
        'maintenanceChargePaise': 250000,
        'occupancyCapacity': 6,
        'isDivisible': true,
        'occupancyStatus': 'VACANT',
        'activeInvitationCode': 'INV-PREVIEW-BAYB',
      },
    ];

    _tenancies = [
      {
        'id': 'ten_prev_1',
        'propertyId': 'prop_res_prev',
        'unitId': 'unit_101',
        'tenantId': 'usr_tenant_preview',
        'propertyName': 'Shanti Residency',
        'unitCode': 'Room 101',
        'tenantName': 'Rohan Kulkarni',
        'tenantEmail': 'rohan.kulkarni@aashrya-preview.local',
        'tenantPhone': '+919890044556',
        'status': 'ACTIVE',
        'joiningDate': '2026-04-15',
        'leaseStartDate': '2026-04-15',
        'leaseEndDate': '2027-04-14',
        'billingDayOfMonth': 15,
        'nextDueDate': '2026-12-15',
        'monthlyRentPaise': 1400000,
        'securityDepositPaise': 2800000,
        'property': _properties[0],
        'unit': _units[0],
        'tenant': {'id': 'usr_tenant_preview', 'fullName': 'Rohan Kulkarni', 'email': 'rohan.kulkarni@aashrya-preview.local', 'phone': '+919890044556'},
        'leaseAgreement': {
          'id': 'agr_1',
          'agreementNumber': 'AGR-2026-0101',
          'startDate': '2026-04-15',
          'endDate': '2027-04-14',
          'status': 'ACTIVE',
          'termsSummary': '11-month residential lease with 15th monthly rent cycle and 1-month notice.',
        },
        'deposit': {'heldAmountPaise': 2800000, 'status': 'HELD'},
      },
      {
        'id': 'ten_prev_2',
        'propertyId': 'prop_com_prev',
        'unitId': 'unit_shop_1',
        'tenantId': 'usr_tenant_com',
        'propertyName': 'Aashrya Commercial Arcade',
        'unitCode': 'Shop G-01',
        'tenantName': 'CarePlus Wellness LLP',
        'tenantEmail': 'billing@careplus.example',
        'tenantPhone': '+919822211100',
        'status': 'ACTIVE',
        'joiningDate': '2026-01-10',
        'leaseStartDate': '2026-01-10',
        'leaseEndDate': '2028-01-09',
        'billingDayOfMonth': 10,
        'nextDueDate': '2027-01-10',
        'monthlyRentPaise': 3200000,
        'securityDepositPaise': 9600000,
        'property': _properties[1],
        'unit': _units[2],
      },
      {
        'id': 'ten_prev_pending',
        'propertyId': 'prop_res_prev',
        'unitId': 'unit_102',
        'tenantId': 'usr_tenant_new',
        'propertyName': 'Shanti Residency',
        'unitCode': 'Room 102',
        'tenantName': 'Ananya Deshmukh',
        'tenantEmail': 'ananya.d@example.com',
        'tenantPhone': '+919811122233',
        'status': 'PENDING_APPROVAL',
        'joiningDate': '2027-01-01',
        'leaseStartDate': '2027-01-01',
        'billingDayOfMonth': 1,
        'monthlyRentPaise': 1250000,
        'securityDepositPaise': 2500000,
      },
    ];

    _bills = [
      {
        'id': 'bill_prev_1',
        'billNumber': 'ASH-202612-R101',
        'tenancyId': 'ten_prev_1',
        'propertyId': 'prop_res_prev',
        'unitId': 'unit_101',
        'propertyName': 'Shanti Residency',
        'unitCode': 'Room 101',
        'tenantName': 'Rohan Kulkarni',
        'billingPeriodStart': '2026-11-15',
        'billingPeriodEnd': '2026-12-14',
        'dueDate': '2026-12-15',
        'totalAmountPaise': 1570000,
        'paidAmountPaise': 500000,
        'balancePaise': 1070000,
        'status': 'PARTIALLY_PAID',
        'currency': 'INR',
        'items': [
          {'id': 'bi_1', 'itemType': 'BASE_RENT', 'description': 'Monthly Rent (Room 101)', 'quantity': 1, 'unitRatePaise': 1400000, 'amountPaise': 1400000},
          {'id': 'bi_2', 'itemType': 'ELECTRICITY', 'description': 'Electricity (100 units @ ₹9)', 'quantity': 100, 'unitRatePaise': 900, 'amountPaise': 90000},
          {'id': 'bi_3', 'itemType': 'MAINTENANCE', 'description': 'Monthly Maintenance', 'quantity': 1, 'unitRatePaise': 80000, 'amountPaise': 80000},
        ],
      },
      {
        'id': 'bill_prev_2',
        'billNumber': 'ASH-202612-G01',
        'tenancyId': 'ten_prev_2',
        'propertyId': 'prop_com_prev',
        'unitId': 'unit_shop_1',
        'propertyName': 'Aashrya Commercial Arcade',
        'unitCode': 'Shop G-01',
        'tenantName': 'CarePlus Wellness LLP',
        'billingPeriodStart': '2026-12-10',
        'billingPeriodEnd': '2027-01-09',
        'dueDate': '2026-12-10',
        'totalAmountPaise': 3350000,
        'paidAmountPaise': 3350000,
        'balancePaise': 0,
        'status': 'PAID',
        'currency': 'INR',
        'items': [
          {'id': 'bi_4', 'itemType': 'BASE_RENT', 'description': 'Monthly Shop Rent', 'quantity': 1, 'unitRatePaise': 3200000, 'amountPaise': 3200000},
          {'id': 'bi_5', 'itemType': 'MAINTENANCE', 'description': 'Common Area Maintenance', 'quantity': 1, 'unitRatePaise': 150000, 'amountPaise': 150000},
        ],
      },
    ];

    _payments = [
      {
        'id': 'pay_prev_1',
        'billId': 'bill_prev_1',
        'billNumber': 'ASH-202612-R101',
        'propertyName': 'Shanti Residency',
        'unitCode': 'Room 101',
        'tenantName': 'Rohan Kulkarni',
        'paymentSource': 'GATEWAY',
        'paymentMethod': 'UPI_INTENT',
        'provider': 'PREVIEW_SANDBOX',
        'amountPaise': 500000,
        'status': 'CONFIRMED',
        'receiptNumber': 'RCPT-2026-PREV01',
        'paidAt': '2026-12-15T10:15:00Z',
      },
      {
        'id': 'pay_prev_2',
        'billId': 'bill_prev_2',
        'billNumber': 'ASH-202612-G01',
        'propertyName': 'Aashrya Commercial Arcade',
        'unitCode': 'Shop G-01',
        'tenantName': 'CarePlus Wellness LLP',
        'paymentSource': 'OFFLINE_REPORTED',
        'paymentMethod': 'BANK_TRANSFER',
        'provider': 'OFFLINE',
        'amountPaise': 3350000,
        'status': 'CONFIRMED',
        'receiptNumber': 'RCPT-2026-PREV02',
        'paidAt': '2026-12-11T16:40:00Z',
      },
    ];

    _meters = [
      {
        'id': 'mtr_prev_1',
        'propertyId': 'prop_res_prev',
        'unitId': 'unit_101',
        'unitCode': 'Room 101',
        'meterNumber': 'MSEDCL-101-A',
        'label': 'Room 101 Main Meter',
        'ratePerUnitPaise': 900,
        'isActive': true,
      },
    ];

    _readings = [
      {
        'id': 'rd_prev_1',
        'meterId': 'mtr_prev_1',
        'readingDate': '2026-12-14',
        'previousReading': 1240,
        'currentReading': 1340,
        'unitsConsumed': 100,
        'ratePerUnitPaise': 900,
        'chargePaise': 90000,
        'isCorrection': false,
      },
    ];

    _deposits = [
      {
        'id': 'dep_prev_1',
        'tenancyId': 'ten_prev_1',
        'propertyId': 'prop_res_prev',
        'propertyName': 'Shanti Residency',
        'unitCode': 'Room 101',
        'tenantName': 'Rohan Kulkarni',
        'expectedAmountPaise': 2800000,
        'heldAmountPaise': 2800000,
        'deductedAmountPaise': 0,
        'refundedAmountPaise': 0,
        'availableHeldPaise': 2800000,
        'status': 'HELD',
        'transactions': [
          {
            'id': 'dtx_1',
            'transactionType': 'RECEIVED',
            'amountPaise': 2800000,
            'description': 'Initial move-in security deposit (Liability Account)',
            'paymentMethod': 'BANK_TRANSFER',
            'approvedAt': '2026-04-15T09:00:00Z',
          },
        ],
      },
    ];

    _documents = [
      {
        'id': 'doc_prev_1',
        'category': 'RENTAL_AGREEMENT',
        'originalFilename': 'Lease_Agreement_Room101.pdf',
        'mimeType': 'application/pdf',
        'sizeBytes': 184320,
        'isSensitive': false,
        'createdAt': '2026-04-15T09:30:00Z',
      },
      {
        'id': 'doc_prev_2',
        'category': 'TENANT_KYC',
        'originalFilename': 'Aadhaar_Masked_KYC.pdf',
        'mimeType': 'application/pdf',
        'sizeBytes': 92400,
        'isSensitive': true,
        'createdAt': '2026-04-14T15:00:00Z',
      },
    ];

    _expenses = [
      {
        'id': 'exp_prev_1',
        'propertyId': 'prop_res_prev',
        'propertyName': 'Shanti Residency',
        'categoryId': 'cat_repairs',
        'categoryName': 'Repairs & Plumbing',
        'amountPaise': 280000,
        'expenseDate': '2026-12-08',
        'paymentMethod': 'UPI',
        'description': 'Booster pump pressure switch replacement',
      },
      {
        'id': 'exp_prev_2',
        'propertyId': 'prop_wh_prev',
        'propertyName': 'Chakan Industrial Depot',
        'categoryId': 'cat_tax',
        'categoryName': 'Property Tax & Insurance',
        'amountPaise': 1250000,
        'expenseDate': '2026-11-28',
        'paymentMethod': 'NETBANKING',
        'description': 'Annual industrial fire safety inspection & cover',
      },
    ];

    _maintenance = [
      {
        'id': 'mnt_prev_1',
        'propertyId': 'prop_res_prev',
        'propertyName': 'Shanti Residency',
        'unitCode': 'Room 101',
        'tenantName': 'Rohan Kulkarni',
        'category': 'PLUMBING',
        'title': 'Kitchen sink mixer valve dripping',
        'description': 'Minor drip underneath cold water inlet when shut off.',
        'priority': 'MEDIUM',
        'status': 'IN_PROGRESS',
        'assignedToName': 'Ramesh Plumbing Services',
        'createdAt': '2026-12-18T08:30:00Z',
        'comments': [
          {
            'id': 'mc_1',
            'authorRole': 'OWNER',
            'message': 'Assigned Ramesh to replace cartridge tomorrow at 11 AM.',
            'createdAt': '2026-12-18T10:00:00Z',
          },
        ],
      },
    ];

    _conversations = [
      {
        'id': 'conv_prev_1',
        'tenancyId': 'ten_prev_1',
        'subject': 'Shanti Residency · Room 101',
        'ownerName': 'Aarav Mehta',
        'tenantName': 'Rohan Kulkarni',
        'unreadCount': 1,
        'lastMessageAt': '2026-12-19T12:00:00Z',
      },
    ];
    _messagesByConv = {
      'conv_prev_1': [
        {
          'id': 'msg_1',
          'senderRole': 'TENANT',
          'body': 'Paid ₹5,000 partial amount via UPI today; will clear remaining ₹10,700 by Friday.',
          'createdAt': '2026-12-15T10:20:00Z',
        },
        {
          'id': 'msg_2',
          'senderRole': 'OWNER',
          'body': 'Received ₹5,000! Receipt is updated on your December bill.',
          'createdAt': '2026-12-15T11:05:00Z',
        },
      ],
    };

    _notifications = [
      {
        'id': 'ntf_1',
        'category': 'RENT_DUE',
        'title': 'Partial Rent Balance Due: ASH-202612-R101',
        'body': 'Remaining ₹10,700 due for Shanti Residency Room 101.',
        'isRead': false,
        'createdAt': '2026-12-19T09:00:00Z',
      },
      {
        'id': 'ntf_2',
        'category': 'MAINTENANCE_UPDATE',
        'title': 'Plumber Scheduled for Kitchen Valve',
        'body': 'Ticket status updated to IN_PROGRESS.',
        'isRead': true,
        'createdAt': '2026-12-18T10:01:00Z',
      },
    ];

    _prefs = {
      'inAppEnabled': true,
      'emailEnabled': true,
      'whatsappEnabled': false,
      'pushEnabled': true,
      'smsEnabled': true,
      'reminderDaysBefore': [5, 2, 0],
    };

    _tickets = [
      {
        'id': 'tkt_prev_1',
        'subject': 'Preview Environment Information',
        'category': 'GENERAL',
        'priority': 'LOW',
        'description': 'Running offline mobile preview mode prior to Render production API connection.',
        'status': 'OPEN',
        'createdAt': '2026-12-20T09:00:00Z',
      },
    ];

    _sessions = [
      {
        'id': 'ses_preview_current',
        'deviceName': 'OnePlus Nord CE 4 Lite (Local Preview)',
        'devicePlatform': 'ANDROID',
        'ipAddress': '127.0.0.1',
        'createdAt': '2026-12-21T12:00:00Z',
        'lastActiveAt': '2026-12-21T12:00:00Z',
        'isCurrent': true,
      },
    ];

    _gatewayAccount = {
      'id': 'gw_prev_1',
      'provider': 'CASHFREE',
      'vendorAccountId': 'preview_vendor_unverified',
      'accountHolderName': 'Mehta Urban Estates',
      'bankAccountLast4': '4821',
      'bankIfsc': 'HDFC0000104',
      'bankName': 'HDFC Bank',
      'upiId': 'mehtaestates@okhdfcbank',
      'onboardingStatus': 'UNDER_REVIEW',
      'settlementStatus': 'INACTIVE',
      'isGatewayVerified': false,
    };
  }

  Map<String, dynamic> _currentUserMap() =>
      _activeRole == UserRole.tenant ? _tenantUser : _ownerUser;

  Future<Map<String, dynamic>> handle(
    String method,
    String rawPath, {
    Map<String, dynamic>? query,
    Object? data,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 120));
    final path = rawPath.split('?').first;
    final body = data is Map<String, dynamic> ? data : const <String, dynamic>{};

    // Auth & Sessions
    if (path == '/auth/me') return {'user': _currentUserMap()};
    if (path == '/auth/me/profile' && method == 'PATCH') {
      final user = _currentUserMap();
      final prof = Map<String, dynamic>.from((user['profile'] as Map<String, dynamic>?) ?? const {});
      prof.addAll(body);
      user['profile'] = prof;
      if (body['fullName'] != null) user['fullName'] = body['fullName'];
      return {'user': user};
    }
    if (path == '/auth/sessions' && method == 'GET') {
      return {'sessions': _sessions};
    }
    if (path.startsWith('/auth/sessions/') && method == 'DELETE') {
      final id = path.split('/').last;
      _sessions.removeWhere((s) => s['id'] == id && s['isCurrent'] != true);
      return {'revoked': true};
    }
    if (path == '/sync/status') {
      return {'status': 'preview', 'serverTime': DateTime.now().toIso8601String()};
    }

    // Properties & Portfolio Overview
    if (path == '/properties/portfolio/overview') {
      final catFilter = query?['category'];
      final props = catFilter == null
          ? _properties
          : _properties.where((p) => p['category'] == catFilter).toList();
      final propIds = props.map((p) => p['id']).toSet();
      final units = _units.where((u) => propIds.contains(u['propertyId'])).toList();
      final occ = units.where((u) => u['occupancyStatus'] == 'OCCUPIED').length;
      final bills = _bills.where((b) => propIds.contains(b['propertyId'])).toList();
      final billed = bills.fold<int>(0, (s, b) => s + ((b['totalAmountPaise'] as num?)?.toInt() ?? 0));
      final collected = bills.fold<int>(0, (s, b) => s + ((b['paidAmountPaise'] as num?)?.toInt() ?? 0));
      final outstanding = bills.fold<int>(0, (s, b) => s + ((b['balancePaise'] as num?)?.toInt() ?? 0));
      return {
        'totalProperties': props.length,
        'totalUnits': units.length,
        'occupiedUnits': occ,
        'vacantUnits': units.length - occ,
        'activeTenantsCount': _tenancies.where((t) => propIds.contains(t['propertyId']) && t['status'] == 'ACTIVE').length,
        'totalBilledPaise': billed,
        'totalCollectedPaise': collected,
        'totalOutstandingPaise': outstanding,
        'overdueRentPaise': 0,
      };
    }
    if (path == '/properties' && method == 'GET') {
      return {'items': _properties};
    }
    if (path == '/properties' && method == 'POST') {
      final id = _nextId('prop');
      final created = <String, dynamic>{
        'id': id,
        'ownerId': 'usr_owner_preview',
        'category': body['category'] ?? 'RESIDENTIAL',
        'propertySubtype': body['propertySubtype'] ?? 'APARTMENT',
        'name': body['name'] ?? 'New Property',
        'addressLine1': body['addressLine1'] ?? 'Sample Street',
        'city': body['city'] ?? 'Pune',
        'state': body['state'] ?? 'Maharashtra',
        'postalCode': body['postalCode'] ?? '411001',
        'status': 'ACTIVE',
        if (body['warehouseDetails'] != null) 'warehouseDetails': body['warehouseDetails'],
      };
      _properties.insert(0, created);
      return {'property': created};
    }
    if (path.startsWith('/properties/') && path.endsWith('/dashboard')) {
      final id = path.split('/')[2];
      final prop = _properties.firstWhere((p) => p['id'] == id, orElse: () => _properties.first);
      final units = _units.where((u) => u['propertyId'] == id).toList();
      final bills = _bills.where((b) => b['propertyId'] == id).toList();
      final exps = _expenses.where((e) => e['propertyId'] == id).toList();
      return {
        'property': prop,
        'units': units,
        'stats': {
          'totalUnits': units.length,
          'occupiedUnits': units.where((u) => u['occupancyStatus'] == 'OCCUPIED').length,
          'vacantUnits': units.where((u) => u['occupancyStatus'] == 'VACANT').length,
          'totalCollectedPaise': bills.fold<int>(0, (s, b) => s + ((b['paidAmountPaise'] as num?)?.toInt() ?? 0)),
          'totalOutstandingPaise': bills.fold<int>(0, (s, b) => s + ((b['balancePaise'] as num?)?.toInt() ?? 0)),
          'totalExpensesPaise': exps.fold<int>(0, (s, e) => s + ((e['amountPaise'] as num?)?.toInt() ?? 0)),
        },
      };
    }
    if (path.startsWith('/properties/') && method == 'PATCH') {
      final id = path.split('/')[2];
      final prop = _properties.firstWhere((p) => p['id'] == id);
      prop.addAll(body);
      return {'property': prop};
    }
    if (path.startsWith('/properties/') && method == 'DELETE') {
      final id = path.split('/')[2];
      _properties.removeWhere((p) => p['id'] == id);
      return {'archived': true};
    }

    // Units & Invitations
    if (path == '/units' && method == 'GET') return {'items': _units};
    if (path == '/units' && method == 'POST') {
      final unitId = _nextId('unit');
      final unit = <String, dynamic>{
        'id': unitId,
        'propertyId': body['propertyId'],
        'unitCode': body['unitCode'] ?? 'Unit 201',
        'floorLabel': body['floorLabel'],
        'areaValue': body['areaValue'],
        'areaUnit': body['areaUnit'] ?? 'SQFT',
        'monthlyRentPaise': body['monthlyRentPaise'] ?? 1200000,
        'securityDepositPaise': body['securityDepositPaise'] ?? 2400000,
        'electricityRatePaise': body['electricityRatePaise'] ?? 900,
        'maintenanceChargePaise': body['maintenanceChargePaise'] ?? 50000,
        'occupancyStatus': 'VACANT',
        'isDivisible': body['isDivisible'] ?? false,
        'activeInvitationCode': 'INV-${unitId.toUpperCase().substring(unitId.length - 6)}',
      };
      _units.add(unit);
      return {'unit': unit};
    }
    if (path.startsWith('/units/') && method == 'PATCH') {
      final id = path.split('/')[2];
      final u = _units.firstWhere((x) => x['id'] == id);
      u.addAll(body);
      return {'unit': u};
    }
    if (path == '/invitations/rotate' && method == 'POST') {
      final unitId = body['unitId'] as String?;
      final code = 'INV-PREV-${100 + _seq}';
      _seq += 1;
      for (final u in _units) {
        if (u['id'] == unitId) u['activeInvitationCode'] = code;
      }
      return {
        'invitation': {'id': _nextId('inv'), 'unitId': unitId, 'invitationCode': code, 'status': 'ACTIVE'},
      };
    }
    if (path.startsWith('/invitations/preview/')) {
      return {
        'invitationCode': path.split('/').last,
        'property': _properties[0],
        'unit': _units[1],
        'requiredDocuments': const ['AADHAAR', 'PAN'],
      };
    }
    if (path == '/invitations/join' && method == 'POST') {
      return {'tenancyId': _nextId('ten'), 'status': 'PENDING_APPROVAL'};
    }

    // Tenancies
    if (path == '/tenancies/my') {
      return {'tenancies': _tenancies.where((t) => t['tenantId'] == 'usr_tenant_preview').toList()};
    }
    if (path == '/tenancies' && method == 'GET') {
      final st = query?['status'];
      final items = st == null ? _tenancies : _tenancies.where((t) => t['status'] == st).toList();
      return {'items': items};
    }
    if (path == '/tenancies/assign' && method == 'POST') {
      final unit = _units.firstWhere((u) => u['id'] == body['unitId'], orElse: () => _units[1]);
      final prop = _properties.firstWhere((p) => p['id'] == unit['propertyId'], orElse: () => _properties[0]);
      unit['occupancyStatus'] = 'OCCUPIED';
      final t = <String, dynamic>{
        'id': _nextId('ten'),
        'propertyId': prop['id'],
        'unitId': unit['id'],
        'propertyName': prop['name'],
        'unitCode': unit['unitCode'],
        'tenantName': 'New Preview Tenant',
        'status': 'ACTIVE',
        'joiningDate': body['joiningDate'] ?? '2026-12-21',
        'monthlyRentPaise': unit['monthlyRentPaise'],
        'securityDepositPaise': unit['securityDepositPaise'],
      };
      _tenancies.insert(0, t);
      return {'tenancy': t};
    }
    if (path.startsWith('/tenancies/')) {
      final parts = path.split('/');
      final id = parts[2];
      final t = _tenancies.firstWhere((x) => x['id'] == id, orElse: () => _tenancies.first);
      if (parts.length == 3) return {'tenancy': t};
      final action = parts[3];
      if (action == 'approve') t['status'] = 'ACTIVE';
      if (action == 'reject') t['status'] = 'REJECTED';
      if (action == 'rent-revision' && body['newMonthlyRentPaise'] != null) {
        t['monthlyRentPaise'] = body['newMonthlyRentPaise'];
      }
      if (action == 'lease-renewal' && body['newEndDate'] != null) {
        t['leaseEndDate'] = body['newEndDate'];
      }
      if (action == 'move-out') t['status'] = 'CLOSED';
      return {'tenancy': t};
    }

    // Bills & Meters
    if (path == '/bills/my') {
      return {'bills': _bills.where((b) => b['tenancyId'] == 'ten_prev_1').toList()};
    }
    if (path == '/bills' && method == 'GET') {
      final st = query?['status'];
      return {'items': st == null ? _bills : _bills.where((b) => b['status'] == st).toList()};
    }
    if (path == '/bills/meters' && method == 'GET') return {'meters': _meters};
    if (path == '/bills/meters' && method == 'POST') {
      final m = <String, dynamic>{
        'id': _nextId('mtr'),
        'unitId': body['unitId'],
        'meterNumber': body['meterNumber'] ?? 'MTR-NEW',
        'label': body['label'] ?? 'Main Meter',
        'ratePerUnitPaise': body['ratePerUnitPaise'] ?? 900,
      };
      _meters.add(m);
      return {'meter': m};
    }
    if (path.startsWith('/bills/meters/') && path.endsWith('/readings')) {
      if (method == 'POST') {
        final prev = (body['previousReading'] as num?) ?? 0;
        final curr = (body['currentReading'] as num?) ?? prev;
        final units = curr - prev;
        final r = <String, dynamic>{
          'id': _nextId('rd'),
          'readingDate': body['readingDate'] ?? '2026-12-21',
          'previousReading': prev,
          'currentReading': curr,
          'unitsConsumed': units,
          'ratePerUnitPaise': 900,
          'chargePaise': (units * 900).round(),
        };
        _readings.insert(0, r);
        return {'reading': r};
      }
      return {'readings': _readings};
    }
    if (path == '/bills/bulk-generate' && method == 'POST') {
      return {'generatedCount': 1};
    }
    if (path == '/bills' && method == 'POST') {
      final t = _tenancies.firstWhere((x) => x['id'] == body['tenancyId'], orElse: () => _tenancies.first);
      final rent = (t['monthlyRentPaise'] as num?)?.toInt() ?? 1400000;
      final b = <String, dynamic>{
        'id': _nextId('bill'),
        'billNumber': 'ASH-202612-NEW',
        'tenancyId': t['id'],
        'propertyId': t['propertyId'],
        'propertyName': t['propertyName'],
        'unitCode': t['unitCode'],
        'tenantName': t['tenantName'],
        'billingPeriodStart': body['billingPeriodStart'] ?? '2026-12-15',
        'billingPeriodEnd': body['billingPeriodEnd'] ?? '2027-01-14',
        'dueDate': body['dueDate'] ?? '2027-01-15',
        'totalAmountPaise': rent,
        'paidAmountPaise': 0,
        'balancePaise': rent,
        'status': 'DRAFT',
        'currency': 'INR',
        'items': [
          {'id': _nextId('bi'), 'itemType': 'BASE_RENT', 'description': 'Monthly Rent', 'quantity': 1, 'unitRatePaise': rent, 'amountPaise': rent},
        ],
      };
      _bills.insert(0, b);
      return {'bill': b};
    }
    if (path.startsWith('/bills/payments/') && path.endsWith('/verify')) {
      final payId = path.split('/')[3];
      for (final p in _payments) {
        if (p['id'] == payId) p['status'] = body['action'] == 'APPROVED' ? 'CONFIRMED' : 'REJECTED';
      }
      return {'bill': _bills.first};
    }
    if (path.startsWith('/bills/')) {
      final parts = path.split('/');
      final id = parts[2];
      final b = _bills.firstWhere((x) => x['id'] == id, orElse: () => _bills.first);
      if (parts.length == 3) {
        return {'bill': b, 'payments': _payments.where((p) => p['billId'] == b['id']).toList()};
      }
      if (parts[3] == 'approve-publish') b['status'] = 'PUBLISHED';
      if (parts[3] == 'cancel') b['status'] = 'CANCELLED';
      if (parts[3] == 'offline-payments' || parts[3] == 'record-offline-payment') {
        final amt = (body['amountPaise'] as num?)?.toInt() ?? 0;
        final isDirect = parts[3] == 'record-offline-payment';
        if (isDirect) {
          final paid = ((b['paidAmountPaise'] as num?)?.toInt() ?? 0) + amt;
          final total = (b['totalAmountPaise'] as num?)?.toInt() ?? paid;
          b['paidAmountPaise'] = paid;
          b['balancePaise'] = (total - paid).clamp(0, total);
          b['status'] = b['balancePaise'] == 0 ? 'PAID' : 'PARTIALLY_PAID';
        }
        _payments.insert(0, {
          'id': _nextId('pay'),
          'billId': b['id'],
          'billNumber': b['billNumber'],
          'propertyName': b['propertyName'],
          'unitCode': b['unitCode'],
          'tenantName': b['tenantName'],
          'paymentSource': 'OFFLINE_REPORTED',
          'paymentMethod': body['paymentMethod'] ?? 'CASH',
          'provider': 'PREVIEW_OFFLINE',
          'amountPaise': amt,
          'status': isDirect ? 'CONFIRMED' : 'PENDING_VERIFICATION',
          'receiptNumber': isDirect ? 'RCPT-PREV-OFF' : null,
          'paidAt': DateTime.now().toIso8601String(),
        });
      }
      return {'bill': b};
    }

    // Payments & Collection
    if (path == '/payments/my') return {'payments': _payments.where((p) => p['billId'] == 'bill_prev_1').toList()};
    if (path == '/payments') return {'items': _payments};
    if (path == '/payments/rent/orders' && method == 'POST') {
      final orderId = _nextId('ord');
      final amt = (body['amountPaise'] as num?)?.toInt() ?? 100000;
      return {
        'orderId': orderId,
        'orderCode': 'PREVIEW-$orderId',
        'status': 'PENDING',
        'amountPaise': amt,
        'checkout': {
          'mode': 'DEMO_SIMULATED',
          'upiQrData': 'upi://pay?pa=preview@aashrya&am=${(amt / 100).toStringAsFixed(0)}&tn=PreviewOnly',
        },
      };
    }
    if (path.startsWith('/payments/rent/orders/')) {
      return {
        'order': {'id': path.split('/').last, 'status': 'PENDING', 'note': 'Preview mode: real charges disabled.'},
      };
    }
    if (path == '/payment-collection/status') {
      return {'isDemoMode': true, 'account': _gatewayAccount};
    }
    if (path == '/payment-collection/settlements') {
      return {'settlements': const []};
    }
    if (path == '/payment-collection/setup' && method == 'POST') {
      _gatewayAccount = {
        ..._gatewayAccount,
        'accountHolderName': body['accountHolderName'] ?? _gatewayAccount['accountHolderName'],
        'bankName': body['bankName'] ?? _gatewayAccount['bankName'],
        'bankIfsc': body['bankIfsc'] ?? _gatewayAccount['bankIfsc'],
        'upiId': body['upiId'] ?? _gatewayAccount['upiId'],
      };
      return {'account': _gatewayAccount};
    }

    // Deposits, Documents, Expenses, Maintenance, Messages, Notifications, Reports, AI, Support
    if (path == '/deposits/my') return {'deposits': _deposits};
    if (path == '/deposits') return {'items': _deposits, 'summary': {'netHeldLiabilityPaise': 2800000}};
    if (path.startsWith('/deposits/')) return {'deposit': _deposits.first};

    if (path == '/documents' && method == 'GET') return {'items': _documents};
    if (path == '/documents/upload' && method == 'POST') {
      final doc = {
        'id': _nextId('doc'),
        'category': body['category'] ?? 'OTHER',
        'originalFilename': body['fileName'] ?? 'preview_upload.pdf',
        'mimeType': 'application/pdf',
        'sizeBytes': 48210,
        'isSensitive': body['category'] == 'TENANT_KYC',
        'createdAt': DateTime.now().toIso8601String(),
      };
      _documents.insert(0, doc);
      return {'document': doc};
    }
    if (path.endsWith('/download-url')) return {'signedUrl': 'https://aashryahub.in/preview-document'};
    if (path.startsWith('/documents/') && method == 'DELETE') {
      _documents.removeWhere((d) => d['id'] == path.split('/').last);
      return {'deleted': true};
    }

    if (path == '/expenses/categories') {
      return {
        'categories': const [
          {'id': 'cat_repairs', 'name': 'Repairs & Plumbing'},
          {'id': 'cat_elec', 'name': 'Electricity'},
          {'id': 'cat_tax', 'name': 'Property Tax & Insurance'},
          {'id': 'cat_clean', 'name': 'Cleaning & Staff'},
        ],
      };
    }
    if (path == '/expenses' && method == 'GET') return {'items': _expenses};
    if (path == '/expenses' && method == 'POST') {
      final e = <String, dynamic>{
        'id': _nextId('exp'),
        'propertyId': body['propertyId'],
        'propertyName': 'Shanti Residency',
        'categoryId': body['categoryId'] ?? 'cat_repairs',
        'categoryName': 'Repairs & Plumbing',
        'amountPaise': body['amountPaise'] ?? 150000,
        'expenseDate': body['expenseDate'] ?? '2026-12-21',
        'paymentMethod': body['paymentMethod'] ?? 'UPI',
        'description': body['description'] ?? 'Sample preview expense',
      };
      _expenses.insert(0, e);
      return {'expense': e};
    }
    if (path.startsWith('/expenses/') && method == 'DELETE') {
      _expenses.removeWhere((e) => e['id'] == path.split('/').last);
      return {'deleted': true};
    }

    if (path == '/maintenance' && method == 'GET') return {'items': _maintenance};
    if (path == '/maintenance' && method == 'POST') {
      final item = <String, dynamic>{
        'id': _nextId('mnt'),
        'propertyName': 'Shanti Residency',
        'unitCode': 'Room 101',
        'category': body['category'] ?? 'PLUMBING',
        'title': body['title'] ?? 'New Maintenance Ticket',
        'description': body['description'] ?? '',
        'priority': body['priority'] ?? 'MEDIUM',
        'status': 'NEW',
        'createdAt': DateTime.now().toIso8601String(),
        'comments': const [],
      };
      _maintenance.insert(0, item);
      return {'request': item};
    }
    if (path.startsWith('/maintenance/')) {
      final parts = path.split('/');
      final item = _maintenance.firstWhere((m) => m['id'] == parts[2], orElse: () => _maintenance.first);
      if (method == 'PATCH') item.addAll(body);
      if (parts.length == 4 && parts[3] == 'comments' && method == 'POST') {
        final comments = List<Map<String, dynamic>>.from((item['comments'] as List?) ?? const []);
        comments.add({
          'id': _nextId('mc'),
          'authorRole': _activeRole == UserRole.owner ? 'OWNER' : 'TENANT',
          'message': body['message'] ?? '',
          'createdAt': DateTime.now().toIso8601String(),
        });
        item['comments'] = comments;
      }
      return {'request': item};
    }

    if (path == '/messages/conversations' && method == 'GET') return {'conversations': _conversations};
    if (path == '/messages/conversations' && method == 'POST') {
      return {'conversation': _conversations.first, 'messages': _messagesByConv['conv_prev_1'] ?? const []};
    }
    if (path.startsWith('/messages/conversations/')) {
      final parts = path.split('/');
      final id = parts[3];
      if (parts.length == 5 && parts[4] == 'messages' && method == 'POST') {
        final msg = {
          'id': _nextId('msg'),
          'senderRole': _activeRole == UserRole.owner ? 'OWNER' : 'TENANT',
          'body': body['body'] ?? '',
          'createdAt': DateTime.now().toIso8601String(),
        };
        (_messagesByConv[id] ??= []).add(msg);
        return {'message': msg};
      }
      return {'conversation': _conversations.first, 'messages': _messagesByConv[id] ?? const []};
    }

    if (path == '/notifications' && method == 'GET') return {'items': _notifications};
    if (path == '/notifications/preferences') {
      if (method == 'PUT') _prefs.addAll(body);
      return {'preferences': _prefs};
    }
    if (path == '/notifications/read-all') {
      for (final n in _notifications) {
        n['isRead'] = true;
      }
      return {'updatedCount': _notifications.length};
    }
    if (path.startsWith('/notifications/') && path.endsWith('/read')) {
      return {'read': true};
    }
    if (path == '/notifications/reminders/run') {
      return {'remindersDispatched': 1, 'rentRemindersSent': 1};
    }

    if (path == '/ai/query' && method == 'POST') {
      return {
        'interactionId': _nextId('ai'),
        'requiresHumanApproval': true,
        'approvalStatus': 'DRAFTED',
        'answer':
            'Preview Portfolio Summary:\n• Collected (Dec): ₹38,500 across 2 units\n• Pending: ₹10,700 from Rohan Kulkarni (Room 101)\n• Vacant: Room 102 (Shanti Residency), Bay South-B (4,500 sq.ft warehouse)\n\nDrafted reminder ready for your approval below.',
      };
    }
    if (path.startsWith('/ai/interactions/')) return {'reviewed': true};

    if (path.startsWith('/reports/')) {
      if (path == '/reports/property-revenue') {
        return {
          'properties': [
            {'propertyName': 'Shanti Residency', 'collectedPaise': 500000, 'outstandingPaise': 1070000, 'expensesPaise': 280000},
            {'propertyName': 'Aashrya Commercial Arcade', 'collectedPaise': 3350000, 'outstandingPaise': 0, 'expensesPaise': 0},
          ],
        };
      }
      if (path == '/reports/occupancy') {
        return {'portfolioOccupancyPercent': 60, 'totalUnits': 5, 'occupiedUnits': 3, 'properties': _properties};
      }
      if (path == '/reports/deposit-liabilities') {
        return {'totalNetLiabilityPaise': 2800000, 'items': _deposits};
      }
      return {'items': _bills};
    }

    if (path == '/support/tickets' && method == 'GET') return {'tickets': _tickets};
    if (path == '/support/tickets' && method == 'POST') {
      final t = {
        'id': _nextId('tkt'),
        'subject': body['subject'] ?? 'Preview Support Ticket',
        'category': body['category'] ?? 'GENERAL',
        'priority': body['priority'] ?? 'MEDIUM',
        'description': body['description'] ?? '',
        'status': 'OPEN',
        'createdAt': DateTime.now().toIso8601String(),
      };
      _tickets.insert(0, t);
      return {'ticket': t};
    }

    return const {};
  }

  List<int> handleBytes(String rawPath) {
    final path = rawPath.split('?').first;
    if (path.contains('export')) {
      return utf8.encode('Property,Collected INR,Outstanding INR\nShanti Residency,5000,10700\nAashrya Commercial Arcade,33500,0\n');
    }
    return utf8.encode('%PDF-1.4\n% Aashrya Hub Local Preview Document\n');
  }
}
