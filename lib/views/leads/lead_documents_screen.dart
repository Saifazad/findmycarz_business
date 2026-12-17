import 'package:cached_network_image/cached_network_image.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../core/theme/app_colors.dart';
import '../../models/crm_lead_model.dart';
import '../../viewmodels/leads_viewmodel.dart';
import '../../viewmodels/theme_viewmodel.dart';
import '../administrators/modals/document_viewer_modal.dart';

class LeadDocumentsScreen extends StatefulWidget {
  final CrmLeadModel lead;

  const LeadDocumentsScreen({
    super.key,
    required this.lead,
  });

  @override
  State<LeadDocumentsScreen> createState() => _LeadDocumentsScreenState();
}

class _LeadDocumentsScreenState extends State<LeadDocumentsScreen> {
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic> _leadMeta = const {};
  List<Map<String, String>> _documents = const [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _loadDocuments();
      }
    });
  }

  Future<void> _loadDocuments() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final targetId = widget.lead.id.trim().isNotEmpty
        ? widget.lead.id.trim()
        : (widget.lead.leadCode?.trim().replaceFirst('#', '') ?? '');

    try {
      final res =
          await context.read<LeadsViewModel>().fetchLeadDocuments(targetId);
      if (!mounted) return;
      final meta = res['lead'] is Map
          ? Map<String, dynamic>.from(res['lead'] as Map)
          : <String, dynamic>{};
      final docs = res['documents'] is List<Map<String, String>>
          ? List<Map<String, String>>.from(
              res['documents'] as List<Map<String, String>>)
          : <Map<String, String>>[];
      setState(() {
        _leadMeta = meta;
        _documents = docs;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
      });
    }
  }

  Future<void> _showUploadDocumentDialog() async {
    final targetId = widget.lead.id.trim().isNotEmpty
        ? widget.lead.id.trim()
        : (widget.lead.leadCode?.trim().replaceFirst('#', '') ?? '');
    if (targetId.isEmpty) return;

    final nameCtrl = TextEditingController();
    String? pickedPath;
    String? pickedName;
    bool isUploading = false;

    const presets = [
      'PAN Card',
      'Aadhaar Card',
      'RC Copy',
      'Bank Statement',
      'Salary Slip',
      'Customer Photo',
      'Agreement',
      'Other',
    ];

    await showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setDlgState) {
            return AlertDialog(
              backgroundColor: context.cardBg,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              title: Text(
                "Upload Document",
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: context.textPrimary,
                ),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: presets.map((p) {
                        return ActionChip(
                          label: Text(p, style: GoogleFonts.poppins(fontSize: 11)),
                          onPressed: isUploading
                              ? null
                              : () => setDlgState(() => nameCtrl.text = p),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: nameCtrl,
                      enabled: !isUploading,
                      decoration: InputDecoration(
                        labelText: "Document Name",
                        hintText: "e.g. PAN Card",
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: isUploading
                          ? null
                          : () async {
                              final res = await FilePicker.pickFiles(
                                type: FileType.custom,
                                allowedExtensions: const [
                                  'jpg',
                                  'jpeg',
                                  'png',
                                  'webp',
                                  'pdf',
                                ],
                              );
                              if (res.isNotEmpty && res.single.path != null) {
                                setDlgState(() {
                                  pickedPath = res.single.path;
                                  pickedName = res.single.name;
                                  if (nameCtrl.text.trim().isEmpty) {
                                    nameCtrl.text =
                                        res.single.name.split('.').first;
                                  }
                                });
                              }
                            },
                      icon: const Icon(Icons.attach_file_rounded, size: 18),
                      label: Text(
                        pickedName ?? "Choose Image or PDF",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: isUploading ? null : () => Navigator.pop(ctx),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: isUploading
                      ? null
                      : () async {
                          final docTitle = nameCtrl.text.trim();
                          if (docTitle.isEmpty || pickedPath == null) {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text(
                                    "Please enter document name and select a file"),
                                backgroundColor: Color(0xFFEF4444),
                              ),
                            );
                            return;
                          }
                          setDlgState(() => isUploading = true);
                          final ok = await this
                              .context
                              .read<LeadsViewModel>()
                              .uploadLeadDocument(
                                leadId: targetId,
                                documentName: docTitle,
                                filePath: pickedPath!,
                              );
                          if (!ctx.mounted) return;
                          Navigator.pop(ctx);
                          if (ok) {
                            await _loadDocuments();
                            if (!mounted) return;
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Document uploaded successfully"),
                                backgroundColor: Color(0xFF10B981),
                              ),
                            );
                          } else {
                            ScaffoldMessenger.of(this.context).showSnackBar(
                              const SnackBar(
                                content: Text("Failed to upload document"),
                                backgroundColor: Color(0xFFEF4444),
                              ),
                            );
                          }
                        },
                  child: isUploading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white),
                        )
                      : const Text("Upload"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteDocument(Map<String, String> doc) async {
    final docId = (doc['id'] ?? '').trim();
    if (docId.isEmpty) return;
    final title = doc['title'] ?? 'this document';

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: context.cardBg,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        title: Text(
          "Delete Document?",
          style: GoogleFonts.poppins(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: context.textPrimary,
          ),
        ),
        content: Text(
          "Are you sure you want to delete \"$title\"?",
          style: GoogleFonts.poppins(fontSize: 13, color: context.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    final ok = await context.read<LeadsViewModel>().deleteLeadDocument(docId);
    if (!mounted) return;
    if (ok) {
      await _loadDocuments();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Document deleted"),
          backgroundColor: Color(0xFF10B981),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Failed to delete document"),
          backgroundColor: Color(0xFFEF4444),
        ),
      );
    }
  }

  String _pickMeta(List<String> keys, String fallback) {
    for (final k in keys) {
      final v = _leadMeta[k];
      if (v != null && v is! Map && v is! List) {
        final s = v.toString().trim();
        if (s.isNotEmpty && s.toLowerCase() != 'null') return s;
      }
    }
    return fallback;
  }

  String _formatDocDate(String raw) {
    final s = raw.trim();
    if (s.isEmpty || s.toLowerCase() == 'null') return '';
    final iso = DateTime.tryParse(s);
    if (iso != null) {
      return DateFormat('dd MMM yyyy, hh:mm a').format(iso.toLocal());
    }
    return s;
  }

  bool _isImageUrl(Map<String, String> doc) {
    final type = (doc['type'] ?? '').toLowerCase();
    if (type.contains('pdf')) return false;
    if (type.startsWith('image/')) return true;
    final url = (doc['url'] ?? '').toLowerCase().split('?').first;
    return url.endsWith('.png') ||
        url.endsWith('.jpg') ||
        url.endsWith('.jpeg') ||
        url.endsWith('.webp') ||
        url.endsWith('.gif') ||
        url.endsWith('.bmp');
  }

  @override
  Widget build(BuildContext context) {
    final isDark = context.watch<ThemeViewModel>().isDarkMode;
    final lead = widget.lead;

    final rawCode = _pickMeta(
      const ['lead_id', 'lead_code', 'lead_uid', 'code'],
      (lead.leadCode != null && lead.leadCode!.trim().isNotEmpty)
          ? lead.leadCode!.trim()
          : lead.id,
    ).replaceFirst('#', '');

    final customerMap = _leadMeta['customer'] is Map
        ? Map<String, dynamic>.from(_leadMeta['customer'] as Map)
        : null;
    final leadName = _pickMeta(
      const ['applicant_name', 'full_name', 'name'],
      (customerMap?['full_name'] ?? lead.name).toString(),
    ).trim();

    final leadStatus = _pickMeta(
      const ['status_label', 'lead_status', 'status'],
      lead.status,
    ).replaceAll('_', ' ').toUpperCase();

    return Scaffold(
      backgroundColor:
          isDark ? const Color(0xFF0F172A) : AppColors.background,
      body: Column(
        children: [
          // Green Header matching Image 3
          Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [Color(0xFF16A34A), Color(0xFF10B981)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 14),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(9),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.description_outlined,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Lead Documents",
                            style: GoogleFonts.poppins(
                              fontSize: 16.5,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            "$rawCode | Name: $leadName | Status: $leadStatus",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.poppins(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w500,
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: _showUploadDocumentDialog,
                      tooltip: "Upload Document",
                      icon: const Icon(
                        Icons.upload_file_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(
                        Icons.close_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF10B981),
                    ),
                  )
                : _error != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                size: 42,
                                color: Color(0xFFDC2626),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                _error!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  color: context.textSecondary,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ElevatedButton.icon(
                                onPressed: _loadDocuments,
                                icon: const Icon(Icons.refresh_rounded,
                                    size: 16),
                                label: const Text("Retry"),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFF10B981),
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                    : RefreshIndicator(
                        color: const Color(0xFF10B981),
                        onRefresh: _loadDocuments,
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.all(14),
                          children: [
                            // Sub-header: Count Badge + Preview Hint
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 11, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF10B981),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    "${_documents.length} ${_documents.length == 1 ? 'Document' : 'Documents'} Available",
                                    style: GoogleFonts.poppins(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.info_outline_rounded,
                                      size: 14,
                                      color: context.textMuted,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      "Click on preview or View button to open full size",
                                      style: GoogleFonts.poppins(
                                        fontSize: 11,
                                        color: context.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),

                            if (_documents.isEmpty)
                              Container(
                                width: double.infinity,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 42),
                                decoration: BoxDecoration(
                                  color: context.cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border:
                                      Border.all(color: context.borderColor),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.folder_open_outlined,
                                      size: 40,
                                      color: context.textMuted,
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      "No documents found for this lead.",
                                      style: GoogleFonts.poppins(
                                        fontSize: 12.5,
                                        color: context.textMuted,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            else
                              LayoutBuilder(
                                builder: (ctx, constraints) {
                                  final cols =
                                      constraints.maxWidth >= 600 ? 3 : 2;
                                  return Column(
                                    children: [
                                      for (int i = 0;
                                          i < _documents.length;
                                          i += cols) ...[
                                        if (i > 0) const SizedBox(height: 12),
                                        IntrinsicHeight(
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.stretch,
                                            children: [
                                              for (int j = 0; j < cols; j++) ...[
                                                if (j > 0)
                                                  const SizedBox(width: 10),
                                                Expanded(
                                                  child: (i + j <
                                                          _documents.length)
                                                      ? _buildDocumentCard(
                                                          context,
                                                          _documents[i + j],
                                                        )
                                                      : const SizedBox(),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ],
                                    ],
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildDocumentCard(BuildContext context, Map<String, String> doc) {
    final title = doc['title'] ?? 'Document';
    final url = doc['url'] ?? '';
    final downloadUrl = doc['download_url'] ?? url;
    final dateText = _formatDocDate(doc['created_at'] ?? '');
    final isImg = _isImageUrl(doc);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.borderColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: context.isDark ? 0.2 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Thumbnail Preview
          InkWell(
            onTap: url.isNotEmpty
                ? () => DocumentViewerModal.viewDocument(
                      context: context,
                      remoteUrl: url,
                      label: title,
                    )
                : null,
            borderRadius: BorderRadius.circular(10),
            child: Container(
              height: 118,
              width: double.infinity,
              decoration: BoxDecoration(
                color: isImg
                    ? (context.isDark
                        ? const Color(0xFF0F172A)
                        : const Color(0xFFF8FAFC))
                    : (context.isDark
                        ? const Color(0xFF2B181C)
                        : const Color(0xFFFEF2F2)),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isImg
                      ? context.borderColor
                      : const Color(0xFFFECACA).withValues(alpha: context.isDark ? 0.25 : 0.9),
                ),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (isImg && url.isNotEmpty) ...[
                      CachedNetworkImage(
                        imageUrl: url,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => const Center(
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF10B981),
                            ),
                          ),
                        ),
                        errorWidget: (_, __, ___) => Icon(
                          Icons.broken_image_outlined,
                          size: 30,
                          color: context.textMuted,
                        ),
                      ),
                      Positioned(
                        right: 6,
                        bottom: 6,
                        child: Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.zoom_in_rounded,
                            size: 14,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ] else
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEF4444)
                                  .withValues(alpha: context.isDark ? 0.2 : 0.12),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 28,
                              color: Color(0xFFEF4444),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "PDF Document",
                            style: GoogleFonts.poppins(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: context.isDark
                                  ? const Color(0xFFFCA5A5)
                                  : const Color(0xFFDC2626),
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 9),

          // Title Row
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(
                  isImg
                      ? Icons.image_outlined
                      : Icons.picture_as_pdf_outlined,
                  size: 14,
                  color: isImg
                      ? const Color(0xFF10B981)
                      : const Color(0xFFEF4444),
                ),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                    color: context.textPrimary,
                  ),
                ),
              ),
            ],
          ),

          if (dateText.isNotEmpty) ...[
            const SizedBox(height: 5),
            Row(
              children: [
                Icon(
                  Icons.access_time_rounded,
                  size: 11.5,
                  color: context.textMuted,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    dateText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.poppins(
                      fontSize: 10,
                      color: context.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const Spacer(),
          const SizedBox(height: 10),
          Divider(height: 1, color: context.borderColor),
          const SizedBox(height: 8),

          // Bottom Action Row: View + Download
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 36,
                  child: ElevatedButton.icon(
                    onPressed: url.isNotEmpty
                        ? () => DocumentViewerModal.viewDocument(
                              context: context,
                              remoteUrl: url,
                              label: title,
                            )
                        : null,
                    icon: const Icon(
                      Icons.visibility_rounded,
                      size: 15,
                      color: Colors.white,
                    ),
                    label: Text(
                      "View",
                      style: GoogleFonts.poppins(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF10B981),
                      disabledBackgroundColor:
                          const Color(0xFF10B981).withValues(alpha: 0.45),
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: downloadUrl.isNotEmpty
                    ? () => DocumentViewerModal.openUrl(
                          context,
                          downloadUrl,
                          mode: LaunchMode.externalApplication,
                        )
                    : null,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: context.isDark
                        ? const Color(0xFF1E3A5F).withValues(alpha: 0.45)
                        : const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: context.isDark
                          ? const Color(0xFF334155)
                          : const Color(0xFFBFDBFE),
                    ),
                  ),
                  child: Icon(
                    Icons.download_rounded,
                    size: 17,
                    color: context.isDark
                        ? const Color(0xFF38BDF8)
                        : const Color(0xFF003366),
                  ),
                ),
              ),
              if ((doc['id'] ?? '').isNotEmpty) ...[
                const SizedBox(width: 8),
                InkWell(
                  onTap: () => _confirmDeleteDocument(doc),
                  borderRadius: BorderRadius.circular(9),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: context.isDark
                          ? const Color(0xFFDC2626).withValues(alpha: 0.2)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: context.isDark
                            ? const Color(0xFFDC2626).withValues(alpha: 0.45)
                            : const Color(0xFFFECACA),
                      ),
                    ),
                    child: const Icon(
                      Icons.delete_outline_rounded,
                      size: 17,
                      color: Color(0xFFDC2626),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
