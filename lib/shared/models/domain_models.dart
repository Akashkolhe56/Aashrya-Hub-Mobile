import 'package:meta/meta.dart';

enum UserRole { owner, tenant, superAdmin, unknown }

UserRole parseUserRole(String? raw) {
  switch ((raw ?? '').toUpperCase()) {
    case 'OWNER':
      return UserRole.owner;
    case 'TENANT':
      return UserRole.tenant;
    case 'SUPER_ADMIN':
      return UserRole.superAdmin;
    default:
      return UserRole.unknown;
  }
}

@immutable
class AuthUser {
  const AuthUser({
    required this.id,
    required this.role,
    required this.fullName,
    this.email,
    this.phone,
    this.status = 'ACTIVE',
    this.businessName,
    this.city,
    this.state,
    this.postalCode,
    this.address,
    this.occupation,
    this.permanentAddress,
    this.emergencyContactName,
    this.emergencyContactPhone,
  });

  final String id;
  final UserRole role;
  final String fullName;
  final String? email;
  final String? phone;
  final String status;
  final String? businessName;
  final String? city;
  final String? state;
  final String? postalCode;
  final String? address;
  final String? occupation;
  final String? permanentAddress;
  final String? emergencyContactName;
  final String? emergencyContactPhone;

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final profile = json['profile'] as Map<String, dynamic>?;
    return AuthUser(
      id: (json['id'] as String?) ?? '',
      role: parseUserRole(json['role'] as String?),
      fullName: ((json['fullName'] ?? profile?['fullName']) as String?) ?? '',
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      status: (json['status'] as String?) ?? 'ACTIVE',
      businessName: profile?['businessName'] as String?,
      city: profile?['city'] as String?,
      state: profile?['state'] as String?,
      postalCode: profile?['postalCode'] as String?,
      address: profile?['address'] as String?,
      occupation: profile?['occupation'] as String?,
      permanentAddress: profile?['permanentAddress'] as String?,
      emergencyContactName: profile?['emergencyContactName'] as String?,
      emergencyContactPhone: profile?['emergencyContactPhone'] as String?,
    );
  }

  AuthUser copyWith({String? fullName, String? status}) {
    return AuthUser(
      id: id,
      role: role,
      fullName: fullName ?? this.fullName,
      email: email,
      phone: phone,
      status: status ?? this.status,
      businessName: businessName,
      city: city,
      state: state,
      postalCode: postalCode,
      address: address,
      occupation: occupation,
      permanentAddress: permanentAddress,
      emergencyContactName: emergencyContactName,
      emergencyContactPhone: emergencyContactPhone,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuthUser &&
          id == other.id &&
          role == other.role &&
          fullName == other.fullName &&
          email == other.email &&
          phone == other.phone &&
          status == other.status;

  @override
  int get hashCode => Object.hash(id, role, fullName, email, phone, status);
}

@immutable
class PortfolioOverview {
  const PortfolioOverview({
    required this.totalProperties,
    required this.totalUnits,
    required this.occupiedUnits,
    required this.vacantUnits,
    required this.activeTenants,
    required this.totalBilledPaise,
    required this.totalCollectedPaise,
    required this.totalOutstandingPaise,
    required this.overdueAmountPaise,
  });

  final int totalProperties;
  final int totalUnits;
  final int occupiedUnits;
  final int vacantUnits;
  final int activeTenants;
  final int totalBilledPaise;
  final int totalCollectedPaise;
  final int totalOutstandingPaise;
  final int overdueAmountPaise;

  factory PortfolioOverview.fromJson(Map<String, dynamic> json) {
    final fin = (json['financials'] as Map<String, dynamic>?) ?? const {};
    return PortfolioOverview(
      totalProperties: (json['totalProperties'] as num?)?.toInt() ?? 0,
      totalUnits: (json['totalUnits'] as num?)?.toInt() ?? 0,
      occupiedUnits: (json['occupiedUnits'] as num?)?.toInt() ?? 0,
      vacantUnits: (json['vacantUnits'] as num?)?.toInt() ?? 0,
      activeTenants: ((json['activeTenantsCount'] ?? json['activeTenants']) as num?)?.toInt() ?? 0,
      totalBilledPaise: ((json['totalBilledPaise'] ?? fin['totalBilledPaise']) as num?)?.toInt() ?? 0,
      totalCollectedPaise: ((json['totalCollectedPaise'] ?? fin['totalCollectedPaise']) as num?)?.toInt() ?? 0,
      totalOutstandingPaise: ((json['totalOutstandingPaise'] ?? fin['totalOutstandingPaise']) as num?)?.toInt() ?? 0,
      overdueAmountPaise: ((json['overdueRentPaise'] ?? fin['overdueAmountPaise']) as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class PropertyModel {
  const PropertyModel({
    required this.id,
    required this.name,
    required this.category,
    required this.propertyType,
    required this.addressLine1,
    required this.city,
    required this.state,
    this.postalCode,
    this.country = 'IN',
    this.description,
    this.status = 'ACTIVE',
    this.totalAreaSqft,
    this.measurementUnit,
    this.availableAreaSqft,
    this.leasedAreaSqft,
    this.powerAvailability,
    this.loadingFacilities,
  });

  final String id;
  final String name;
  final String category;
  final String propertyType;
  final String addressLine1;
  final String city;
  final String state;
  final String? postalCode;
  final String country;
  final String? description;
  final String status;
  final num? totalAreaSqft;
  final String? measurementUnit;
  final num? availableAreaSqft;
  final num? leasedAreaSqft;
  final String? powerAvailability;
  final String? loadingFacilities;

  factory PropertyModel.fromJson(Map<String, dynamic> json) {
    final wh = json['warehouseSummary'] as Map<String, dynamic>?;
    final whDetails = json['warehouseDetails'] as Map<String, dynamic>?;
    return PropertyModel(
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'RESIDENTIAL',
      propertyType: ((json['propertySubtype'] ?? json['propertyType']) as String?) ?? '',
      addressLine1: (json['addressLine1'] as String?) ?? '',
      city: (json['city'] as String?) ?? '',
      state: (json['state'] as String?) ?? '',
      postalCode: json['postalCode'] as String?,
      country: (json['country'] as String?) ?? 'IN',
      description: json['description'] as String?,
      status: (json['status'] as String?) ?? 'ACTIVE',
      totalAreaSqft: (json['totalAreaSqft'] ?? json['totalAreaValue'] ?? wh?['totalArea'] ?? whDetails?['totalArea']) as num?,
      measurementUnit: (json['totalAreaUnit'] ?? wh?['measurementUnit'] ?? whDetails?['measurementUnit']) as String?,
      availableAreaSqft: (wh?['availableArea'] ?? whDetails?['availableArea']) as num?,
      leasedAreaSqft: (wh?['leasedArea'] ?? whDetails?['leasedArea']) as num?,
      powerAvailability: whDetails?['powerAvailability'] as String?,
      loadingFacilities: whDetails?['loadingUnloadingFacilities'] as String?,
    );
  }
}

@immutable
class UnitModel {
  const UnitModel({
    required this.id,
    required this.propertyId,
    required this.unitNumber,
    required this.occupancyStatus,
    required this.monthlyRentPaise,
    required this.securityDepositPaise,
    this.electricityRatePaise = 0,
    this.maintenanceChargePaise = 0,
    this.occupancyCapacity = 1,
    this.isDivisible = false,
    this.commercialUsageCategory,
    this.description,
    this.floor,
    this.areaSqft,
    this.areaUnit,
    this.activeInvitationCode,
  });

  final String id;
  final String propertyId;
  final String unitNumber;
  final String occupancyStatus;
  final int monthlyRentPaise;
  final int securityDepositPaise;
  final int electricityRatePaise;
  final int maintenanceChargePaise;
  final int occupancyCapacity;
  final bool isDivisible;
  final String? commercialUsageCategory;
  final String? description;
  final String? floor;
  final num? areaSqft;
  final String? areaUnit;
  final String? activeInvitationCode;

  factory UnitModel.fromJson(Map<String, dynamic> json) {
    return UnitModel(
      id: (json['id'] as String?) ?? '',
      propertyId: (json['propertyId'] as String?) ?? '',
      unitNumber: ((json['unitCode'] ?? json['unitNumber']) as String?) ?? '',
      occupancyStatus: (json['occupancyStatus'] as String?) ?? 'VACANT',
      monthlyRentPaise: (json['monthlyRentPaise'] as num?)?.toInt() ?? 0,
      securityDepositPaise: (json['securityDepositPaise'] as num?)?.toInt() ?? 0,
      electricityRatePaise: (json['electricityRatePaise'] as num?)?.toInt() ?? 0,
      maintenanceChargePaise: (json['maintenanceChargePaise'] as num?)?.toInt() ?? 0,
      occupancyCapacity: (json['occupancyCapacity'] as num?)?.toInt() ?? 1,
      isDivisible: json['isDivisible'] == true || json['isDivisible'] == 1,
      commercialUsageCategory: json['commercialUsageCategory'] as String?,
      description: json['description'] as String?,
      floor: (json['floorLabel'] ?? json['floor']) as String?,
      areaSqft: (json['areaValue'] ?? json['areaSqft']) as num?,
      areaUnit: json['areaUnit'] as String?,
      activeInvitationCode: json['activeInvitationCode'] as String?,
    );
  }
}

@immutable
class TenancyModel {
  const TenancyModel({
    required this.id,
    required this.propertyId,
    required this.unitId,
    required this.status,
    required this.joiningDate,
    required this.monthlyRentPaise,
    required this.securityDepositPaise,
    this.tenantId,
    this.tenantEmail,
    this.tenantPhone,
    this.leaseStartDate,
    this.leaseEndDate,
    this.billingDayOfMonth,
    this.moveOutDate,
    this.nextDueDate,
    this.propertyName,
    this.unitNumber,
    this.tenantName,
  });

  final String id;
  final String propertyId;
  final String unitId;
  final String status;
  final String joiningDate;
  final int monthlyRentPaise;
  final int securityDepositPaise;
  final String? tenantId;
  final String? tenantEmail;
  final String? tenantPhone;
  final String? leaseStartDate;
  final String? leaseEndDate;
  final int? billingDayOfMonth;
  final String? moveOutDate;
  final String? nextDueDate;
  final String? propertyName;
  final String? unitNumber;
  final String? tenantName;

  factory TenancyModel.fromJson(Map<String, dynamic> json) {
    final tenantObj = json['tenant'] as Map<String, dynamic>?;
    final unitObj = json['unit'] as Map<String, dynamic>?;
    final propObj = json['property'] as Map<String, dynamic>?;
    return TenancyModel(
      id: (json['id'] as String?) ?? '',
      propertyId: ((json['propertyId'] ?? propObj?['id']) as String?) ?? '',
      unitId: ((json['unitId'] ?? unitObj?['id']) as String?) ?? '',
      status: (json['status'] as String?) ?? '',
      joiningDate: (json['joiningDate'] as String?) ?? '',
      monthlyRentPaise: (json['monthlyRentPaise'] as num?)?.toInt() ?? 0,
      securityDepositPaise: (json['securityDepositPaise'] as num?)?.toInt() ?? 0,
      tenantId: (json['tenantId'] ?? tenantObj?['id']) as String?,
      tenantEmail: (json['tenantEmail'] ?? tenantObj?['email']) as String?,
      tenantPhone: (json['tenantPhone'] ?? tenantObj?['phone']) as String?,
      leaseStartDate: json['leaseStartDate'] as String?,
      leaseEndDate: json['leaseEndDate'] as String?,
      billingDayOfMonth: (json['billingDayOfMonth'] as num?)?.toInt(),
      moveOutDate: json['moveOutDate'] as String?,
      nextDueDate: json['nextDueDate'] as String?,
      propertyName: (json['propertyName'] ?? propObj?['name']) as String?,
      unitNumber: (json['unitCode'] ?? json['unitNumber'] ?? unitObj?['unitCode']) as String?,
      tenantName: (json['tenantName'] ?? tenantObj?['fullName']) as String?,
    );
  }
}

@immutable
class BillModel {
  const BillModel({
    required this.id,
    required this.billNumber,
    required this.dueDate,
    required this.status,
    required this.totalAmountPaise,
    required this.paidAmountPaise,
    required this.outstandingAmountPaise,
    this.propertyName,
    this.unitNumber,
    this.tenantName,
  });

  final String id;
  final String billNumber;
  final String dueDate;
  final String status;
  final int totalAmountPaise;
  final int paidAmountPaise;
  final int outstandingAmountPaise;
  final String? propertyName;
  final String? unitNumber;
  final String? tenantName;

  factory BillModel.fromJson(Map<String, dynamic> json) {
    return BillModel(
      id: (json['id'] as String?) ?? '',
      billNumber: (json['billNumber'] as String?) ?? '',
      dueDate: (json['dueDate'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'DRAFT',
      totalAmountPaise: (json['totalAmountPaise'] as num?)?.toInt() ?? 0,
      paidAmountPaise: (json['paidAmountPaise'] as num?)?.toInt() ?? 0,
      outstandingAmountPaise: ((json['balancePaise'] ?? json['outstandingAmountPaise']) as num?)?.toInt() ?? 0,
      propertyName: json['propertyName'] as String?,
      unitNumber: (json['unitCode'] ?? json['unitNumber']) as String?,
      tenantName: json['tenantName'] as String?,
    );
  }
}

@immutable
class PaymentModel {
  const PaymentModel({
    required this.id,
    required this.billId,
    required this.amountPaise,
    required this.paymentMode,
    required this.paymentChannel,
    required this.verificationStatus,
    this.paidAt,
    this.createdAt,
    this.billNumber,
    this.tenantName,
    this.receiptNumber,
    this.isDemoMode = false,
  });

  final String id;
  final String billId;
  final int amountPaise;
  final String paymentMode;
  final String paymentChannel;
  final String verificationStatus;
  final String? paidAt;
  final String? createdAt;
  final String? billNumber;
  final String? tenantName;
  final String? receiptNumber;
  final bool isDemoMode;

  factory PaymentModel.fromJson(Map<String, dynamic> json) {
    return PaymentModel(
      id: (json['id'] as String?) ?? '',
      billId: (json['billId'] as String?) ?? '',
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
      paymentMode: ((json['paymentMethod'] ?? json['paymentMode']) as String?) ?? '',
      paymentChannel: ((json['paymentSource'] ?? json['paymentChannel']) as String?) ?? '',
      verificationStatus: ((json['status'] ?? json['verificationStatus']) as String?) ?? 'PENDING',
      paidAt: json['paidAt'] as String?,
      createdAt: json['createdAt'] as String?,
      billNumber: json['billNumber'] as String?,
      tenantName: json['tenantName'] as String?,
      receiptNumber: json['receiptNumber'] as String?,
      isDemoMode: json['isDemoMode'] == true || json['provider'] == 'DEMO',
    );
  }
}

@immutable
class DepositTransactionModel {
  const DepositTransactionModel({
    required this.id,
    required this.transactionType,
    required this.amountPaise,
    required this.description,
    required this.createdAt,
    this.paymentMethod,
  });

  final String id;
  final String transactionType;
  final int amountPaise;
  final String description;
  final String createdAt;
  final String? paymentMethod;

  factory DepositTransactionModel.fromJson(Map<String, dynamic> json) {
    return DepositTransactionModel(
      id: (json['id'] as String?) ?? '',
      transactionType: (json['transactionType'] as String?) ?? '',
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
      description: (json['description'] as String?) ?? '',
      createdAt: (json['createdAt'] as String?) ?? '',
      paymentMethod: json['paymentMethod'] as String?,
    );
  }
}

@immutable
class DepositModel {
  const DepositModel({
    required this.id,
    required this.expectedAmountPaise,
    required this.heldAmountPaise,
    required this.deductedAmountPaise,
    required this.refundedAmountPaise,
    required this.availableHeldPaise,
    required this.status,
    this.propertyName,
    this.unitNumber,
    this.tenantName,
    this.transactions = const [],
  });

  final String id;
  final int expectedAmountPaise;
  final int heldAmountPaise;
  final int deductedAmountPaise;
  final int refundedAmountPaise;
  final int availableHeldPaise;
  final String status;
  final String? propertyName;
  final String? unitNumber;
  final String? tenantName;
  final List<DepositTransactionModel> transactions;

  factory DepositModel.fromJson(Map<String, dynamic> json) {
    final held = (json['heldAmountPaise'] as num?)?.toInt() ?? 0;
    final ded = (json['deductedAmountPaise'] as num?)?.toInt() ?? 0;
    final ref = (json['refundedAmountPaise'] as num?)?.toInt() ?? 0;
    final rawTx = (json['transactions'] as List<dynamic>?) ?? const [];
    return DepositModel(
      id: (json['id'] as String?) ?? '',
      expectedAmountPaise: (json['expectedAmountPaise'] as num?)?.toInt() ?? 0,
      heldAmountPaise: held,
      deductedAmountPaise: ded,
      refundedAmountPaise: ref,
      availableHeldPaise: (json['availableHeldPaise'] as num?)?.toInt() ?? (held - ded - ref).clamp(0, held),
      status: (json['status'] as String?) ?? '',
      propertyName: json['propertyName'] as String?,
      unitNumber: (json['unitCode'] ?? json['unitNumber']) as String?,
      tenantName: json['tenantName'] as String?,
      transactions: rawTx.map((e) => DepositTransactionModel.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

@immutable
class ExpenseCategoryModel {
  const ExpenseCategoryModel({
    required this.id,
    required this.code,
    required this.name,
  });

  final String id;
  final String code;
  final String name;

  factory ExpenseCategoryModel.fromJson(Map<String, dynamic> json) {
    return ExpenseCategoryModel(
      id: (json['id'] as String?) ?? '',
      code: (json['code'] as String?) ?? '',
      name: (json['name'] as String?) ?? '',
    );
  }
}

@immutable
class ExpenseModel {
  const ExpenseModel({
    required this.id,
    required this.categoryId,
    required this.amountPaise,
    required this.expenseDate,
    required this.paymentMethod,
    required this.description,
    this.propertyId,
    this.propertyName,
    this.unitCode,
    this.categoryName,
  });

  final String id;
  final String categoryId;
  final int amountPaise;
  final String expenseDate;
  final String paymentMethod;
  final String description;
  final String? propertyId;
  final String? propertyName;
  final String? unitCode;
  final String? categoryName;

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: (json['id'] as String?) ?? '',
      categoryId: (json['categoryId'] as String?) ?? '',
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
      expenseDate: (json['expenseDate'] as String?) ?? '',
      paymentMethod: (json['paymentMethod'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      propertyId: json['propertyId'] as String?,
      propertyName: json['propertyName'] as String?,
      unitCode: json['unitCode'] as String?,
      categoryName: json['categoryName'] as String?,
    );
  }
}

@immutable
class MaintenanceCommentModel {
  const MaintenanceCommentModel({
    required this.id,
    required this.authorRole,
    required this.message,
    required this.createdAt,
  });

  final String id;
  final String authorRole;
  final String message;
  final String createdAt;

  factory MaintenanceCommentModel.fromJson(Map<String, dynamic> json) {
    return MaintenanceCommentModel(
      id: (json['id'] as String?) ?? '',
      authorRole: ((json['authorRole'] ?? json['senderRole']) as String?) ?? 'USER',
      message: ((json['message'] ?? json['body']) as String?) ?? '',
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

@immutable
class MaintenanceModel {
  const MaintenanceModel({
    required this.id,
    required this.title,
    required this.category,
    required this.priority,
    required this.description,
    required this.status,
    required this.createdAt,
    this.propertyName,
    this.unitCode,
    this.tenantName,
    this.comments = const [],
  });

  final String id;
  final String title;
  final String category;
  final String priority;
  final String description;
  final String status;
  final String createdAt;
  final String? propertyName;
  final String? unitCode;
  final String? tenantName;
  final List<MaintenanceCommentModel> comments;

  factory MaintenanceModel.fromJson(Map<String, dynamic> json) {
    final rawComments = (json['activityHistory'] as List<dynamic>?) ?? (json['comments'] as List<dynamic>?) ?? const [];
    return MaintenanceModel(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      category: (json['category'] as String?) ?? '',
      priority: (json['priority'] as String?) ?? 'MEDIUM',
      description: (json['description'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'NEW',
      createdAt: (json['createdAt'] as String?) ?? '',
      propertyName: json['propertyName'] as String?,
      unitCode: json['unitCode'] as String?,
      tenantName: json['tenantName'] as String?,
      comments: rawComments.map((e) => MaintenanceCommentModel.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

@immutable
class ConversationModel {
  const ConversationModel({
    required this.id,
    required this.tenancyId,
    required this.subject,
    this.ownerName,
    this.tenantName,
    this.unreadCount = 0,
    this.lastMessageAt,
  });

  final String id;
  final String? tenancyId;
  final String subject;
  final String? ownerName;
  final String? tenantName;
  final int unreadCount;
  final String? lastMessageAt;

  factory ConversationModel.fromJson(Map<String, dynamic> json) {
    return ConversationModel(
      id: (json['id'] as String?) ?? '',
      tenancyId: json['tenancyId'] as String?,
      subject: (json['subject'] as String?) ?? 'Tenancy Discussion',
      ownerName: json['ownerName'] as String?,
      tenantName: json['tenantName'] as String?,
      unreadCount: (json['unreadCount'] as num?)?.toInt() ?? 0,
      lastMessageAt: json['lastMessageAt'] as String?,
    );
  }
}

@immutable
class MessageModel {
  const MessageModel({
    required this.id,
    required this.senderRole,
    required this.body,
    required this.createdAt,
  });

  final String id;
  final String senderRole;
  final String body;
  final String createdAt;

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: (json['id'] as String?) ?? '',
      senderRole: (json['senderRole'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      createdAt: (json['createdAt'] as String?) ?? '',
    );
  }
}

@immutable
class GatewayAccountModel {
  const GatewayAccountModel({
    required this.id,
    required this.provider,
    required this.accountHolderName,
    required this.onboardingStatus,
    required this.settlementStatus,
    required this.isGatewayVerified,
    this.bankAccountLast4,
    this.bankIfsc,
    this.bankName,
    this.upiId,
  });

  final String id;
  final String provider;
  final String accountHolderName;
  final String onboardingStatus;
  final String settlementStatus;
  final bool isGatewayVerified;
  final String? bankAccountLast4;
  final String? bankIfsc;
  final String? bankName;
  final String? upiId;

  factory GatewayAccountModel.fromJson(Map<String, dynamic> json) {
    return GatewayAccountModel(
      id: (json['id'] as String?) ?? '',
      provider: ((json['provider'] ?? json['gatewayProvider']) as String?) ?? '',
      accountHolderName: (json['accountHolderName'] as String?) ?? '',
      onboardingStatus: (json['onboardingStatus'] as String?) ?? 'PENDING',
      settlementStatus: (json['settlementStatus'] as String?) ?? 'INACTIVE',
      isGatewayVerified: json['isGatewayVerified'] == true,
      bankAccountLast4: json['bankAccountLast4'] as String?,
      bankIfsc: (json['bankIfsc'] ?? json['ifscCode']) as String?,
      bankName: json['bankName'] as String?,
      upiId: json['upiId'] as String?,
    );
  }
}

@immutable
class SettlementRecordModel {
  const SettlementRecordModel({
    required this.id,
    required this.netAmountPaise,
    required this.grossAmountPaise,
    required this.status,
    required this.provider,
    this.settledAt,
  });

  final String id;
  final int netAmountPaise;
  final int grossAmountPaise;
  final String status;
  final String provider;
  final String? settledAt;

  factory SettlementRecordModel.fromJson(Map<String, dynamic> json) {
    return SettlementRecordModel(
      id: (json['id'] as String?) ?? '',
      netAmountPaise: (json['netAmountPaise'] as num?)?.toInt() ?? 0,
      grossAmountPaise: (json['grossAmountPaise'] as num?)?.toInt() ?? 0,
      status: (json['status'] as String?) ?? '',
      provider: (json['provider'] as String?) ?? '',
      settledAt: json['settledAt'] as String?,
    );
  }
}

@immutable
class DocumentModel {
  const DocumentModel({
    required this.id,
    required this.fileName,
    required this.documentCategory,
    required this.isSensitive,
    required this.createdAt,
    this.mimeType,
    this.sizeBytes,
    this.propertyId,
    this.tenancyId,
  });

  final String id;
  final String fileName;
  final String documentCategory;
  final bool isSensitive;
  final String createdAt;
  final String? mimeType;
  final int? sizeBytes;
  final String? propertyId;
  final String? tenancyId;

  factory DocumentModel.fromJson(Map<String, dynamic> json) {
    return DocumentModel(
      id: (json['id'] as String?) ?? '',
      fileName: ((json['originalFilename'] ?? json['fileName']) as String?) ?? 'Document',
      documentCategory: ((json['category'] ?? json['documentCategory']) as String?) ?? '',
      isSensitive: json['isSensitive'] == true || json['isSensitive'] == 1,
      createdAt: (json['createdAt'] as String?) ?? '',
      mimeType: json['mimeType'] as String?,
      sizeBytes: (json['sizeBytes'] as num?)?.toInt(),
      propertyId: json['propertyId'] as String?,
      tenancyId: json['tenancyId'] as String?,
    );
  }
}

@immutable
class NotificationModel {
  const NotificationModel({
    required this.id,
    required this.title,
    required this.body,
    required this.isRead,
    required this.createdAt,
    this.category,
    this.entityType,
    this.entityId,
  });

  final String id;
  final String title;
  final String body;
  final bool isRead;
  final String createdAt;
  final String? category;
  final String? entityType;
  final String? entityId;

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: (json['id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '',
      body: (json['body'] as String?) ?? '',
      isRead: json['isRead'] == true || json['isRead'] == 1,
      createdAt: (json['createdAt'] as String?) ?? '',
      category: json['category'] as String?,
      entityType: json['entityType'] as String?,
      entityId: json['entityId'] as String?,
    );
  }
}

@immutable
class SessionModel {
  const SessionModel({
    required this.id,
    required this.devicePlatform,
    required this.isCurrent,
    required this.createdAt,
    required this.expiresAt,
    this.deviceName,
    this.ipAddress,
  });

  final String id;
  final String devicePlatform;
  final bool isCurrent;
  final String createdAt;
  final String expiresAt;
  final String? deviceName;
  final String? ipAddress;

  factory SessionModel.fromJson(Map<String, dynamic> json) {
    return SessionModel(
      id: (json['id'] as String?) ?? '',
      devicePlatform: (json['devicePlatform'] as String?) ?? 'API',
      isCurrent: json['isCurrent'] == true,
      createdAt: (json['createdAt'] as String?) ?? '',
      expiresAt: (json['expiresAt'] as String?) ?? '',
      deviceName: json['deviceName'] as String?,
      ipAddress: json['ipAddress'] as String?,
    );
  }
}

@immutable
class SupportTicketModel {
  const SupportTicketModel({
    required this.id,
    required this.subject,
    required this.description,
    required this.category,
    required this.priority,
    required this.status,
    required this.createdAt,
    this.adminNotes,
  });

  final String id;
  final String subject;
  final String description;
  final String category;
  final String priority;
  final String status;
  final String createdAt;
  final String? adminNotes;

  factory SupportTicketModel.fromJson(Map<String, dynamic> json) {
    return SupportTicketModel(
      id: (json['id'] as String?) ?? '',
      subject: (json['subject'] as String?) ?? '',
      description: (json['description'] as String?) ?? '',
      category: (json['category'] as String?) ?? 'GENERAL',
      priority: (json['priority'] as String?) ?? 'MEDIUM',
      status: (json['status'] as String?) ?? 'OPEN',
      createdAt: (json['createdAt'] as String?) ?? '',
      adminNotes: json['adminNotes'] as String?,
    );
  }
}

@immutable
class BillItemModel {
  const BillItemModel({
    required this.id,
    required this.itemType,
    required this.description,
    required this.quantity,
    required this.unitRatePaise,
    required this.amountPaise,
  });

  final String id;
  final String itemType;
  final String description;
  final num quantity;
  final int unitRatePaise;
  final int amountPaise;

  factory BillItemModel.fromJson(Map<String, dynamic> json) {
    return BillItemModel(
      id: (json['id'] as String?) ?? '',
      itemType: (json['itemType'] as String?) ?? 'EXTRA_CHARGE',
      description: (json['description'] as String?) ?? '',
      quantity: (json['quantity'] as num?) ?? 1,
      unitRatePaise: (json['unitRatePaise'] as num?)?.toInt() ?? 0,
      amountPaise: (json['amountPaise'] as num?)?.toInt() ?? 0,
    );
  }
}

@immutable
class BillDetailModel {
  const BillDetailModel({
    required this.bill,
    required this.billingPeriodStart,
    required this.billingPeriodEnd,
    required this.subtotalPaise,
    required this.taxPaise,
    required this.discountPaise,
    required this.previousOutstandingPaise,
    required this.items,
    required this.payments,
  });

  final BillModel bill;
  final String billingPeriodStart;
  final String billingPeriodEnd;
  final int subtotalPaise;
  final int taxPaise;
  final int discountPaise;
  final int previousOutstandingPaise;
  final List<BillItemModel> items;
  final List<PaymentModel> payments;

  factory BillDetailModel.fromJson(Map<String, dynamic> json) {
    final rawItems = (json['items'] as List<dynamic>?) ?? const [];
    final rawPayments = (json['payments'] as List<dynamic>?) ?? const [];
    return BillDetailModel(
      bill: BillModel.fromJson(json),
      billingPeriodStart: (json['billingPeriodStart'] as String?) ?? '',
      billingPeriodEnd: (json['billingPeriodEnd'] as String?) ?? '',
      subtotalPaise: (json['subtotalPaise'] as num?)?.toInt() ?? 0,
      taxPaise: (json['taxPaise'] as num?)?.toInt() ?? 0,
      discountPaise: (json['discountPaise'] as num?)?.toInt() ?? 0,
      previousOutstandingPaise: (json['previousOutstandingPaise'] as num?)?.toInt() ?? 0,
      items: rawItems.map((e) => BillItemModel.fromJson(e as Map<String, dynamic>)).toList(),
      payments: rawPayments.map((e) => PaymentModel.fromJson(e as Map<String, dynamic>)).toList(),
    );
  }
}

@immutable
class ElectricityMeterModel {
  const ElectricityMeterModel({
    required this.id,
    required this.unitId,
    required this.meterNumber,
    required this.label,
    required this.ratePerUnitPaise,
    this.unitCode,
    this.propertyName,
  });

  final String id;
  final String unitId;
  final String meterNumber;
  final String label;
  final int ratePerUnitPaise;
  final String? unitCode;
  final String? propertyName;

  factory ElectricityMeterModel.fromJson(Map<String, dynamic> json) {
    return ElectricityMeterModel(
      id: (json['id'] as String?) ?? '',
      unitId: (json['unitId'] as String?) ?? '',
      meterNumber: (json['meterNumber'] as String?) ?? '',
      label: (json['label'] as String?) ?? 'Main Meter',
      ratePerUnitPaise: (json['ratePerUnitPaise'] as num?)?.toInt() ?? 0,
      unitCode: json['unitCode'] as String?,
      propertyName: json['propertyName'] as String?,
    );
  }
}

@immutable
class MeterReadingModel {
  const MeterReadingModel({
    required this.id,
    required this.readingDate,
    required this.previousReading,
    required this.currentReading,
    required this.unitsConsumed,
    required this.ratePerUnitPaise,
    required this.totalChargePaise,
  });

  final String id;
  final String readingDate;
  final num previousReading;
  final num currentReading;
  final num unitsConsumed;
  final int ratePerUnitPaise;
  final int totalChargePaise;

  factory MeterReadingModel.fromJson(Map<String, dynamic> json) {
    return MeterReadingModel(
      id: (json['id'] as String?) ?? '',
      readingDate: (json['readingDate'] as String?) ?? '',
      previousReading: (json['previousReading'] as num?) ?? 0,
      currentReading: (json['currentReading'] as num?) ?? 0,
      unitsConsumed: (json['unitsConsumed'] as num?) ?? 0,
      ratePerUnitPaise: (json['ratePerUnitPaise'] as num?)?.toInt() ?? 0,
      totalChargePaise: (json['totalChargePaise'] as num?)?.toInt() ?? 0,
    );
  }
}
