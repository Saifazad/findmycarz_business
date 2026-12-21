class CrmLeadModel {
  final String id;
  final String? leadCode;
  final String name;
  final String phone;
  final String? email;
  final String? panNumber;
  final String? city;
  final String type; // e.g. "Used Car Loan", "New Car Loan"
  final bool hasExplicitLoanTypeLabel;
  final String rawLoanType; // e.g. "USED_CAR_LOAN"
  final String? loanSubType;
  final String? carName;
  final String? regNo;
  final String? carBrand;
  final double? amount;
  final double? monthlyIncome;
  final double? disbursedAmount;
  final double? recoveredAmount;
  final double? remainingRecovery;
  final bool? canViewDocuments;
  final bool? canEdit;
  final bool? canDelete;
  final bool? canStatus;
  final bool? canMove;
  final bool? canAssign;
  final bool? canAssignRto;
  final bool? canApproveLimitException;
  final bool? showRecoveredRemaining;
  final bool? showRcFop;
  final String? disbursedDate;
  final String? disbursedDaysAgo;
  final String status; // e.g. "In Bank Login", "Disbursed", "New"
  final String rawStatus; // e.g. "SENT_TO_BANK", "DISBURSED"
  final String leadSource; // e.g. "manual", "enquiry", "callback"
  final String? assignedTo;
  final String? sourcingManager;
  final String? dealerName;
  final String? lastCallDate;
  final String? nextCallDate;
  final String? followupCreatedAt;
  final String? updatedAt;
  final String? bankName;
  final String? bankBranch;
  final String? employmentType;
  final String? incomeSource;
  final String? caseType;
  final String? rtoAgent;
  final String? rtoManager;
  final String? rtoDocsStatus;
  final String? leadMovedBy;
  final String? accountsStatus;
  final bool? isPhoneVerified;
  final String? remarks;
  final String createdAt;
  final Map<String, dynamic>? rawJson;

  CrmLeadModel({
    required this.id,
    this.leadCode,
    required this.name,
    required this.phone,
    this.email,
    this.panNumber,
    this.city,
    required this.type,
    this.hasExplicitLoanTypeLabel = false,
    this.rawLoanType = '',
    this.loanSubType,
    this.carName,
    this.regNo,
    this.carBrand,
    this.amount,
    this.monthlyIncome,
    this.disbursedAmount,
    this.recoveredAmount,
    this.remainingRecovery,
    this.canViewDocuments,
    this.canEdit,
    this.canDelete,
    this.canStatus,
    this.canMove,
    this.canAssign,
    this.canAssignRto,
    this.canApproveLimitException,
    this.showRecoveredRemaining,
    this.showRcFop,
    this.disbursedDate,
    this.disbursedDaysAgo,
    required this.status,
    this.rawStatus = '',
    this.leadSource = '',
    this.assignedTo,
    this.sourcingManager,
    this.dealerName,
    this.lastCallDate,
    this.nextCallDate,
    this.followupCreatedAt,
    this.updatedAt,
    this.bankName,
    this.bankBranch,
    this.employmentType,
    this.incomeSource,
    this.caseType,
    this.rtoAgent,
    this.rtoManager,
    this.rtoDocsStatus,
    this.leadMovedBy,
    this.accountsStatus,
    this.isPhoneVerified,
    this.remarks,
    required this.createdAt,
    this.rawJson,
  });

  static String? _extractStaffName(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) {
      final s = (raw['full_name'] ??
              raw['name'] ??
              raw['dealer_name'] ??
              raw['company_name'] ??
              raw['dealership_name'] ??
              raw['city_name'] ??
              raw['location'] ??
              raw['area'] ??
              raw['title'] ??
              raw['label'] ??
              raw['status_label'] ??
              raw['status'] ??
              raw['value'] ??
              raw['text'] ??
              raw['display_name'] ??
              raw['username'] ??
              '')
          .toString()
          .trim();
      return (s.isNotEmpty && s.toLowerCase() != 'null') ? s : null;
    }
    final s = raw.toString().trim();
    return (s.isNotEmpty && s.toLowerCase() != 'null') ? s : null;
  }

  static String? _extractTextOrMap(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) return _extractStaffName(raw);
    return _cleanNullable(raw);
  }

  static String? _formatEnumOrLabel(dynamic raw) {
    final s = _extractTextOrMap(raw);
    if (s == null) return null;
    if (s.contains('_') && !s.contains(' ')) {
      return s
          .split('_')
          .where((p) => p.isNotEmpty)
          .map((p) =>
              '${p[0].toUpperCase()}${p.length > 1 ? p.substring(1).toLowerCase() : ''}')
          .join(' ');
    }
    return s;
  }

  static bool? _parseNullableBool(dynamic raw) {
    if (raw == null) return null;
    if (raw is bool) return raw;
    if (raw is num) return raw != 0;
    final s = raw.toString().trim().toLowerCase();
    if (s == 'true' || s == '1' || s == 'yes' || s == 'verified') return true;
    if (s == 'false' || s == '0' || s == 'no' || s == 'unverified')
      return false;
    return null;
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
    final rawDisbursed = double.tryParse((financials?['disbursed_amount'] ??
                json['disbursal_loan_amount'] ??
                json['disbursed_amount'])
            ?.toString() ??
        '0');
    final uiMap = json['ui'] is Map ? json['ui'] as Map : null;
    final permsMap =
        json['permissions'] is Map ? json['permissions'] as Map : null;
    final uiDisbursed = double.tryParse(
            (uiMap?['display_disbursed'] ?? uiMap?['disbursed_amount'])
                ?.toString() ??
            '0');
    final disbursedAmount =
        (rawDisbursed != null && rawDisbursed > 0) ? rawDisbursed : uiDisbursed;
    final disbursedDate = _cleanNullable(
      financials?['disbursed_date'] ??
          json['disbursed_date'] ??
          financials?['disbursed_at'] ??
          json['disbursed_at'],
    );
    final disbursedDaysAgo = _cleanNullable(
      json['disbursed_days_ago_label'] ??
          financials?['disbursed_days_ago_label'] ??
          financials?['disbursed_days_ago'] ??
          financials?['disbursed_days'] ??
          json['disbursed_days_ago'] ??
          json['disbursed_days'] ??
          json['disbursed_label'],
    );

    // 3. Extract Car Info
    final car = json['car'] is Map
        ? json['car'] as Map<String, dynamic>
        : (json['vehicle'] is Map
            ? json['vehicle'] as Map<String, dynamic>
            : null);
    final carName = car?['car_name'] ??
        _cleanNullable(uiMap?['vehicle_display_name']) ??
        json['vehicle_display_name'] ??
        json['vehicle_display'] ??
        json['custom_car_name'] ??
        json['car_name'] ??
        json['model_name'];
    final regNo = car?['registration_number'] ??
        uiMap?['vehicle_rc_number'] ??
        json['rc_number'] ??
        json['reg_no'] ??
        json['registration_number'];
    final carBrand = car?['brand']?.toString();

    // 4. Extract Staff / Agents / Dealer
    final rtoObj = json['rto'] is Map
        ? json['rto'] as Map<String, dynamic>
        : (json['rto_details'] is Map
            ? json['rto_details'] as Map<String, dynamic>
            : (json['rto_info'] is Map
                ? json['rto_info'] as Map<String, dynamic>
                : (json['rto_data'] is Map
                    ? json['rto_data'] as Map<String, dynamic>
                    : (json['rto_done'] is Map
                        ? json['rto_done'] as Map<String, dynamic>
                        : (json['rto_process'] is Map
                            ? json['rto_process'] as Map<String, dynamic>
                            : null)))));
    final pddObj = json['pdd'] is Map
        ? json['pdd'] as Map<String, dynamic>
        : (json['pdd_details'] is Map
            ? json['pdd_details'] as Map<String, dynamic>
            : null);
    final accountsObj = json['accounts'] is Map
        ? json['accounts'] as Map<String, dynamic>
        : (json['account_details'] is Map
            ? json['account_details'] as Map<String, dynamic>
            : (json['accounts_details'] is Map
                ? json['accounts_details'] as Map<String, dynamic>
                : (json['accounts_assignment'] is Map
                    ? json['accounts_assignment'] as Map<String, dynamic>
                    : (json['account'] is Map
                        ? json['account'] as Map<String, dynamic>
                        : (json['payout'] is Map
                            ? json['payout'] as Map<String, dynamic>
                            : null)))));

    final paymentObj =
        json['payment'] is Map ? json['payment'] as Map<String, dynamic> : null;

    final assignedTo = _extractStaffName(json['assigned_officer']) ??
        _extractStaffName(json['assigned_to']) ??
        _cleanNullable(json['partner_name']);

    final sourcingManager = _extractStaffName(json['sourcing_manager'] ??
        json['sourcing_manager_name'] ??
        json['sm_name'] ??
        uiMap?['sm_name']);
    final newCarDealer = json['new_car_dealer'] ?? uiMap?['new_car_dealer'];
    String? newCarDealerName;
    String? newCarDealerCity;
    if (newCarDealer is Map) {
      newCarDealerName = _cleanNullable(newCarDealer['showroom_name'] ?? newCarDealer['name']);
      newCarDealerCity = _cleanNullable(newCarDealer['city']);
    }
    final rawDealerName = newCarDealerName ??
        _extractStaffName(json['dealer']) ??
        _cleanNullable(json['dealer_name']);
    final dealerCity = newCarDealerCity ?? _cleanNullable(json['city']);
    final dealerName = (rawDealerName != null &&
            dealerCity != null &&
            !rawDealerName.toLowerCase().contains(dealerCity.toLowerCase()))
        ? '$rawDealerName ($dealerCity)'
        : rawDealerName;
    final rtoAgentMap = json['rto_agent'] is Map
        ? json['rto_agent'] as Map<String, dynamic>
        : null;
    final rtoAgent = _extractStaffName(json['rto_agent'] ??
        json['rto_agent_name'] ??
        rtoObj?['rto_agent_name'] ??
        rtoObj?['rto_agent'] ??
        rtoObj?['agent'] ??
        rtoObj?['agent_name']);
    final rtoManager = _extractStaffName(json['rto_manager'] ??
        json['rto_manager_name'] ??
        json['rto_mgr'] ??
        json['mgr'] ??
        json['mgr_name'] ??
        json['manager'] ??
        json['manager_name'] ??
        json['rto_head'] ??
        json['rto_supervisor'] ??
        json['rto_coordinator'] ??
        json['rto_incharge'] ??
        json['rto_officer'] ??
        json['rto_handler'] ??
        json['rto_assigned_by'] ??
        json['rto_moved_by'] ??
        json['assigned_manager'] ??
        json['reporting_manager'] ??
        rtoObj?['rto_manager_name'] ??
        rtoObj?['rto_manager'] ??
        rtoObj?['manager'] ??
        rtoObj?['manager_name'] ??
        rtoObj?['mgr'] ??
        rtoObj?['mgr_name'] ??
        rtoObj?['rto_mgr'] ??
        rtoObj?['assigned_by'] ??
        rtoObj?['supervisor'] ??
        rtoAgentMap?['manager'] ??
        rtoAgentMap?['parent'] ??
        rtoAgentMap?['reporting_manager']);
    final leadMovedBy =
        _extractStaffName(json['lead_moved_by'] ?? json['moved_by']);

    // 5. Followup / Remarks / Bank / Status Sub-details
    final followup = json['latest_followup'] is Map
        ? json['latest_followup'] as Map<String, dynamic>
        : null;
    final sentToBank = json['sent_to_bank'] is Map
        ? json['sent_to_bank'] as Map<String, dynamic>
        : (json['bank_details'] is Map
            ? json['bank_details'] as Map<String, dynamic>
            : null);
    final sentToBankObj = sentToBank?['bank'] is Map
        ? sentToBank!['bank'] as Map<String, dynamic>
        : (json['bank'] is Map ? json['bank'] as Map<String, dynamic> : null);
    final remarks = followup?['remark'] ??
        followup?['remarks'] ??
        json['remarks'] ??
        json['note'];
    final lastCallDate = _cleanNullable(
        json['last_call'] ??
            (json['call_logs'] is Map ? json['call_logs']['last_call'] : null) ??
            followup?['last_call_date']);
    final nextCallDate = _cleanNullable(
        json['next_call_date'] ??
            (json['call_logs'] is Map ? json['call_logs']['next_call_date'] : null) ??
            followup?['next_call_date'] ??
            followup?['next_followup_date']);
    final followupCreatedAt = _cleanNullable(followup?['created_at']);
    final updatedAt = _cleanNullable(json['updated_human'] ??
        json['updated_at_human'] ??
        json['last_updated'] ??
        json['updated_at'] ??
        followup?['created_at']);
    final bankName = _extractTextOrMap(sentToBank?['bank_name'] ??
        sentToBankObj?['bank_name'] ??
        sentToBankObj?['name'] ??
        sentToBank?['bank'] ??
        followup?['bank_name'] ??
        json['bank_name'] ??
        json['bank']);
    final bankBranch = _extractTextOrMap(sentToBank?['bank_branch'] ??
        sentToBank?['branch_name'] ??
        sentToBank?['branch'] ??
        sentToBank?['bank_city'] ??
        sentToBank?['city'] ??
        sentToBank?['location'] ??
        sentToBankObj?['branch_name'] ??
        sentToBankObj?['branch'] ??
        sentToBankObj?['city'] ??
        followup?['bank_branch'] ??
        followup?['branch_name'] ??
        json['bank_branch'] ??
        json['branch_name'] ??
        json['bank_city']);
    final employmentType = _cleanNullable(customer?['employment_type'] ??
        json['employment_type'] ??
        financials?['employment_type']);
    final incomeSource = _cleanNullable(customer?['income_source'] ??
        customer?['company_name'] ??
        customer?['occupation'] ??
        financials?['income_source'] ??
        uiMap?['income_source'] ??
        json['income_source'] ??
        json['company_name'] ??
        json['business_name'] ??
        json['occupation']);
    final isLimitCase = _parseNullableBool(json['is_limit_case'] ??
            json['limit_case'] ??
            json['is_limit'] ??
            json['is_limit_loan'] ??
            json['limit_loan'] ??
            json['is_limit_file'] ??
            financials?['is_limit_case'] ??
            financials?['limit_case'] ??
            financials?['is_limit'] ??
            car?['is_limit_case'] ??
            sentToBank?['is_limit_case']) ==
        true;
    String? tagLimitCase;
    final rawTags = json['tags'] ?? json['badges'] ?? json['labels'];
    if (rawTags is List) {
      for (final t in rawTags) {
        final ts = _extractTextOrMap(t);
        if (ts != null && ts.toLowerCase().contains('limit')) {
          tagLimitCase = ts;
          break;
        }
      }
    }
    final rawDealerCaseType = _cleanNullable(json['dealer_case_type']);
    final dealerCaseTypeLabel = rawDealerCaseType == null
        ? null
        : (rawDealerCaseType.toLowerCase() == 'limit'
            ? 'Limit Case'
            : _formatEnumOrLabel(rawDealerCaseType));
    final caseType = _formatEnumOrLabel(json['case_type'] ??
            json['limit_case_label'] ??
            json['case_type_label'] ??
            json['case_tag'] ??
            json['case_label'] ??
            json['loan_case_type'] ??
            json['lead_case_type'] ??
            json['case_nature'] ??
            json['case_category'] ??
            json['limit_type'] ??
            json['loan_limit_type'] ??
            financials?['case_type'] ??
            financials?['limit_case_label'] ??
            car?['case_type'] ??
            sentToBank?['case_type'] ??
            rtoObj?['case_type']) ??
        dealerCaseTypeLabel ??
        tagLimitCase ??
        (isLimitCase ? 'Limit Case' : null);
    final rtoDocsStatus = _formatEnumOrLabel(json['rto_docs_status'] ??
        json['rto_docs_label'] ??
        json['rto_docs_status_label'] ??
        json['rto_doc_status'] ??
        json['rto_doc_status_label'] ??
        json['rto_document_status'] ??
        json['rto_documents_status'] ??
        json['rto_docs'] ??
        json['rto_docs_received'] ??
        json['rto_doc_received'] ??
        json['docs_status'] ??
        json['doc_status'] ??
        json['documents_status'] ??
        json['rto_pdd_status'] ??
        rtoObj?['rto_doc_status'] ??
        rtoObj?['rto_docs_status'] ??
        rtoObj?['docs_status'] ??
        rtoObj?['doc_status'] ??
        rtoObj?['documents_status'] ??
        rtoObj?['docs_label'] ??
        rtoObj?['docs_received'] ??
        pddObj?['docs_status'] ??
        pddObj?['rto_docs_status']);

    final String? accountsDistStatus = (paymentObj?['accounts_dist'] is Map &&
            (paymentObj!['accounts_dist'] as Map).isNotEmpty)
        ? _formatEnumOrLabel(paymentObj['accounts_dist'])
        : null;
    final String? paymentFlowStatus =
        _cleanNullable(paymentObj?['payment_flow']);
    final String? paymentConfirmStatus =
        _cleanNullable(paymentObj?['payment_confirmation_status']);
    final String? paymentHoldVal = _cleanNullable(paymentObj?['payment_hold']);
    final String? derivedPaymentStatus =
        _formatEnumOrLabel(paymentObj?['payment_verification_status']) ??
            accountsDistStatus ??
            (paymentFlowStatus != null
                ? 'Accounts: $paymentFlowStatus'
                : null) ??
            (paymentHoldVal?.toLowerCase() == 'yes' ? 'Payment Hold' : null) ??
            (paymentConfirmStatus != null
                ? 'Accounts: $paymentConfirmStatus'
                : null);

    final accountsStatus = _formatEnumOrLabel(json['accounts_status'] ??
            json['accounts_status_label'] ??
            json['accounts_status_text'] ??
            json['account_status'] ??
            json['account_status_label'] ??
            json['accounts_label'] ??
            json['accounts_stage'] ??
            json['accounts_state'] ??
            json['accounts_assign_status'] ??
            json['accounts_assigned_status'] ??
            json['accounts_assign_label'] ??
            json['account_assign_status'] ??
            json['payout_status_label'] ??
            json['payout_status'] ??
            accountsObj?['status_label'] ??
            accountsObj?['status'] ??
            accountsObj?['label'] ??
            accountsObj?['assign_status'] ??
            accountsObj?['state'] ??
            rtoObj?['accounts_status'] ??
            paymentObj?['accounts_status']) ??
        derivedPaymentStatus;

    bool? verifiedFromTimestamp;
    for (final map in [customer, json]) {
      if (map == null) continue;
      for (final k in const [
        'phone_verified_at',
        'mobile_verified_at',
        'otp_verified_at',
        'verified_at',
      ]) {
        if (map.containsKey(k)) {
          verifiedFromTimestamp = _cleanNullable(map[k]) != null;
          break;
        }
      }
      if (verifiedFromTimestamp != null) break;
    }

    final bool? isPhoneVerified = _parseNullableBool(
          uiMap?['applicant_otp_verified'] ??
              customer?['applicant_otp_verified'] ??
              customer?['is_phone_verified'] ??
              customer?['phone_verified'] ??
              customer?['is_mobile_verified'] ??
              customer?['mobile_verified'] ??
              customer?['otp_verified'] ??
              customer?['is_otp_verified'] ??
              customer?['whatsapp_verified'] ??
              customer?['is_whatsapp_verified'] ??
              customer?['is_whatsapp'] ??
              customer?['has_whatsapp'] ??
              customer?['contact_verified'] ??
              customer?['is_contact_verified'] ??
              customer?['number_verified'] ??
              customer?['is_number_verified'] ??
              customer?['is_verified'] ??
              json['applicant_otp_verified'] ??
              json['is_phone_verified'] ??
              json['phone_verified'] ??
              json['is_mobile_verified'] ??
              json['mobile_verified'] ??
              json['otp_verified'] ??
              json['is_otp_verified'] ??
              json['whatsapp_verified'] ??
              json['is_whatsapp_verified'] ??
              json['is_whatsapp'] ??
              json['has_whatsapp'] ??
              json['contact_verified'] ??
              json['is_contact_verified'] ??
              json['number_verified'] ??
              json['is_number_verified'] ??
              json['is_verified'],
        ) ??
        verifiedFromTimestamp;

    // 6. Types & Statuses
    final rawLoanType =
        (json['loan_type'] ?? json['type'] ?? 'USED_CAR_LOAN').toString();
    final explicitLoanTypeLabel = _cleanNullable(json['loan_type_label'] ??
        json['loan_type_name'] ??
        json['loan_type_text'] ??
        json['loan_type_display'] ??
        financials?['loan_type_label']);
    final loanSubType = _formatEnumOrLabel(json['loan_sub_type'] ??
        json['sub_type'] ??
        json['sub_loan_type'] ??
        json['deal_type'] ??
        json['purchase_type'] ??
        json['sale_purchase_type'] ??
        financials?['loan_sub_type'] ??
        financials?['sub_type']);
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
      city: _extractTextOrMap(json['location'] ??
          customer?['location'] ??
          customer?['city'] ??
          customer?['city_name'] ??
          customer?['area'] ??
          customer?['village'] ??
          customer?['town'] ??
          customer?['address'] ??
          json['city'] ??
          json['city_name'] ??
          json['customer_city'] ??
          json['area'] ??
          json['village'] ??
          json['town'] ??
          json['address'] ??
          json['state']),
      type: explicitLoanTypeLabel ?? _beautifyLoanType(rawLoanType),
      hasExplicitLoanTypeLabel: explicitLoanTypeLabel != null,
      rawLoanType: rawLoanType,
      loanSubType: loanSubType,
      carName: carName?.toString(),
      regNo: regNo?.toString(),
      carBrand: carBrand,
      amount: amount,
      monthlyIncome: monthlyIncome,
      disbursedAmount: disbursedAmount,
      recoveredAmount: double.tryParse(
          (uiMap?['recovered_amount'] ?? json['recovered_amount'] ?? '')
              .toString()),
      remainingRecovery: double.tryParse(
          (uiMap?['remaining_recovery'] ?? json['remaining_recovery'] ?? '')
              .toString()),
      canViewDocuments: _parseNullableBool(
          permsMap?['can_view_documents'] ??
              uiMap?['can_view_documents'] ??
              json['can_view_documents']),
      canEdit: _parseNullableBool(
          permsMap?['can_edit'] ?? uiMap?['can_edit'] ?? json['can_edit']),
      canDelete: _parseNullableBool(
          permsMap?['can_delete'] ?? uiMap?['can_delete'] ?? json['can_delete']),
      canStatus: _parseNullableBool(
          permsMap?['can_status'] ?? uiMap?['can_status'] ?? json['can_status']),
      canMove: _parseNullableBool(
          permsMap?['can_move'] ?? uiMap?['can_move'] ?? json['can_move']),
      canAssign: _parseNullableBool(
          permsMap?['can_assign'] ?? uiMap?['can_assign'] ?? json['can_assign']),
      canAssignRto: _parseNullableBool(
          permsMap?['can_assign_rto'] ??
              permsMap?['can_assign_rto_agent'] ??
              uiMap?['can_assign_rto'] ??
              json['can_assign_rto']),
      canApproveLimitException: _parseNullableBool(
          permsMap?['can_approve_limit_exception'] ??
              uiMap?['can_approve_limit_exception'] ??
              json['can_approve_limit_exception']),
      showRecoveredRemaining: _parseNullableBool(uiMap?['show_recovered_remaining'] ?? json['show_recovered_remaining']),
      showRcFop: _parseNullableBool(uiMap?['show_rc_fop'] ?? json['show_rc_fop']),
      disbursedDate: disbursedDate,
      disbursedDaysAgo: disbursedDaysAgo,
      status: statusLabel.isNotEmpty ? statusLabel : _beautifyStatus(rawStatus),
      rawStatus: rawStatus,
      leadSource: leadSource,
      assignedTo: assignedTo,
      sourcingManager: sourcingManager,
      dealerName: dealerName,
      lastCallDate: lastCallDate,
      nextCallDate: nextCallDate,
      followupCreatedAt: followupCreatedAt,
      updatedAt: updatedAt,
      bankName: bankName,
      bankBranch: bankBranch,
      employmentType: employmentType,
      incomeSource: incomeSource,
      caseType: caseType,
      rtoAgent: rtoAgent,
      rtoManager: rtoManager,
      rtoDocsStatus: rtoDocsStatus,
      leadMovedBy: leadMovedBy,
      accountsStatus: accountsStatus,
      isPhoneVerified: isPhoneVerified,
      remarks: remarks?.toString(),
      createdAt: json['created_at']?.toString() ?? 'Recent',
      rawJson: Map<String, dynamic>.from(json),
    );
  }

  static String _beautifyLoanType(String type) {
    switch (type.toUpperCase()) {
      case 'USED_CAR_LOAN':
        return 'Used Car Loan';
      case 'USED_CAR_SALE_PURCHASE':
        return 'Used Car - Sale Purchase';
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
      hasExplicitLoanTypeLabel: hasExplicitLoanTypeLabel,
      rawLoanType: rawLoanType,
      loanSubType: loanSubType,
      carName: carName,
      regNo: regNo,
      carBrand: carBrand,
      amount: amount,
      monthlyIncome: monthlyIncome,
      disbursedAmount: disbursedAmount,
      recoveredAmount: recoveredAmount,
      remainingRecovery: remainingRecovery,
      canViewDocuments: canViewDocuments,
      canEdit: canEdit,
      canDelete: canDelete,
      canStatus: canStatus,
      canMove: canMove,
      canAssign: canAssign,
      canAssignRto: canAssignRto,
      canApproveLimitException: canApproveLimitException,
      showRecoveredRemaining: showRecoveredRemaining,
      showRcFop: showRcFop,
      disbursedDate: disbursedDate,
      disbursedDaysAgo: disbursedDaysAgo,
      status: status ?? this.status,
      rawStatus: rawStatus,
      leadSource: leadSource,
      assignedTo: assignedTo,
      sourcingManager: sourcingManager,
      dealerName: dealerName,
      lastCallDate: lastCallDate,
      nextCallDate: nextCallDate,
      followupCreatedAt: followupCreatedAt,
      updatedAt: updatedAt,
      bankName: bankName,
      bankBranch: bankBranch,
      employmentType: employmentType,
      incomeSource: incomeSource,
      caseType: caseType,
      rtoAgent: rtoAgent,
      rtoManager: rtoManager,
      rtoDocsStatus: rtoDocsStatus,
      leadMovedBy: leadMovedBy,
      accountsStatus: accountsStatus,
      isPhoneVerified: isPhoneVerified,
      remarks: remarks ?? this.remarks,
      createdAt: createdAt,
      rawJson: rawJson,
    );
  }

  static String? _preferText(String? primary, String? fallback) {
    final p = _cleanNullable(primary);
    if (p != null) return p;
    return _cleanNullable(fallback);
  }

  /// Fills missing detail fields from [other] without overwriting populated fields.
  CrmLeadModel mergeWith(CrmLeadModel other) {
    return CrmLeadModel(
      id: id.isNotEmpty ? id : other.id,
      leadCode: _preferText(leadCode, other.leadCode),
      name: name.trim().isNotEmpty && name.trim() != 'Customer'
          ? name
          : other.name,
      phone: phone.trim().isNotEmpty ? phone : other.phone,
      email: _preferText(email, other.email),
      panNumber: _preferText(panNumber, other.panNumber),
      city: _preferText(city, other.city),
      type: hasExplicitLoanTypeLabel
          ? type
          : (other.hasExplicitLoanTypeLabel
              ? other.type
              : (type.trim().isNotEmpty ? type : other.type)),
      hasExplicitLoanTypeLabel:
          hasExplicitLoanTypeLabel || other.hasExplicitLoanTypeLabel,
      rawLoanType:
          rawLoanType.trim().isNotEmpty ? rawLoanType : other.rawLoanType,
      loanSubType: _preferText(loanSubType, other.loanSubType),
      carName: _preferText(carName, other.carName),
      regNo: _preferText(regNo, other.regNo),
      carBrand: _preferText(carBrand, other.carBrand),
      amount: (amount != null && amount! > 0) ? amount : other.amount,
      monthlyIncome: (monthlyIncome != null && monthlyIncome! > 0)
          ? monthlyIncome
          : other.monthlyIncome,
      disbursedAmount: (disbursedAmount != null && disbursedAmount! > 0)
          ? disbursedAmount
          : other.disbursedAmount,
      disbursedDate: _preferText(disbursedDate, other.disbursedDate),
      disbursedDaysAgo: _preferText(disbursedDaysAgo, other.disbursedDaysAgo),
      status: status.trim().isNotEmpty ? status : other.status,
      rawStatus: rawStatus.trim().isNotEmpty ? rawStatus : other.rawStatus,
      leadSource: leadSource.trim().isNotEmpty ? leadSource : other.leadSource,
      assignedTo: _preferText(assignedTo, other.assignedTo),
      sourcingManager: _preferText(sourcingManager, other.sourcingManager),
      dealerName: _preferText(dealerName, other.dealerName),
      nextCallDate: _preferText(nextCallDate, other.nextCallDate),
      followupCreatedAt:
          _preferText(followupCreatedAt, other.followupCreatedAt),
      updatedAt: _preferText(updatedAt, other.updatedAt),
      bankName: _preferText(bankName, other.bankName),
      bankBranch: _preferText(bankBranch, other.bankBranch),
      employmentType: _preferText(employmentType, other.employmentType),
      incomeSource: _preferText(incomeSource, other.incomeSource),
      caseType: _preferText(caseType, other.caseType),
      rtoAgent: _preferText(rtoAgent, other.rtoAgent),
      rtoManager: _preferText(rtoManager, other.rtoManager),
      rtoDocsStatus: _preferText(rtoDocsStatus, other.rtoDocsStatus),
      leadMovedBy: _preferText(leadMovedBy, other.leadMovedBy),
      accountsStatus: _preferText(accountsStatus, other.accountsStatus),
      isPhoneVerified: isPhoneVerified ?? other.isPhoneVerified,
      remarks: _preferText(remarks, other.remarks),
      createdAt: createdAt.trim().isNotEmpty && createdAt != 'Recent'
          ? createdAt
          : other.createdAt,
      rawJson: (rawJson != null || other.rawJson != null)
          ? <String, dynamic>{...?other.rawJson, ...?rawJson}
          : null,
    );
  }
}
