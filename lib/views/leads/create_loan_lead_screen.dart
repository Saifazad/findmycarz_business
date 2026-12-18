import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_colors.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../widgets/custom_back_button.dart';
import '../widgets/admin_profile_avatar.dart';
import '../widgets/car_image_preview_dialog.dart';

class CreateLoanLeadScreen extends StatefulWidget {
  const CreateLoanLeadScreen({super.key});

  @override
  State<CreateLoanLeadScreen> createState() => _CreateLoanLeadScreenState();
}

class _CreateLoanLeadScreenState extends State<CreateLoanLeadScreen> {
  final ScrollController _scrollController = ScrollController();
  int _currentStep = 0;
  int _highestStepReached = 0;
  bool _isSubmitting = false;

  // Step Form Keys
  final _step1Key = GlobalKey<FormState>();
  final _step2Key = GlobalKey<FormState>();
  final _step3Key = GlobalKey<FormState>();
  final _step4Key = GlobalKey<FormState>();

  // ================= STEP 1: APPLICANT & EMPLOYMENT =================
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _panCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _monthlyIncomeCtrl = TextEditingController();

  String _employmentType = "Select an option";
  final List<String> _employmentTypes = [
    "Select an option",
    "Salaried",
    "Self-Employed",
  ];
  final _incomeSourceCtrl = TextEditingController();
  final _existingEmiCtrl = TextEditingController();

  // ================= STEP 2: LOAN & BANK =================
  final _loanAmountCtrl = TextEditingController();
  final _tenureCtrl = TextEditingController();
  final _expectedInterestCtrl = TextEditingController();
  final _vehicleInterestedCtrl = TextEditingController();

  final _ifscCodeCtrl = TextEditingController();
  final _bankNameCtrl = TextEditingController();
  final _branchCtrl = TextEditingController();
  final _accountNumberCtrl = TextEditingController();
  bool _isFetchingIfsc = false;
  String? _ifscStatusMsg;
  bool _ifscStatusError = false;
  String _lastLookedUpIfsc = '';
  int _ifscLookupSeq = 0;

  // ================= STEP 3: ADDRESS & DOCUMENTS =================
  final _pincodeCtrl = TextEditingController();
  String _selectedState = "Select an option";
  String _selectedCity = "Select an option";
  final _cityCtrl = TextEditingController();
  final _fullAddressCtrl = TextEditingController();

  final List<Map<String, dynamic>> _documents = [
    {"title": "Aadhaar Card", "isUploaded": false, "fileName": ""},
    {"title": "PAN Card", "isUploaded": false, "fileName": ""},
    {"title": "Bank Statement", "isUploaded": false, "fileName": ""},
    {"title": "Bank Passbook", "isUploaded": false, "fileName": ""},
    {"title": "Passport Photo", "isUploaded": false, "fileName": ""},
  ];

  final List<Map<String, dynamic>> _extraDocuments = [];

  void _addExtraDocument() {
    setState(() {
      _extraDocuments.add({
        "controller": TextEditingController(),
        "isUploaded": false,
        "fileName": "",
      });
    });
  }

  // ================= STEP 4: LEAD CONTROLS =================
  String _loanType = "Used Car Loan (Sale Purchase)";
  String _leadSource = "Manual";
  String _agent = "Select agent";
  String _assignAdmin = "Unassigned";

  // Step Titles and Subtitles matching Image 1 & Images 2-4
  final List<String> _stepTitles = [
    "Applicant & Employment",
    "Loan & Bank",
    "Address & Documents",
    "Lead Controls",
  ];

