import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:myapp/models/document_model.dart';
import 'package:myapp/services/document_service.dart';
import 'package:myapp/utils/app_format.dart';
import 'package:myapp/l10n/l10n_ext.dart';

/// Lists and uploads documents (lease, ID proof, receipts) for a unit or tenant.
class DocumentsSection extends StatefulWidget {
  final String ownerId;
  final String propertyId;
  final String? unitId;
  final String? tenantId;

  const DocumentsSection({
    super.key,
    required this.ownerId,
    required this.propertyId,
    this.unitId,
    this.tenantId,
  });

  @override
  State<DocumentsSection> createState() => _DocumentsSectionState();
}

class _DocumentsSectionState extends State<DocumentsSection> {
  final _service = DocumentService();
  late final Stream<List<DocumentModel>> _stream =
      _service.forProperty(widget.propertyId, unitId: widget.unitId, tenantId: widget.tenantId);
  bool _uploading = false;

  Future<void> _upload() async {
    final messenger = ScaffoldMessenger.of(context);
    final type = await showDialog<String>(
      context: context,
      builder: (ctx) => SimpleDialog(
        title: const Text('Document type'),
        children: documentTypes
            .map((t) => SimpleDialogOption(onPressed: () => Navigator.pop(ctx, t), child: Text(t)))
            .toList(),
      ),
    );
    if (type == null) return;
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: DocumentService.allowedExtensions,
      withData: true,
    );
    final file = result?.files.single;
    if (file == null || file.bytes == null) return;
    setState(() => _uploading = true);
    try {
      await _service.upload(
        ownerId: widget.ownerId,
        propertyId: widget.propertyId,
        unitId: widget.unitId,
        tenantId: widget.tenantId,
        type: type,
        fileName: file.name,
        bytes: file.bytes!,
      );
      messenger.showSnackBar(const SnackBar(content: Text('Document uploaded.')));
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Upload failed: $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _delete(DocumentModel doc) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete document?'),
        content: Text(doc.name),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok != true) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _service.delete(doc);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  String _size(int bytes) => bytes >= 1024 * 1024
      ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
      : '${(bytes / 1024).ceil()} KB';

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(child: Text(context.l10n?.documents ?? 'Documents', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold))),
              _uploading
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                  : TextButton.icon(
                      icon: const Icon(Icons.upload_file_rounded, size: 18),
                      label: Text(context.l10n?.upload ?? 'Upload'),
                      onPressed: _upload,
                    ),
            ],
          ),
          StreamBuilder<List<DocumentModel>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return Text('Documents unavailable.', style: TextStyle(color: Colors.grey.shade500));
              }
              final docs = snap.data ?? const [];
              if (docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text('Lease agreements, ID proofs and receipts you upload appear here (PDF or image, up to 10 MB).',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
                );
              }
              return Column(
                children: docs
                    .map((d) => ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(d.contentType == 'application/pdf'
                              ? Icons.picture_as_pdf_outlined
                              : Icons.image_outlined),
                          title: Text(d.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${d.type} · ${AppFormat.date(d.uploadedAt)} · ${_size(d.size)}'),
                          onTap: () => launchUrl(Uri.parse(d.url), mode: LaunchMode.externalApplication),
                          trailing: IconButton(
                            icon: const Icon(Icons.delete_outline, size: 20),
                            onPressed: () => _delete(d),
                          ),
                        ))
                    .toList(),
              );
            },
          ),
        ],
      ),
    );
  }
}
