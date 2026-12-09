class CrmLeadModel {
  final String id;
  final String? leadCode;
  final String name;
  final String phone;
  final String? email;
  final String? panNumber;
  final String? city;
  final String type; // e.g. "Used Car Loan", "New Car Loan"
  final String rawLoanType; // e.g. "USED_CAR_LOAN"
  final String? carName;
  final String? regNo;
  final String? carBrand;
  final double? amount;
  final double? monthlyIncome;
  final double? disbursedAmount;
  final String? disbursedDate;
  final String status; // e.g. "In Bank Login", "Disbursed", "New"
  final String rawStatus; // e.g. "SENT_TO_BANK", "DISBURSED"
  final String leadSource; // e.g. "manual", "enquiry", "callback"
  final String? assignedTo;
  final String? sourcingManager;
  final String? dealerName;
  final String? nextCallDate;
  final String? followupCreatedAt;
  final String? updatedAt;
  final String? bankName;
  final String? employmentType;
  final String? caseType;
  final String? rtoAgent;
  final String? rtoManager;
  final String? rtoDocsStatus;
  final String? leadMovedBy;
  final String? accountsStatus;
  final String? remarks;
  final String createdAt;

  CrmLeadModel({
    required this.id,
    this.leadCode,
    required this.name,
    required this.phone,
    this.email,
    this.panNumber,
    this.city,
    required this.type,
    this.rawLoanType = '',
    this.carName,
    this.regNo,
    this.carBrand,
    this.amount,
    this.monthlyIncome,
    this.disbursedAmount,
    this.disbursedDate,
    required this.status,
    this.rawStatus = '',
    this.leadSource = '',
    this.assignedTo,
    this.sourcingManager,
    this.dealerName,
    this.nextCallDate,
    this.followupCreatedAt,
    this.updatedAt,
    this.bankName,
    this.employmentType,
    this.caseType,
    this.rtoAgent,
    this.rtoManager,
    this.rtoDocsStatus,
    this.leadMovedBy,
    this.accountsStatus,
    this.remarks,
    required this.createdAt,
  });

  static String? _extractStaffName(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) {
      final s = (raw['full_name'] ??
              raw['name'] ??
              raw['dealer_name'] ??
              raw['username'] ??
              '')
          .toString()
          .trim();
      return (s.isNotEmpty && s.toLowerCase() != 'null') ? s : null;
    }
    final s = raw.toString().trim();
    return (s.isNotEmpty && s.toLowerCase() != 'null') ? s : null;
  }

  static String? _cleanNullable(dynamic raw) {
    if (raw == null) return null;
    final s = raw.toString().trim();
    return (s.isNotEmpty && s.toLowerCase() != 'null') ? s : null;
  }

  factory CrmLeadModel.fromJson(Map<String, dynamic> json) {
    // 1. Extract Customer Info
    final customer = json['customer'] is Map
        ? json['customer'] as Map<String, dynamic>
        : null;
    final name = customer?['full_name'] ??
        json['applicant_name'] ??
        json['name'] ??
        json['customer_name'] ??
        'Customer';
    final phone = customer?['phone_number'] ??
        json['phone_number'] ??
        json['phone'] ??
        json['mobile'] ??
        '';
    final email = customer?['email'] ?? json['email'];
    final pan = customer?['pan_number'] ?? json['pan_number'];

    // 2. Extract Financials
    final financials = json['financials'] is Map
        ? json['financials'] as Map<String, dynamic>
        : null;
    final amountVal = financials?['required_loan_amount'] ??
        json['required_loan_amount'] ??
        financials?['disbursed_amount'] ??
        json['amount'] ??
        json['loan_amount'];
    final amount = double.tryParse(amountVal?.toString() ?? '0');
    final monthlyIncome = double.tryParse(
        (financials?['monthly_income'] ?? json['monthly_income'])?.toString() ??
            '0');
    final disbursedAmount = double.tryParse((financials?['disbursed_amount'] ??
                json['disbursal_loan_amount'] ??
                json['disbursed_amount'])
            ?.toString() ??
        '0');
    final disbursedDate = financials?['disbursed_date']?.toString();

    // 3. Extract Car Info
    final car = json['car'] is Map
        ? json['car'] as Map<String, dynamic>
        : (json['vehicle'] is Map
            ? json['vehicle'] as Map<String, dynamic>
            : null);
    final carName = car?['car_name'] ?? json['car_name'] ?? json['model_name'];
    final regNo = car?['registration_number'] ??
        json['reg_no'] ??
        json['registration_number'];
    final carBrand = car?['brand']?.toString();

    // 4. Extract Staff / Agents / Dealer
    final assignedTo = _extractStaffName(json['assigned_officer']) ??
        _extractStaffName(json['assigned_to']) ??
        _cleanNullable(json['partner_name']);

    final sourcingManager = _extractStaffName(json['sourcing_manager']);
    final dealerName = _extractStaffName(json['dealer']) ??
        _cleanNullable(json['dealer_name']);
    final rtoAgent = _extractStaffName(json['rto_agent']);
    final rtoManager = _extractStaffName(json['rto_manager'] ?? json['mgr']);
    final leadMovedBy =
        _extractStaffName(json['lead_moved_by'] ?? json['moved_by']);

    // 5. Followup / Remarks / Bank / Status Sub-details
    final followup = json['latest_followup'] is Map
        ? json['latest_followup'] as Map<String, dynamic>
        : null;
    final sentToBank = json['sent_to_bank'] is Map
        ? json['sent_to_bank'] as Map<String, dynamic>
        : null;
    final remarks = followup?['remark'] ??
        followup?['remarks'] ??
        json['remarks'] ??
        json['note'];
    final nextCallDate = _cleanNullable(followup?['next_call_date'] ??
        followup?['next_followup_date'] ??
        json['next_call_date']);
    final followupCreatedAt = _cleanNullable(followup?['created_at']);
    final updatedAt = _cleanNullable(json['updated_at_human'] ??
        json['updated_at'] ??
        followup?['created_at']);
    final bankName = _cleanNullable(sentToBank?['bank_name'] ??
        followup?['bank_name'] ??
        json['bank_name']);
    final employmentType =
        _cleanNullable(customer?['employment_type'] ?? json['employment_type']);
    final caseType =
        _cleanNullable(json['case_type'] ?? json['limit_case_label']);
    final rtoDocsStatus = _cleanNullable(json['rto_docs_status']);
    final accountsStatus = _cleanNullable(json['accounts_status']);

    // 6. Types & Statuses
    final rawLoanType =
        (json['loan_type'] ?? json['type'] ?? 'USED_CAR_LOAN').toString();
    final rawStatus =
        (json['lead_status'] ?? json['status'] ?? 'NEW_LEAD').toString();
    final statusLabel = json['status_label']?.toString().trim() ?? '';
    final leadSource =
        (json['lead_sourse'] ?? json['lead_source'] ?? json['source'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

    return CrmLeadModel(
      id: json['id']?.toString() ?? '',
      leadCode: json['lead_id']?.toString(),
      name: name.toString(),
      phone: phone.toString(),
      email: email?.toString(),
      panNumber: pan?.toString(),
      city: _cleanNullable(customer?['city'] ??
          json['city'] ??
          json['location'] ??
          json['state']),
      type: json['loan_type_label']?.toString().trim().isNotEmpty == true
          ? json['loan_type_label'].toString().trim()
          : _beautifyLoanType(rawLoanType),
      rawLoanType: rawLoanType,
      carName: carName?.toString(),
      regNo: regNo?.toString(),
      carBrand: carBrand,
      amount: amount,
      monthlyIncome: monthlyIncome,
      disbursedAmount: disbursedAmount,
      disbursedDate: disbursedDate,
      status: statusLabel.isNotEmpty ? statusLabel : _beautifyStatus(rawStatus),
      rawStatus: rawStatus,
      leadSource: leadSource,
      assignedTo: assignedTo,
      sourcingManager: sourcingManager,
      dealerName: dealerName,
      nextCallDate: nextCallDate,
      followupCreatedAt: followupCreatedAt,
      updatedAt: updatedAt,
      bankName: bankName,
      employmentType: employmentType,
      caseType: caseType,
      rtoAgent: rtoAgent,
      rtoManager: rtoManager,
      rtoDocsStatus: rtoDocsStatus,
      leadMovedBy: leadMovedBy,
      accountsStatus: accountsStatus,
      remarks: remarks?.toString(),
      createdAt: json['created_at']?.toString() ?? 'Recent',
    );
  }

  static String _beautifyLoanType(String type) {
    switch (type.toUpperCase()) {
      case 'USED_CAR_LOAN':
        return 'Used Car Loan';
      case 'NEW_CAR_LOAN':
        return 'New Car Loan';
      case 'BT_TOPUP_LOAN':
        return 'BT & Top-Up Loan';
      case 'CAR_LOAN_REFINANCE':
        return 'Car Loan Refinance';
      case 'PERSONAL_LOAN':
        return 'Personal Loan';
      case 'BUSINESS_LOAN':
        return 'Business Loan';
      case 'HOME_LOAN':
        return 'Home Loan';
      case 'LOAN_AGAINST_PROPERTIES':
        return 'Loan Against Property';
      default:
        return type.replaceAll('_', ' ');
    }
  }

  static String _beautifyStatus(String status) {
    switch (status.toUpperCase()) {
      case 'UNDER_PROCESS':
        return 'In Bank Login';
      case 'SENT_TO_BANK':
        return 'Sent to Bank';
      case 'APPROVED':
        return 'Approved';
      case 'DISBURSED':
        return 'Disbursed';
      case 'NEW_LEAD':
      case 'NEW':
        return 'New';
      case 'RTO_PROCESS':
        return 'RTO Process';
      case 'RTO_DONE':
        return 'RTO Done';
      case 'PAYMENT_CONFIRMATION':
        return 'Payment Requested';
      case 'PAYMENT_IN_PROCESS':
        return 'Payment In Process';
      case 'PAYMENT_DONE':
        return 'Payment Done';
      case 'CANCEL':
      case 'CANCELLED':
        return 'Cancelled';
      case 'REJECTED':
        return 'Rejected';
      default:
        return status.replaceAll('_', ' ');
    }
  }

  CrmLeadModel copyWith({
    String? status,
    String? remarks,
  }) {
    return CrmLeadModel(
      id: id,
      leadCode: leadCode,
      name: name,
      phone: phone,
      email: email,
      panNumber: panNumber,
      city: city,
      type: type,
      rawLoanType: rawLoanType,
      carName: carName,
      regNo: regNo,
      carBrand: carBrand,
      amount: amount,
      monthlyIncome: monthlyIncome,
      disbursedAmount: disbursedAmount,
      disbursedDate: disbursedDate,
      status: status ?? this.status,
      rawStatus: rawStatus,
      leadSource: leadSource,
      assignedTo: assignedTo,
      sourcingManager: sourcingManager,
      dealerName: dealerName,
      nextCallDate: nextCallDate,
      followupCreatedAt: followupCreatedAt,
      updatedAt: updatedAt,
      bankName: bankName,
      employmentType: employmentType,
      caseType: caseType,
      rtoAgent: rtoAgent,
      rtoManager: rtoManager,
      rtoDocsStatus: rtoDocsStatus,
      leadMovedBy: leadMovedBy,
      accountsStatus: accountsStatus,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt,
    );
  }
}
