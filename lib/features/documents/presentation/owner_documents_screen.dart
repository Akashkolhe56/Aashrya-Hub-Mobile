import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/network/api_client.dart';
import '../../../core/providers/core_providers.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/domain_models.dart';
import '../../../shared/widgets/app_widgets.dart';
import '../../../theme/app_theme.dart';
import '../../owner_dashboard/presentation/owner_home_shell.dart';

final documentsVaultProvider =
    FutureProvider.autoDispose.family<List<DocumentModel>, String?>((ref, category) async {
  final res = await ref.read(apiClientProvider).get(
    '/documents',
    query: {if (category != null && category != 'ALL') 'category': category},
  );
  final raw = (res['items'] as List<dynamic>?) ?? (res['documents'] as List<dynamic>?) ?? const [];
  return raw.map((e) => DocumentModel.fromJson(e as Map<String, dynamic>)).toList();
});

class DocumentsVaultScreen extends ConsumerStatefulWidget {
  const DocumentsVaultScreen({super.key});

  @override
  ConsumerState<DocumentsVaultScreen> createState() => _DocumentsVaultScreenState();
}

class _DocumentsVaultScreenState extends ConsumerState<DocumentsVaultScreen> {
  String _categoryFilter = 'ALL';

  Future<void> _openUploadDialog(bool isOwner) async {
    final properties = isOwner ? await ref.read(ownerPropertiesProvider.future) : const <PropertyModel>[];
    if (!mounted) return;

    String category = isOwner ? 'RENTAL_AGREEMENT' : 'TENANT_KYC';
    String? propertyId = properties.isNotEmpty ? properties.first.id : null;
    bool isSensitive = category == 'TENANT_KYC';

    final categories = isOwner
        ? const [
            'RENTAL_AGREEMENT',
            'TENANT_KYC',
            'PROPERTY_DOC',
            'MOVE_IN_INSPECTION',
            'MOVE_OUT_INSPECTION',
            'MAINTENANCE_INVOICE',
            'EXPENSE_RECEIPT',
            'UPI_QR_IMAGE',
            'OTHER',
          ]
        : const [
            'TENANT_KYC',
            'PAYMENT_PROOF',
            'OTHER',
          ];

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Upload to Private Document Vault',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: category,
                decoration: const InputDecoration(labelText: 'Document Category'),
                items: categories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c.replaceAll('_', ' '))))
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setSheetState(() {
                      category = v;
                      isSensitive = v == 'TENANT_KYC';
                    });
                  }
                },
              ),
              if (isOwner && properties.isNotEmpty) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  value: propertyId,
                  decoration: const InputDecoration(labelText: 'Property (Optional)'),
                  items: properties
                      .map((p) => DropdownMenuItem(value: p.id, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) => setSheetState(() => propertyId = v),
                ),
              ],
              SwitchListTile(
                title: const Text('Mark as Sensitive Document (KYC / ID)'),
                value: isSensitive,
                onChanged: (v) => setSheetState(() => isSensitive = v),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                icon: const Icon(Icons.upload_file_rounded),
                label: const Text('Choose File & Upload'),
                onPressed: () async {
                  final picked = await FilePicker.platform.pickFiles(
                    type: FileType.custom,
                    allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
                  );
                  if (picked == null || picked.files.single.path == null) return;
                  final f = picked.files.single;
                  try {
                    await ref.read(apiClientProvider).uploadMultipart(
                      '/documents/upload',
                      filePath: f.path!,
                      fileName: f.name,
                      fields: {
                        'category': category,
                        if (propertyId != null) 'propertyId': propertyId!,
                        'isSensitive': isSensitive ? 'true' : 'false',
                      },
                    );
                    if (ctx.mounted) Navigator.pop(ctx, true);
                  } on ApiException catch (e) {
                    if (ctx.mounted) {
                      ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.message)));
                    }
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true) {
      ref.invalidate(documentsVaultProvider(_categoryFilter));
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Document encrypted & uploaded to private storage.')),
        );
      }
    }
  }

  Future<void> _openDocument(DocumentModel d) async {
    try {
      final res = await ref.read(apiClientProvider).get('/documents/${d.id}/download-url');
      final url = res['url'] as String?;
      if (url != null && url.isNotEmpty) {
        final uri = Uri.tryParse(url);
        if (uri != null) {
          await launchUrl(uri, mode: LaunchMode.externalApplication);
        }
      }
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.message)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isOwner = ref.watch(authNotifierProvider).user?.role == UserRole.owner;
    final asyncDocs = ref.watch(documentsVaultProvider(_categoryFilter));
    final isOffline = ref.watch(isOfflineProvider);

    const filterOptions = [
      'ALL',
      'TENANT_KYC',
      'RENTAL_AGREEMENT',
      'PROPERTY_DOC',
      'PAYMENT_PROOF',
      'EXPENSE_RECEIPT',
      'MAINTENANCE_INVOICE',
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('Private Document Vault')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openUploadDialog(isOwner),
        icon: const Icon(Icons.upload_file_rounded),
        label: const Text('Upload Document'),
      ),
      body: Column(
        children: [
          if (isOffline)
            OfflineBanner(onRetry: () => ref.invalidate(documentsVaultProvider(_categoryFilter))),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: filterOptions.map((c) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(c.replaceAll('_', ' ')),
                    selected: _categoryFilter == c,
                    onSelected: (_) => setState(() => _categoryFilter = c),
                  ),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => ref.refresh(documentsVaultProvider(_categoryFilter).future),
              child: asyncDocs.when(
                loading: () => const LoadingStateView(label: 'Loading private documents…'),
                error: (err, _) => ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ErrorStateCard(
                      error: err,
                      onRetry: () => ref.invalidate(documentsVaultProvider(_categoryFilter)),
                    ),
                  ],
                ),
                data: (docs) {
                  if (docs.isEmpty) {
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: const [
                        EmptyStateCard(
                          title: 'No documents found',
                          description:
                              'Agreements, KYC uploads, payment proofs, and receipts are stored privately with signed access URLs.',
                        ),
                      ],
                    );
                  }
                  return ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
                    itemCount: docs.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final d = docs[idx];
                      return Card(
                        child: ListTile(
                          title: Text(d.fileName, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text(
                            '${d.documentCategory.replaceAll('_', ' ')} · ${formatDateShort(d.createdAt)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (d.isSensitive) const StatusBadge(status: 'SENSITIVE'),
                              IconButton(
                                tooltip: 'Download via signed URL',
                                icon: const Icon(Icons.download_rounded, color: AppColors.teal),
                                onPressed: () => _openDocument(d),
                              ),
                              if (isOwner)
                                IconButton(
                                  tooltip: 'Delete document',
                                  icon: const Icon(Icons.delete_outline, color: AppColors.danger),
                                  onPressed: () async {
                                    try {
                                      await ref.read(apiClientProvider).delete('/documents/${d.id}');
                                      ref.invalidate(documentsVaultProvider(_categoryFilter));
                                    } on ApiException catch (e) {
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(context)
                                            .showSnackBar(SnackBar(content: Text(e.message)));
                                      }
                                    }
                                  },
                                ),
                            ],
                          ),
                          onTap: () => _openDocument(d),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
