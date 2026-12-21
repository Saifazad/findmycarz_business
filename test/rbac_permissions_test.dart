import 'package:flutter_test/flutter_test.dart';
import 'package:findmycarz_business/models/crm_lead_model.dart';
import 'package:findmycarz_business/models/admin_dashboard_model.dart';
import 'package:findmycarz_business/viewmodels/auth_viewmodel.dart';

void main() {
  group('RBAC Module & Action Permission Helpers', () {
    final profileModulesList = [
      {
        'module_id': 12,
        'module_name': 'New Car Loan Enquiries',
        'can_view': true,
        'can_add': false,
        'can_edit': true,
        'can_delete': false,
      },
      {
        'module_id': 4,
        'module_name': 'Cars',
        'can_view': true,
        'can_add': true,
        'can_edit': false,
        'can_delete': false,
      },
      {
        'module_id': 2,
        'module_name': 'Blogs',
        'can_view': false,
        'can_add': false,
        'can_edit': false,
        'can_delete': false,
      },
    ];

    test('matches loan enquiries under leads and Car Loans aliases', () {
      expect(checkStaffPermission(profileModulesList, 'leads'), isTrue);
      expect(checkStaffPermission(profileModulesList, 'Car Loans'), isTrue);
      expect(
        checkStaffPermission(profileModulesList, 'New Car Loan Enquiries'),
        isTrue,
      );
      expect(
        checkStaffPermission(profileModulesList, 'Refinance Enquiries'),
        isFalse,
      );
      expect(checkStaffPermission(profileModulesList, 'Blogs'), isFalse);
    });

    test('respects action-level flags without unsafe true fallback', () {
      expect(
        checkStaffActionPermission(profileModulesList, 'leads', 'view'),
        isTrue,
      );
      expect(
        checkStaffActionPermission(profileModulesList, 'leads', 'create'),
        isFalse,
      );
      expect(
        checkStaffActionPermission(profileModulesList, 'leads', 'edit'),
        isTrue,
      );
      expect(
        checkStaffActionPermission(profileModulesList, 'leads', 'delete'),
        isFalse,
      );

      // Cars: view & add true, edit & delete false, status falls back to edit (false)
      expect(
        checkStaffActionPermission(profileModulesList, 'cars', 'add'),
        isTrue,
      );
      expect(
        checkStaffActionPermission(profileModulesList, 'cars', 'edit'),
        isFalse,
      );
      expect(
        checkStaffActionPermission(profileModulesList, 'cars', 'car_status'),
        isFalse,
      );
      expect(
        checkStaffActionPermission(profileModulesList, 'cars', 'delete'),
        isFalse,
      );
    });

    test('explicit status permission overrides edit fallback', () {
      final mapWithExplicitStatusFalse = {
        'cars': {
          'can_view': 1,
          'can_edit': 1,
          'can_car_status': 0,
        },
      };
      expect(
        checkStaffActionPermission(mapWithExplicitStatusFalse, 'cars', 'edit'),
        isTrue,
      );
      expect(
        checkStaffActionPermission(
            mapWithExplicitStatusFalse, 'cars', 'car_status'),
        isFalse,
      );
    });

    test('multi-module loan access grants action if any permitted module allows it', () {
      final multiLoanMap = {
        'new_car_loan_enquiries': {
          'can_view': true,
          'can_add': false,
          'can_edit': false,
        },
        'sale_purchase_enquiries': {
          'can_view': true,
          'can_add': true,
          'can_edit': false,
        },
      };
      expect(
        checkStaffActionPermission(multiLoanMap, 'leads', 'create'),
        isTrue,
      );
      expect(
        checkStaffActionPermission(multiLoanMap, 'leads', 'edit'),
        isFalse,
      );
    });
  });

  group('CrmLeadModel & AdminDashboardModel Permissions Parsing', () {
    test('parses full backend permissions map on CrmLeadModel', () {
      final lead = CrmLeadModel.fromJson({
        'id': 101,
        'lead_id': '000101',
        'applicant_name': 'Test User',
        'phone_number': '9999999999',
        'lead_status': 'SENT_TO_BANK',
        'permissions': {
          'can_view_documents': false,
          'can_edit': true,
          'can_delete': false,
          'can_status': true,
          'can_move': false,
          'can_assign': true,
          'can_assign_rto': false,
          'can_approve_limit_exception': true,
        },
      });

      expect(lead.canViewDocuments, isFalse);
      expect(lead.canEdit, isTrue);
      expect(lead.canDelete, isFalse);
      expect(lead.canStatus, isTrue);
      expect(lead.canMove, isFalse);
      expect(lead.canAssign, isTrue);
      expect(lead.canAssignRto, isFalse);
      expect(lead.canApproveLimitException, isTrue);
    });

    test('parses user_role_flags on AdminDashboardModel', () {
      final model = AdminDashboardModel.fromJson({
        'stats': <String, dynamic>{},
        'user_role_flags': <String, dynamic>{
          'can_add_lead': true,
          'can_edit_lead': false,
          'can_assign_leads': true,
          'can_assign_rto_agent': false,
          'is_rto': true,
          'is_md': false,
          'is_dealer': false,
          'has_car_access': true,
          'has_contact_access': false,
        },
      });

      expect(model.canAddLead, isTrue);
      expect(model.canEditLead, isFalse);
      expect(model.canAssignLeads, isTrue);
      expect(model.canAssignRtoAgent, isFalse);
      expect(model.isRto, isTrue);
      expect(model.isMd, isFalse);
      expect(model.isDealer, isFalse);
      expect(model.hasCarAccess, isTrue);
      expect(model.hasContactAccess, isFalse);
    });
  });
}