  final List<String> _stepSubtitles = [
    "Who is applying",
    "Amount and account",
    "Where and proof",
    "Assign and create",
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _refreshFormData();
      }
    });
  }

  Future<void> _refreshFormData() async {
    final vm = context.read<LeadsViewModel>();
    await Future.wait([
      vm.fetchLeadMetaOptions(),
      vm.fetchLeadAjaxCars(),
      vm.fetchLeadStates(),
    ]);
    if (!mounted) return;
    setState(() {
      if (vm.metaLoanTypes.isNotEmpty) {
        final labels = vm.metaLoanTypes
            .map((e) => (e['label'] ?? '').trim())
            .where((s) => s.isNotEmpty)
            .toList();
        if (labels.isNotEmpty && !labels.contains(_loanType)) {
          _loanType = labels.firstWhere(
            (l) => l.toLowerCase().contains('used car'),
            orElse: () => labels.first,
          );
        }
      }
      if (vm.metaLeadSources.isNotEmpty) {
        final srcLabels = vm.metaLeadSources
            .map((e) => (e['label'] ?? '').trim())
            .where((s) => s.isNotEmpty)
            .toList();
        if (srcLabels.isNotEmpty && !srcLabels.contains(_leadSource)) {
          _leadSource = srcLabels.firstWhere(
            (l) => l.toLowerCase() == 'manual',
            orElse: () => srcLabels.first,
          );
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _panCtrl.dispose();
    _emailCtrl.dispose();
    _monthlyIncomeCtrl.dispose();
    _incomeSourceCtrl.dispose();
    _existingEmiCtrl.dispose();
    _loanAmountCtrl.dispose();
    _tenureCtrl.dispose();
    _expectedInterestCtrl.dispose();
    _vehicleInterestedCtrl.dispose();
    _ifscCodeCtrl.dispose();
    _bankNameCtrl.dispose();
    _branchCtrl.dispose();
    _accountNumberCtrl.dispose();
    _pincodeCtrl.dispose();
    _cityCtrl.dispose();
    _fullAddressCtrl.dispose();
    for (final doc in _extraDocuments) {
      (doc["controller"] as TextEditingController?)?.dispose();
    }
    super.dispose();
  }

  void _scrollToTop() {
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        0,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickDocumentImage(Map<String, dynamic> doc) async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
      );
      if (!mounted || picked == null) return;
      setState(() {
        doc["isUploaded"] = true;
        doc["fileName"] = picked.name;
        doc["filePath"] = picked.path;
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "Unable to open gallery",
            style: GoogleFonts.poppins(fontSize: 12),
          ),
        ),
      );
    }
  }

  bool _validateCurrentStep() {
    GlobalKey<FormState>? activeKey;
    switch (_currentStep) {
      case 0:
        activeKey = _step1Key;
        break;
      case 1:
        activeKey = _step2Key;
        break;
      case 2:
        activeKey = _step3Key;
        break;
      case 3:
        activeKey = _step4Key;
        break;
    }

    final isValid = activeKey?.currentState?.validate() ?? false;
    if (!isValid && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              "Please fill all required fields correctly",
              style: GoogleFonts.poppins(fontSize: 12.5),
            ),
            backgroundColor: AppColors.paletteRed,
            duration: const Duration(seconds: 2),
          ),
        );
    }
    return isValid;
  }

  void _nextStep() {
    if (!_validateCurrentStep()) return;

    if (_currentStep < 3) {
      setState(() {
        _currentStep++;
        if (_currentStep > _highestStepReached) {
          _highestStepReached = _currentStep;
        }
      });
      _scrollToTop();
    } else {
      _submitForm();
    }
  }

  void _previousStep() {
    if (_currentStep > 0) {
      setState(() => _currentStep--);
      _scrollToTop();
    } else {
      Navigator.pop(context);
    }
  }

  String _mapLoanTypeCode(String label) {
    switch (label.trim().toLowerCase()) {
      case 'new car loan':
        return 'NEW_CAR_LOAN';
      case 'used car loan':
        return 'USED_CAR_LOAN';
      case 'loan against car':
      case 'loan against property':
        return 'LOAN_AGAINST_PROPERTIES';
      case 'refinance':
      case 'car loan refinance':
        return 'CAR_LOAN_REFINANCE';
      case 'bt & top-up loan':
      case 'bt topup loan':
        return 'BT_TOPUP_LOAN';
      case 'personal loan':
        return 'PERSONAL_LOAN';
      case 'business loan':
        return 'BUSINESS_LOAN';
      case 'home loan':
        return 'HOME_LOAN';
      default:
        return label.trim().toUpperCase().replaceAll(' ', '_');
    }
  }

  Future<void> _onIfscChanged(String val) async {
    final clean = val.trim().toUpperCase();
    if (clean.length < 11) {
      if (_isFetchingIfsc || _ifscStatusMsg != null) {
        setState(() {
          _isFetchingIfsc = false;
          _ifscStatusMsg = null;
          _ifscStatusError = false;
          _lastLookedUpIfsc = '';
        });
      }
      return;
    }
    if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(clean)) {
      setState(() {
        _isFetchingIfsc = false;
        _ifscStatusMsg = 'Invalid IFSC format (e.g. SBIN0001234)';
        _ifscStatusError = true;
      });
      return;
    }
    if (_lastLookedUpIfsc == clean && _bankNameCtrl.text.trim().isNotEmpty) {
      return;
    }

    _lastLookedUpIfsc = clean;
    final seq = ++_ifscLookupSeq;
    setState(() {
      _isFetchingIfsc = true;
      _ifscStatusMsg = 'Fetching bank details...';
      _ifscStatusError = false;
    });

    final info = await context.read<LeadsViewModel>().lookupIfsc(clean);
    if (!mounted || seq != _ifscLookupSeq) return;

    if (info != null &&
        ((info['bank'] ?? '').isNotEmpty ||
            (info['branch'] ?? '').isNotEmpty)) {
      setState(() {
        _isFetchingIfsc = false;
        if ((info['bank'] ?? '').isNotEmpty) {
          _bankNameCtrl.text = info['bank']!;
        }
        if ((info['branch'] ?? '').isNotEmpty) {
          _branchCtrl.text = info['branch']!;
        }
        _ifscStatusMsg =
            'Found: ${info['bank']?.isNotEmpty == true ? info['bank'] : info['branch']}';
        _ifscStatusError = false;
      });
    } else {
      setState(() {
        _isFetchingIfsc = false;
        _ifscStatusMsg = 'IFSC details not found — please enter bank manually';
        _ifscStatusError = true;
      });
    }
  }

  Future<void> _submitForm() async {
    if (_isSubmitting) return;
    if (!(_step4Key.currentState?.validate() ?? false)) return;

    final vm = context.read<LeadsViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final customerName = _nameCtrl.text.trim().isNotEmpty
        ? _nameCtrl.text.trim()
        : "Customer";
    final phone = _phoneCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final panVal = _panCtrl.text.trim().toUpperCase();
    final loanAmountVal =
        double.tryParse(_loanAmountCtrl.text.replaceAll(',', '').trim()) ?? 0;
    final monthlyIncomeVal =
        double.tryParse(_monthlyIncomeCtrl.text.replaceAll(',', '').trim());
    final existingEmiVal =
        double.tryParse(_existingEmiCtrl.text.replaceAll(',', '').trim());
    final tenureVal = int.tryParse(_tenureCtrl.text.trim());
    final roiVal = double.tryParse(_expectedInterestCtrl.text.trim());

    String? stateId;
    for (final st in vm.ajaxStates) {
      if ((st['name'] ?? '').trim().toLowerCase() ==
          _selectedState.trim().toLowerCase()) {
        stateId = st['id'];
        break;
      }
    }
    String? cityId;
    for (final ct in vm.ajaxCities) {
      if ((ct['name'] ?? '').trim().toLowerCase() ==
          _selectedCity.trim().toLowerCase()) {
        cityId = ct['id'];
        break;
      }
    }
    String? carId;
    final vehText = _vehicleInterestedCtrl.text.trim();
    for (final c in vm.ajaxCars) {
      if ((c['name'] ?? '').trim().toLowerCase() == vehText.toLowerCase()) {
        carId = c['id'];
        break;
      }
    }

    String loanTypeCode = _mapLoanTypeCode(_loanType);
    for (final lt in vm.metaLoanTypes) {
      if ((lt['label'] ?? '').trim().toLowerCase() ==
          _loanType.trim().toLowerCase()) {
        loanTypeCode = lt['key'] ?? loanTypeCode;
        break;
      }
    }

    String leadSourceCode =
        _leadSource.trim().toLowerCase().replaceAll(' ', '_');
    for (final src in vm.metaLeadSources) {
      if ((src['label'] ?? '').trim().toLowerCase() ==
          _leadSource.trim().toLowerCase()) {
        leadSourceCode = src['key'] ?? leadSourceCode;
        break;
      }
    }

    String? dealerId;
    if (_agent != 'Select agent') {
      for (final d in vm.metaDealers) {
        final lbl = (d['label'] ?? d['name'] ?? '').trim();
        final nm = (d['name'] ?? '').trim();
        if (lbl == _agent || nm == _agent) {
          dealerId = d['id'];
          break;
        }
      }
    }

    String? assignedToId;
    if (_assignAdmin != 'Unassigned') {
      for (final a in vm.metaAdministrators) {
        final lbl = (a['label'] ?? a['name'] ?? '').trim();
        final nm = (a['name'] ?? '').trim();
        if (lbl == _assignAdmin || nm == _assignAdmin) {
          assignedToId = a['id'];
          break;
        }
      }
    }

    final docsToUpload = <Map<String, String>>[];
    for (final d in _documents) {
      final path = (d['filePath'] ?? '').toString().trim();
      if (d['isUploaded'] == true && path.isNotEmpty) {
        docsToUpload.add({
          'name': (d['title'] ?? 'Document').toString(),
          'path': path,
        });
      }
    }
    for (final d in _extraDocuments) {
      final path = (d['filePath'] ?? '').toString().trim();
      final ctrl = d['controller'] as TextEditingController?;
      if (d['isUploaded'] == true && path.isNotEmpty) {
        docsToUpload.add({
          'name': (ctrl?.text.trim().isNotEmpty ?? false)
              ? ctrl!.text.trim()
              : 'Additional Document',
          'path': path,
        });
      }
    }

    final payload = <String, dynamic>{
      'full_name': customerName,
      'phone_number': phone,
      'pan_number': panVal,
      'loan_type': loanTypeCode,
      if (_emailCtrl.text.trim().isNotEmpty) 'email': _emailCtrl.text.trim(),
      'required_loan_amount': loanAmountVal,
      if (monthlyIncomeVal != null) 'monthly_income': monthlyIncomeVal,
      if (_employmentType != 'Select an option')
        'employment_type': _employmentType,
      if (_incomeSourceCtrl.text.trim().isNotEmpty)
        'income_source': _incomeSourceCtrl.text.trim(),
      if (existingEmiVal != null) 'existing_total_emi': existingEmiVal,
      if (tenureVal != null) 'preferred_tenure_months': tenureVal,
      if (roiVal != null) 'expected_interest_rate': roiVal,
      if (_bankNameCtrl.text.trim().isNotEmpty)
        'bank_name': _bankNameCtrl.text.trim(),
      if (_branchCtrl.text.trim().isNotEmpty)
        'branch_name': _branchCtrl.text.trim(),
      if (_accountNumberCtrl.text.trim().isNotEmpty)
        'account_number': _accountNumberCtrl.text.trim(),
      if (_ifscCodeCtrl.text.trim().isNotEmpty)
        'ifsc_code': _ifscCodeCtrl.text.trim().toUpperCase(),
      if (_fullAddressCtrl.text.trim().isNotEmpty)
        'address': _fullAddressCtrl.text.trim(),
      if (_pincodeCtrl.text.trim().isNotEmpty)
        'pincode': _pincodeCtrl.text.trim(),
      if (stateId != null && stateId.isNotEmpty) 'state_id': stateId,
      if (cityId != null && cityId.isNotEmpty) 'city_id': cityId,
      if (carId != null && carId.isNotEmpty)
        'car_id': carId
      else if (vehText.isNotEmpty)
        'custom_car_name': vehText,
      'lead_sourse': leadSourceCode,
      if (dealerId != null && dealerId.isNotEmpty)
        'dealer_id': int.tryParse(dealerId) ?? dealerId,
      if (assignedToId != null && assignedToId.isNotEmpty)
        'assigned_to': int.tryParse(assignedToId) ?? assignedToId,
    };

    setState(() => _isSubmitting = true);
    try {
      final created = await vm.createLead(payload, documents: docsToUpload);
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      messenger.showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Loan lead for $customerName created successfully!",
                  style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
          backgroundColor: const Color(0xFF10B981),
          duration: const Duration(seconds: 3),
        ),
      );
      Navigator.pop(context, created ?? true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: GoogleFonts.poppins(fontWeight: FontWeight.w500),
          ),
          backgroundColor: AppColors.paletteRed,
        ),
      );
    }
  }



  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return PopScope(
      canPop: _currentStep == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        if (_currentStep > 0) {
          _previousStep();
        }
      },
      child: Scaffold(
        backgroundColor:
            isDark ? const Color(0xFF0F172A) : AppColors.background,
        appBar: AppBar(
          backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
          elevation: 0.5,
          leading: CustomBackButton(
            isDarkMode: isDark,
            onPressed: () {
              if (_currentStep > 0) {
                _previousStep();
              } else {
                Navigator.pop(context);
              }
            },
          ),
          title: Text(
            "Create Loan Lead",
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: isDark ? Colors.white : const Color(0xFF0F172A),
            ),
          ),
          actions: const [
            AdminProfileAvatar(),
            SizedBox(width: 14),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _LiveDateTimeCard(isDark: isDark),
                  const SizedBox(height: 10),
                  Expanded(
                    child: Container(
                      clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF131B2E) : Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: isDark
                        ? const Color(0xFF334155)
                        : AppColors.cardBorder,
                    width: 1.2,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                      blurRadius: 18,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // ================= 1. HEADER BANNER (NAVY GRADIENT) =================
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 18),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: [AppColors.navyStart, AppColors.navyEnd],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.vertical(
                          top: Radius.circular(18),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _stepTitles[_currentStep],
                            style: GoogleFonts.poppins(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _stepSubtitles[_currentStep],
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w400,
                              color: Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ================= 2. STEPPER ROW =================
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: List.generate(4, (index) {
                          final isCurrent = index == _currentStep;
                          final isPassed = index < _currentStep;

                          return InkWell(
                            onTap: () {
                              if (index == _currentStep) return;
                              if (index < _currentStep) {
                                setState(() => _currentStep = index);
                                _scrollToTop();
                                return;
                              }
                              if (!_validateCurrentStep()) return;
                              if (index <= _highestStepReached ||
                                  index == _currentStep + 1) {
                                setState(() {
                                  _currentStep = index;
                                  if (_currentStep > _highestStepReached) {
                                    _highestStepReached = _currentStep;
                                  }
                                });
                                _scrollToTop();
                              } else {
                                ScaffoldMessenger.of(context)
                                  ..hideCurrentSnackBar()
                                  ..showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        "Please complete Step ${_currentStep + 2} first",
                                        style: GoogleFonts.poppins(fontSize: 12.5),
                                      ),
                                      backgroundColor: AppColors.navyStart,
                                      duration: const Duration(seconds: 2),
                                    ),
                                  );
                              }
                            },
                            borderRadius: BorderRadius.circular(24),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 2),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 250),
                                    width: 30,
                                    height: 30,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: isPassed
                                          ? AppColors.success
                                          : (isCurrent
                                              ? AppColors.navyStart
                                              : (isDark
                                                  ? const Color(0xFF1E293B)
                                                  : AppColors.iconSurface)),
                                      border: Border.all(
                                        color: isPassed
                                            ? AppColors.success
                                            : (isCurrent
                                                ? AppColors.navyStart
                                                : (isDark
                                                    ? const Color(0xFF334155)
                                                    : AppColors.stepInactiveBorder)),
                                        width: isCurrent ? 2 : 1,
                                      ),
                                      boxShadow: isCurrent
                                          ? [
                                              BoxShadow(
                                                color: AppColors.navyStart
                                                    .withValues(alpha: 0.25),
                                                blurRadius: 6,
                                                offset: const Offset(0, 2),
                                              ),
                                            ]
                                          : null,
                                    ),
                                    child: Center(
                                      child: isPassed
                                          ? const Icon(
                                              Icons.check_rounded,
                                              size: 15,
                                              color: Colors.white,
                                            )
                                          : Text(
                                              "${index + 1}",
                                              style: GoogleFonts.poppins(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.bold,
                                                color: (isCurrent || isPassed)
                                                    ? Colors.white
                                                    : (isDark
                                                        ? const Color(0xFF94A3B8)
                                                        : AppColors.stepInactiveText),
                                              ),
                                            ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    "Step ${index + 1}",
                                    style: GoogleFonts.poppins(
                                      fontSize: 10,
                                      fontWeight: isCurrent
                                          ? FontWeight.bold
                                          : FontWeight.w500,
                                      color: isPassed
                                          ? AppColors.success
                                          : (isCurrent
                                              ? (isDark
                                                  ? Colors.white
                                                  : AppColors.navyStart)
                                              : (isDark
                                                  ? const Color(0xFF94A3B8)
                                                  : AppColors.stepInactiveText)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }),
                      ),
                    ),

                    Divider(
                      height: 1,
                      thickness: 1,
                      color: isDark
                          ? const Color(0xFF1E293B)
                          : const Color(0xFFF1F5F9),
                    ),

                    // ================= 3. SCROLLABLE FORM BODY =================
                    Expanded(
                      child: RefreshIndicator(
                        color: AppColors.navyStart,
                        onRefresh: _refreshFormData,
                        child: SingleChildScrollView(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(18),
                          child: _buildCurrentStepContent(isDark),
                        ),
                      ),
                    ),

                    // ================= 4. BOTTOM ACTION BUTTONS (FIXED AT BOTTOM) =================
                    Container(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF131B2E) : Colors.white,
                        border: Border(
                          top: BorderSide(
                            color: isDark
                                ? const Color(0xFF1E293B)
                                : const Color(0xFFF1F5F9),
                            width: 1,
                          ),
                        ),
                      ),
                      child: Row(
                        children: [
                          // Back Button
                          Expanded(
                            child: OutlinedButton(
                              onPressed: _previousStep,
                              style: OutlinedButton.styleFrom(
                                side: BorderSide(
                                  color: isDark
                                      ? const Color(0xFF60A5FA)
                                      : AppColors.navyStart,
                                  width: 1.5,
                                ),
                                foregroundColor: isDark
                                    ? const Color(0xFF60A5FA)
                                    : AppColors.navyStart,
                                backgroundColor: isDark
                                    ? const Color(0xFF1E293B)
                                    : Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: Text(
                                "Back",
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? const Color(0xFF60A5FA)
                                      : AppColors.navyStart,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),

                          // Next / Create Lead Button
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _isSubmitting
                                  ? null
                                  : (_currentStep < 3
                                      ? _nextStep
                                      : _submitForm),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.navyStart,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: isDark
                                    ? const Color(0xFF334155)
                                    : AppColors.iconSurface,
                                disabledForegroundColor: isDark
                                    ? const Color(0xFF94A3B8)
                                    : AppColors.neutralMuted,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 13),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(9),
                                ),
                              ),
                              child: Text(
                                _isSubmitting
                                    ? "Saving..."
                                    : (_currentStep < 3 ? "Next" : "Save lead"),
                                style: GoogleFonts.poppins(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ================= STEP SWITCHER =================
  Widget _buildCurrentStepContent(bool isDark) {
    switch (_currentStep) {
      case 0:
        return _buildStep1Content(isDark);
      case 1:
        return _buildStep2Content(isDark);
      case 2:
        return _buildStep3Content(isDark);
      case 3:
        return _buildStep4Content(isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // ================= STEP 1: APPLICANT & EMPLOYMENT (IMAGE 1) =================
  Widget _buildStep1Content(bool isDark) {
    return Form(
      key: _step1Key,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Section 1: Applicant details
          _buildSectionHeader("Applicant details"),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Full name",
            isRequired: true,
            controller: _nameCtrl,
            hintText: "Dr. John Doe",
            validator: (val) =>
                val == null || val.trim().isEmpty ? "Full name is required" : null,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Phone number",
            isRequired: true,
            controller: _phoneCtrl,
            hintText: "9876543210",
            keyboardType: TextInputType.phone,
            inputFormatters: [
              FilteringTextInputFormatter.digitsOnly,
              LengthLimitingTextInputFormatter(10),
            ],
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "Phone number is required";
              final clean = val.replaceAll(RegExp(r'[^0-9]'), '');
              if (clean.length != 10) return "Enter a valid 10-digit phone number";
              return null;
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "PAN number",
            isRequired: true,
            controller: _panCtrl,
            hintText: "ABCDE1234F",
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              LengthLimitingTextInputFormatter(10),
              TextInputFormatter.withFunction((oldValue, newValue) {
                final upper = newValue.text.toUpperCase();
                return TextEditingValue(
                  text: upper,
                  selection: TextSelection(
                    baseOffset:
                        newValue.selection.baseOffset.clamp(0, upper.length),
                    extentOffset:
                        newValue.selection.extentOffset.clamp(0, upper.length),
                  ),
                );
              }),
            ],
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "PAN number is required";
              final pan = val.trim().toUpperCase();
              if (!RegExp(r'^[A-Z]{5}[0-9]{4}[A-Z]$').hasMatch(pan)) {
                return "Enter valid PAN (e.g. ABCDE1234F)";
              }
              return null;
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Email address",
            isRequired: false,
            controller: _emailCtrl,
            hintText: "name@example.com",
            keyboardType: TextInputType.emailAddress,
            validator: (val) {
              if (val == null || val.trim().isEmpty) return null;
              if (!RegExp(r'^[\w\.\+\-]+@([\w\-]+\.)+[a-zA-Z]{2,}$')
                  .hasMatch(val.trim())) {
                return "Enter a valid email address";
              }
              return null;
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Monthly Income (₹)",
            isRequired: true,
            controller: _monthlyIncomeCtrl,
            hintText: "50000",
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return "Monthly income is required";
              }
              final num = double.tryParse(val.replaceAll(',', '').trim());
              if (num == null || num <= 0) {
                return "Enter a valid monthly income";
              }
              return null;
            },
            isDark: isDark,
          ),

          const SizedBox(height: 20),

          // Section 2: Employment and income
          _buildSectionHeader("Employment and income"),
          const SizedBox(height: 12),
          _buildDropdownField(
            label: "Employment type",
            isRequired: true,
            value: _employmentType,
            items: _employmentTypes,
            formattedMenu: true,
            itemIcons: const {
              "Salaried": Icons.work_outline_rounded,
              "Self-Employed": Icons.business_center_outlined,
            },
            validator: (val) => val == null || val == "Select an option"
                ? "Please select employment type"
                : null,
            onChanged: (val) {
              if (val != null) setState(() => _employmentType = val);
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Income source",
            isRequired: false,
            controller: _incomeSourceCtrl,
            hintText: "Company or business name",
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Existing EMI (₹)",
            isRequired: false,
            controller: _existingEmiCtrl,
            hintText: "0",
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.trim().isEmpty) return null;
              final num = double.tryParse(val.replaceAll(',', '').trim());
              if (num == null || num < 0) {
                return "Enter a valid EMI amount";
              }
              return null;
            },
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  // ================= STEP 2: LOAN & BANK =================
  Widget _buildStep2Content(bool isDark) {
    return Form(
      key: _step2Key,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Loan requirements"),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Required amount (₹)",
            isRequired: true,
            controller: _loanAmountCtrl,
            hintText: "500000",
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "Loan amount is required";
              final num = double.tryParse(val.replaceAll(',', '').trim());
              if (num == null || num <= 0) {
                return "Enter a valid loan amount";
              }
              return null;
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Tenure (months)",
            isRequired: true,
            controller: _tenureCtrl,
            hintText: "36",
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "Tenure is required";
              final num = int.tryParse(val.trim());
              if (num == null || num <= 0) return "Enter valid number of months";
              return null;
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Expected Interest (%)",
            isRequired: false,
            controller: _expectedInterestCtrl,
            hintText: "10.5",
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return null;
              final num = double.tryParse(val.trim());
              if (num == null || num < 0 || num > 100) {
                return "Enter valid interest (0-100%)";
              }
              return null;
            },
            isDark: isDark,
          ),

          const SizedBox(height: 20),

          _buildSectionHeader("Applicant bank"),
          const SizedBox(height: 12),
          _buildTextField(
            label: "IFSC code",
            isRequired: true,
            controller: _ifscCodeCtrl,
            hintText: "SBIN0001234",
            textCapitalization: TextCapitalization.characters,
            inputFormatters: [
              LengthLimitingTextInputFormatter(11),
              TextInputFormatter.withFunction((oldValue, newValue) {
                final upper = newValue.text.toUpperCase();
                return TextEditingValue(
                  text: upper,
                  selection: TextSelection(
                    baseOffset:
                        newValue.selection.baseOffset.clamp(0, upper.length),
                    extentOffset:
                        newValue.selection.extentOffset.clamp(0, upper.length),
                  ),
                );
              }),
            ],
            onChanged: _onIfscChanged,
            suffixIcon: _isFetchingIfsc
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : (_ifscStatusMsg != null && !_ifscStatusError
                    ? const Icon(Icons.check_circle,
                        color: Color(0xFF059669), size: 18)
                    : null),
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "IFSC code is required";
              final ifsc = val.trim().toUpperCase();
              if (!RegExp(r'^[A-Z]{4}0[A-Z0-9]{6}$').hasMatch(ifsc)) {
                return "Enter valid IFSC (e.g. SBIN0001234)";
              }
              return null;
            },
            isDark: isDark,
          ),
          if (_ifscStatusMsg != null) ...[
            const SizedBox(height: 4),
            Text(
              _ifscStatusMsg!,
              style: GoogleFonts.poppins(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: _ifscStatusError
                    ? AppColors.paletteRed
                    : (_isFetchingIfsc
                        ? AppColors.primary
                        : const Color(0xFF059669)),
              ),
            ),
          ],
          const SizedBox(height: 12),
          _buildTextField(
            label: "Bank name",
            isRequired: true,
            controller: _bankNameCtrl,
            hintText: "Bank name",
            validator: (val) =>
                val == null || val.trim().isEmpty ? "Bank name is required" : null,
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Branch",
            isRequired: false,
            controller: _branchCtrl,
            hintText: "Branch",
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Account number",
            isRequired: true,
            controller: _accountNumberCtrl,
            hintText: "Account number",
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.trim().isEmpty) {
                return "Account number is required";
              }
              if (!RegExp(r'^[0-9]{9,18}$').hasMatch(val.trim())) {
                return "Enter valid 9-18 digit account number";
              }
              return null;
            },
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  // ================= STEP 3: ADDRESS & DOCUMENTS =================
  Widget _buildStep3Content(bool isDark) {
    return Form(
      key: _step3Key,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Address"),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Pincode",
            isRequired: true,
            controller: _pincodeCtrl,
            hintText: "110001",
            keyboardType: TextInputType.number,
            validator: (val) {
              if (val == null || val.trim().isEmpty) return "Pincode is required";
              if (!RegExp(r'^[1-9][0-9]{5}$').hasMatch(val.trim())) {
                return "Enter valid 6-digit pincode";
              }
              return null;
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildSearchableDropdownField(
            label: "State",
            isRequired: true,
            value: _selectedState,
            isDark: isDark,
            validator: (val) => val == null || val == "Select an option"
                ? "Please select a state"
                : null,
            onTap: () async {
              final leadsVm = context.read<LeadsViewModel>();
              if (leadsVm.ajaxStates.isEmpty) {
                await leadsVm.fetchLeadStates();
              }
              if (!mounted) return;
              final set = <String>{};
              for (final s in leadsVm.ajaxStates) {
                final n = s['name']?.trim() ?? '';
                if (n.isNotEmpty) set.add(n);
              }
              _openSearchableStateSheet(set.toList(), isDark: isDark);
            },
          ),
          const SizedBox(height: 12),
          _buildDropdownField(
            label: "City",
            isRequired: true,
            value: _selectedCity,
            validator: (val) => val == null || val == "Select an option"
                ? "Please select a city"
                : null,
            items: () {
              final leadsVm = context.watch<LeadsViewModel>();
              final set = <String>{"Select an option"};
              for (final c in leadsVm.ajaxCities) {
                final n = c['name']?.trim() ?? '';
                if (n.isNotEmpty) set.add(n);
              }
              return set.toList();
            }(),
            onChanged: (val) {
              if (val != null) setState(() => _selectedCity = val);
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            label: "Full address",
            isRequired: true,
            controller: _fullAddressCtrl,
            hintText: "House no, street, area",
            maxLines: 2,
            validator: (val) =>
                val == null || val.trim().isEmpty ? "Full address is required" : null,
            isDark: isDark,
          ),

          const SizedBox(height: 20),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildSectionHeader("Documents"),
              InkWell(
                onTap: _addExtraDocument,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                  child: Text(
                    "+ Add extra doc",
                    style: GoogleFonts.poppins(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: isDark
                          ? const Color(0xFF60A5FA)
                          : AppColors.navyStart,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          LayoutBuilder(
            builder: (ctx, constraints) {
              final itemWidth = (constraints.maxWidth - 12) / 2;
              return Wrap(
                spacing: 12,
                runSpacing: 14,
                children: [
                  // 1. Default Documents
                  ..._documents.map((doc) {
                    final isUploaded = doc["isUploaded"] as bool;
                    final title = doc["title"] as String;
                    final filePath = (doc["filePath"] ?? "") as String;

                    return SizedBox(
                      width: itemWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          InkWell(
                            onTap: isUploaded && filePath.isNotEmpty
                                ? () => showCarImagePreviewDialog(
                                    context, [filePath])
                                : () => _pickDocumentImage(doc),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: double.infinity,
                              height: 78,
                              decoration: BoxDecoration(
                                color: isUploaded
                                    ? AppColors.success.withValues(alpha: 0.1)
                                    : (isDark
                                        ? const Color(0xFF0B1120)
                                        : AppColors.formFieldBg),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isUploaded
                                      ? AppColors.success
                                      : (isDark
                                          ? const Color(0xFF334155)
                                          : AppColors.cardBorder),
                                  width: 1.2,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  if (isUploaded && filePath.isNotEmpty)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(9),
                                      child: Image.file(
                                        File(filePath),
                                        width: double.infinity,
                                        height: 78,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  else
                                    Center(
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            isUploaded
                                                ? Icons.check_circle_rounded
                                                : Icons.cloud_upload_rounded,
                                            size: 24,
                                            color: isUploaded
                                                ? AppColors.success
                                                : (isDark
                                                    ? const Color(0xFF60A5FA)
                                                    : AppColors.navyStart),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            isUploaded
                                                ? "Uploaded"
                                                : "Click to upload",
                                            style: GoogleFonts.poppins(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: isUploaded
                                                  ? AppColors.success
                                                  : (isDark
                                                      ? const Color(0xFF94A3B8)
                                                      : AppColors.neutralMuted),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  if (isUploaded)
                                    Positioned(
                                      top: 5,
                                      right: 5,
                                      child: InkWell(
                                        onTap: () {
                                          setState(() {
                                            doc["isUploaded"] = false;
                                            doc["fileName"] = "";
                                            doc["filePath"] = "";
                                          });
                                        },
                                        borderRadius: BorderRadius.circular(12),
                                        child: Container(
                                          width: 20,
                                          height: 20,
                                          decoration: const BoxDecoration(
                                            color: AppColors.paletteRed,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.close,
                                            size: 13,
                                            color: Colors.white,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            title,
                            style: GoogleFonts.poppins(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? Colors.white : const Color(0xFF0F172A),
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    );
                  }),

                  // 2. Extra Documents matching Image 1
                  ..._extraDocuments.asMap().entries.map((entry) {
                    final index = entry.key;
                    final doc = entry.value;
                    final isUploaded = doc["isUploaded"] as bool;
                    final filePath = (doc["filePath"] ?? "") as String;
                    final ctrl = doc["controller"] as TextEditingController;

                    return SizedBox(
                      width: itemWidth,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          InkWell(
                            onTap: isUploaded && filePath.isNotEmpty
                                ? () => showCarImagePreviewDialog(
                                    context, [filePath])
                                : () => _pickDocumentImage(doc),
                            borderRadius: BorderRadius.circular(10),
                            child: Container(
                              width: double.infinity,
                              height: 78,
                              decoration: BoxDecoration(
                                color: isUploaded
                                    ? AppColors.success.withValues(alpha: 0.1)
                                    : (isDark
                                        ? const Color(0xFF0B1120)
                                        : AppColors.formFieldBg),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isUploaded
                                      ? AppColors.success
                                      : (isDark
                                          ? const Color(0xFF334155)
                                          : AppColors.cardBorder),
                                  width: 1.2,
                                ),
                              ),
                              child: Stack(
                                children: [
                                  if (isUploaded && filePath.isNotEmpty)
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(9),
                                      child: Image.file(
                                        File(filePath),
                                        width: double.infinity,
                                        height: 78,
                                        fit: BoxFit.cover,
                                      ),
                                    )
                                  else
                                    Center(
                                      child: Column(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            isUploaded
                                                ? Icons.check_circle_rounded
                                                : Icons.cloud_upload_outlined,
                                            size: 26,
                                            color: isUploaded
                                                ? AppColors.success
                                                : (isDark
                                                    ? const Color(0xFF60A5FA)
                                                    : AppColors.navyStart),
                                          ),
                                          const SizedBox(height: 3),
                                          Text(
                                            isUploaded ? "UPLOADED" : "UPLOAD",
                                            style: GoogleFonts.poppins(
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.bold,
                                              color: isUploaded
                                                  ? AppColors.success
                                                  : (isDark
                                                      ? const Color(0xFF94A3B8)
                                                      : AppColors.neutralMuted),
                                              letterSpacing: 0.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  Positioned(
                                    top: 5,
                                    right: 5,
                                    child: InkWell(
                                      onTap: () {
                                        setState(() {
                                          ctrl.dispose();
                                          _extraDocuments.removeAt(index);
                                        });
                                      },
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        width: 20,
                                        height: 20,
                                        decoration: const BoxDecoration(
                                          color: AppColors.paletteRed,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.close,
                                          size: 12,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            height: 36,
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF0B1120) : Colors.white,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : AppColors.formFieldBorder,
                              ),
                            ),
                            child: TextField(
                              controller: ctrl,
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                color: isDark ? Colors.white : const Color(0xFF0F172A),
                              ),
                              textAlign: TextAlign.center,
                              decoration: InputDecoration(
                                hintText: "Document Name",
                                hintStyle: GoogleFonts.poppins(
                                  fontSize: 11,
                                  color: isDark
                                      ? const Color(0xFF64748B)
                                      : AppColors.formPlaceholder,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 9,
                                ),
                                isDense: true,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  // ================= STEP 4: LEAD CONTROLS =================
  Widget _buildStep4Content(bool isDark) {
    final leadsVm = context.watch<LeadsViewModel>();
    final loanTypeItems = leadsVm.metaLoanTypes
        .map((e) => (e['label'] ?? '').trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    if (loanTypeItems.isEmpty) {
      loanTypeItems.add(_loanType);
    }
    final activeLoanType =
        loanTypeItems.contains(_loanType) ? _loanType : loanTypeItems.first;

    final leadSourceItems = leadsVm.metaLeadSources
        .map((e) => (e['label'] ?? '').trim())
        .where((s) => s.isNotEmpty)
        .toSet()
        .toList();
    if (leadSourceItems.isEmpty) {
      leadSourceItems.addAll(const ["Manual", "Enquiry", "Callback"]);
    }
    final activeLeadSource = leadSourceItems.contains(_leadSource)
        ? _leadSource
        : leadSourceItems.first;

    final agentItems = <String>{
      "Select agent",
      ...leadsVm.metaDealers
          .map((d) => (d['label'] ?? d['name'] ?? '').trim())
          .where((s) => s.isNotEmpty),
    }.toList();
    final activeAgent =
        agentItems.contains(_agent) ? _agent : agentItems.first;

    final adminItems = <String>{
      "Unassigned",
      ...leadsVm.metaAdministrators
          .map((a) => (a['label'] ?? a['name'] ?? '').trim())
          .where((s) => s.isNotEmpty),
    }.toList();
    final activeAdmin =
        adminItems.contains(_assignAdmin) ? _assignAdmin : adminItems.first;

    return Form(
      key: _step4Key,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("Lead controls"),
          const SizedBox(height: 12),
          _buildDropdownField(
            label: "Loan type",
            isRequired: true,
            value: activeLoanType,
            items: loanTypeItems,
            validator: (val) => val == null || val.trim().isEmpty
                ? "Please select loan type"
                : null,
            onChanged: (val) {
              if (val != null) setState(() => _loanType = val);
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildDropdownField(
            label: "Lead source",
            isRequired: false,
            value: activeLeadSource,
            items: leadSourceItems,
            onChanged: (val) {
              if (val != null) setState(() => _leadSource = val);
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildDropdownField(
            label: "Agent / Dealer",
            isRequired: false,
            value: activeAgent,
            items: agentItems,
            onChanged: (val) {
              if (val != null) setState(() => _agent = val);
            },
            isDark: isDark,
          ),
          const SizedBox(height: 12),
          _buildDropdownField(
            label: "Assign administrator",
            isRequired: false,
            value: activeAdmin,
            items: adminItems,
            onChanged: (val) {
              if (val != null) setState(() => _assignAdmin = val);
            },
            isDark: isDark,
          ),
        ],
      ),
    );
  }

  // Section Header matching Add Blog Navy Color
  Widget _buildSectionHeader(String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Text(
      title,
      style: GoogleFonts.poppins(
        fontSize: 13.5,
        fontWeight: FontWeight.bold,
        color: isDark ? const Color(0xFF60A5FA) : AppColors.navyStart,
      ),
    );
  }

  // Text Form Field
  Widget _buildTextField({
    required String label,
    required bool isRequired,
    required TextEditingController controller,
    required String hintText,
    required bool isDark,
    TextInputType keyboardType = TextInputType.text,
    TextCapitalization textCapitalization = TextCapitalization.none,
    int maxLines = 1,
    List<TextInputFormatter>? inputFormatters,
    ValueChanged<String>? onChanged,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFE2E8F0)
                      : AppColors.formLabel,
                ),
              ),
              if (isRequired)
                const TextSpan(
                  text: " *",
                  style: TextStyle(
                    color: AppColors.paletteRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          textCapitalization: textCapitalization,
          maxLines: maxLines,
          inputFormatters: inputFormatters,
          onChanged: onChanged,
          validator: validator,
          style: GoogleFonts.poppins(
            fontSize: 13,
            color: isDark ? Colors.white : const Color(0xFF0F172A),
          ),
          decoration: InputDecoration(
            hintText: hintText,
            suffixIcon: suffixIcon,
            hintStyle: GoogleFonts.poppins(
              fontSize: 12.5,
              color: isDark ? const Color(0xFF64748B) : AppColors.formPlaceholder,
            ),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            filled: true,
            fillColor:
                isDark ? const Color(0xFF0B1120) : AppColors.formFieldBg,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : AppColors.formFieldBorder,
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark
                    ? const Color(0xFF334155)
                    : AppColors.formFieldBorder,
              ),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: BorderSide(
                color: isDark ? const Color(0xFF60A5FA) : AppColors.navyStart,
                width: 1.5,
              ),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: AppColors.paletteRed,
                width: 1,
              ),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
              borderSide: const BorderSide(
                color: AppColors.paletteRed,
                width: 1.5,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Dropdown Field
  Widget _buildDropdownField({
    required String label,
    required bool isRequired,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    required bool isDark,
    bool formattedMenu = false,
    Map<String, IconData>? itemIcons,
    String? Function(String?)? validator,
  }) {
    final effectiveValue = items.contains(value) ? value : items.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFE2E8F0)
                      : AppColors.formLabel,
                ),
              ),
              if (isRequired)
                const TextSpan(
                  text: " *",
                  style: TextStyle(
                    color: AppColors.paletteRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        FormField<String>(
          key: ValueKey('dd_${label}_$effectiveValue'),
          initialValue: effectiveValue,
          validator: validator,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF0B1120) : AppColors.formFieldBg,
                  border: Border.all(
                    color: field.hasError
                        ? AppColors.paletteRed
                        : (isDark
                            ? const Color(0xFF334155)
                            : AppColors.formFieldBorder),
                  ),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: DropdownButtonHideUnderline(
                  child: formattedMenu
                      ? Theme(
                          data: Theme.of(context).copyWith(
                            focusColor: Colors.transparent,
                            hoverColor: Colors.transparent,
                          ),
                          child: DropdownButton<String>(
                            value: effectiveValue,
                            isExpanded: true,
                            borderRadius: BorderRadius.circular(12),
                            elevation: 4,
                            dropdownColor:
                                isDark ? const Color(0xFF1E293B) : Colors.white,
                            icon: Icon(
                              Icons.keyboard_arrow_down_rounded,
                              size: 20,
                              color: isDark
                                  ? const Color(0xFF94A3B8)
                                  : const Color(0xFF64748B),
                            ),
                            selectedItemBuilder: (_) => items.map((opt) {
                              final isPlaceholder = opt == "Select an option";
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Text(
                                  opt,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.poppins(
                                    fontSize: 13,
                                    fontWeight: isPlaceholder
                                        ? FontWeight.w400
                                        : FontWeight.w500,
                                    color: isPlaceholder
                                        ? (isDark
                                            ? const Color(0xFF64748B)
                                            : const Color(0xFF94A3B8))
                                        : (isDark
                                            ? Colors.white
                                            : const Color(0xFF0F172A)),
                                  ),
                                ),
                              );
                            }).toList(),
                            items: items.map((opt) {
                              final isPlaceholder = opt == "Select an option";
                              final isSelected = opt == effectiveValue;
                              final itemIcon = itemIcons?[opt];
                              return DropdownMenuItem<String>(
                                value: opt,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? (isDark
                                            ? const Color(0xFF1E3A8A)
                                                .withValues(alpha: 0.35)
                                            : const Color(0xFFEFF6FF))
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Row(
                                    children: [
                                      if (itemIcon != null) ...[
                                        Icon(
                                          itemIcon,
                                          size: 16,
                                          color: isSelected
                                              ? (isDark
                                                  ? const Color(0xFF60A5FA)
                                                  : const Color(0xFF1D4ED8))
                                              : (isDark
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF64748B)),
                                        ),
                                        const SizedBox(width: 9),
                                      ],
                                      Expanded(
                                        child: Text(
                                          opt,
                                          style: GoogleFonts.poppins(
                                            fontSize: 13,
                                            fontWeight: isSelected && !isPlaceholder
                                                ? FontWeight.w600
                                                : FontWeight.w500,
                                            color: isPlaceholder
                                                ? (isDark
                                                    ? const Color(0xFF64748B)
                                                    : const Color(0xFF94A3B8))
                                                : (isSelected
                                                    ? (isDark
                                                        ? Colors.white
                                                        : const Color(0xFF1D4ED8))
                                                    : (isDark
                                                        ? Colors.white
                                                        : const Color(0xFF0F172A))),
                                          ),
                                        ),
                                      ),
                                      if (isSelected && !isPlaceholder)
                                        Icon(
                                          Icons.check_rounded,
                                          size: 16,
                                          color: isDark
                                              ? const Color(0xFF60A5FA)
                                              : const Color(0xFF1D4ED8),
                                        ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                            onChanged: (val) {
                              field.didChange(val);
                              onChanged(val);
                            },
                          ),
                        )
                      : DropdownButton<String>(
                          value: effectiveValue,
                          isExpanded: true,
                          dropdownColor:
                              isDark ? const Color(0xFF1E293B) : Colors.white,
                          icon: Icon(
                            Icons.arrow_drop_down,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B),
                          ),
                          items: items.map((opt) {
                            return DropdownMenuItem(
                              value: opt,
                              child: Text(
                                opt,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: isDark
                                      ? Colors.white
                                      : const Color(0xFF0F172A),
                                ),
                              ),
                            );
                          }).toList(),
                          onChanged: (val) {
                            field.didChange(val);
                            onChanged(val);
                          },
                        ),
                ),
              ),
              if (field.hasError && field.errorText != null)
                Padding(
                  padding: const EdgeInsets.only(top: 5, left: 12),
                  child: Text(
                    field.errorText!,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: AppColors.paletteRed,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSearchableDropdownField({
    required String label,
    bool isRequired = false,
    required String value,
    required VoidCallback onTap,
    required bool isDark,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            children: [
              TextSpan(
                text: label,
                style: GoogleFonts.poppins(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: isDark
                      ? const Color(0xFFE2E8F0)
                      : AppColors.formLabel,
                ),
              ),
              if (isRequired)
                const TextSpan(
                  text: " *",
                  style: TextStyle(
                    color: AppColors.paletteRed,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        FormField<String>(
          key: ValueKey('sdd_${label}_$value'),
          initialValue: value,
          validator: validator,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                onTap: onTap,
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  height: 48,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0B1120) : AppColors.formFieldBg,
                    border: Border.all(
                      color: field.hasError
                          ? AppColors.paletteRed
                          : (isDark
                              ? const Color(0xFF334155)
                              : AppColors.formFieldBorder),
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          value,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      Icon(
                        Icons.arrow_drop_down,
                        color: isDark
                            ? const Color(0xFF94A3B8)
                            : const Color(0xFF64748B),
                      ),
                    ],
                  ),
                ),
              ),
              if (field.hasError && field.errorText != null)
                Padding(
                  padding: const EdgeInsets.only(top: 5, left: 12),
                  child: Text(
                    field.errorText!,
                    style: GoogleFonts.poppins(
                      fontSize: 11.5,
                      color: AppColors.paletteRed,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _openSearchableStateSheet(
    List<String> options, {
    required bool isDark,
  }) async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => _SearchableStateSheet(
        options: options,
        selectedOption: _selectedState,
        isDark: isDark,
      ),
    );
    if (!mounted || selected == null) return;
    final leadsVm = context.read<LeadsViewModel>();
    setState(() {
      _selectedState = selected;
      _selectedCity = "Select an option";
    });
    final match = leadsVm.ajaxStates.firstWhere(
      (s) => (s['name'] ?? '').toLowerCase() == selected.toLowerCase(),
      orElse: () => const {},
    );
    final stateId = match['id'] ?? '';
    if (stateId.isNotEmpty) {
      leadsVm.fetchLeadAjaxCities(stateId);
    } else {
      leadsVm.clearAjaxCities();
    }
  }
}

class _SearchableStateSheet extends StatefulWidget {
  final List<String> options;
  final String selectedOption;
  final bool isDark;

  const _SearchableStateSheet({
    required this.options,
    required this.selectedOption,
    required this.isDark,
  });

  @override
  State<_SearchableStateSheet> createState() => _SearchableStateSheetState();
}

class _SearchableStateSheetState extends State<_SearchableStateSheet> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _query.isEmpty
        ? widget.options
        : widget.options
            .where((o) => o.toLowerCase().contains(_query.toLowerCase()))
            .toList();
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final topPadding = MediaQuery.viewPaddingOf(context).top;
    final screenHeight = MediaQuery.sizeOf(context).height;
    final fixedHeight = (screenHeight * 0.58).clamp(
        320.0, (screenHeight - topPadding - 96).clamp(320.0, screenHeight));

    return SafeArea(
      top: false,
      child: SizedBox(
        height: fixedHeight,
        child: Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: widget.isDark
                    ? const Color(0xFF475569)
                    : const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchCtrl,
                onChanged: (val) => setState(() => _query = val.trim()),
                style: GoogleFonts.poppins(
                  fontSize: 13.5,
                  color: widget.isDark ? Colors.white : const Color(0xFF0F172A),
                ),
                decoration: InputDecoration(
                  hintText: "Search state...",
                  hintStyle: GoogleFonts.poppins(
                    fontSize: 13,
                    color: const Color(0xFF94A3B8),
                  ),
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    size: 20,
                    color: Color(0xFF64748B),
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close, size: 18),
                          onPressed: () {
                            _searchCtrl.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: widget.isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(
                      color: widget.isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomInset),
                child: filtered.isEmpty
                    ? Center(
                        child: Text(
                          "No state found",
                          style: GoogleFonts.poppins(
                            fontSize: 13,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                      )
                    : ListView.separated(
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) => Divider(
                          height: 1,
                          color: widget.isDark
                              ? const Color(0xFF334155)
                              : const Color(0xFFF1F5F9),
                        ),
                        itemBuilder: (_, i) {
                          final item = filtered[i];
                          final isSelected = item == widget.selectedOption;
                          return ListTile(
                            dense: true,
                            title: Text(
                              item,
                              style: GoogleFonts.poppins(
                                fontSize: 13.5,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w400,
                                color: isSelected
                                    ? const Color(0xFF2563EB)
                                    : (widget.isDark
                                        ? Colors.white
                                        : const Color(0xFF0F172A)),
                              ),
                            ),
                            trailing: isSelected
                                ? const Icon(
                                    Icons.check_circle_rounded,
                                    size: 18,
                                    color: Color(0xFF2563EB),
                                  )
                                : null,
                            onTap: () {
                              FocusScope.of(context).unfocus();
                              Navigator.pop(context, item);
                            },
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LiveDateTimeCard extends StatefulWidget {
  final bool isDark;

  const _LiveDateTimeCard({required this.isDark});

  @override
  State<_LiveDateTimeCard> createState() => _LiveDateTimeCardState();
}

class _LiveDateTimeCardState extends State<_LiveDateTimeCard> {
  late DateTime _now;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _now = DateTime.now();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) {
        setState(() => _now = DateTime.now());
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final timeText = DateFormat('hh:mm:ss a').format(_now).toUpperCase();
    final dateText = DateFormat('EEE, dd MMM yyyy').format(_now).toUpperCase();

    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: widget.isDark ? const Color(0xFF131B2E) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: widget.isDark
              ? const Color(0xFF334155)
              : AppColors.cardBorder,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: widget.isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: widget.isDark
                          ? const Color(0xFF1E3A8A).withValues(alpha: 0.35)
                          : const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.access_time_rounded,
                      size: 16,
                      color: widget.isDark
                          ? const Color(0xFF60A5FA)
                          : const Color(0xFF2563EB),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        timeText,
                        style: GoogleFonts.poppins(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.3,
                          color: widget.isDark
                              ? Colors.white
                              : const Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: widget.isDark
                    ? const Color(0xFF1E293B)
                    : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: widget.isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFE2E8F0),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.calendar_today_rounded,
                    size: 11,
                    color: widget.isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                  const SizedBox(width: 5),
                  Text(
                    dateText,
                    style: GoogleFonts.poppins(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 0.4,
                      color: widget.isDark
                          ? const Color(0xFFCBD5E1)
                          : const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
