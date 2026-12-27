import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../data/repository.dart';
import '../domain/models.dart';
import '../domain/money.dart';
import '../state.dart';
import '../ui/slip.dart';
import '../ui/theme.dart';
import '../ui/widgets.dart';

class ExpenseDetailScreen extends ConsumerWidget {
  const ExpenseDetailScreen({super.key, required this.ledger, required this.expenseId});

  final Ledger ledger;
  final String expenseId;

  Future<void> _delete(BuildContext context, WidgetRef ref, Expense expense) async {
    final confirmed = await confirm(
      context,
      title: '“${expense.title}” silinsin mi?',
      body: 'Herkesin payı geri alınır. Fiş ve yorumlar da silinir. Bu işlem geri alınamaz.',
      action: 'Harcamayı sil',
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(repositoryProvider).deleteExpense(expense.id);
      if (!context.mounted) return;
      showMessage(context, 'Harcama silindi.');
      context.pop();
    } on Exception catch (error) {
      if (context.mounted) showMessage(context, errorText(error));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final expense = ledger.expenses.where((expense) => expense.id == expenseId).firstOrNull;
    if (expense == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Guidance(
          title: 'Bu harcama silinmiş',
          body: 'Gruptaki diğer harcamalara geri dönebilirsin.',
        ),
      );
    }
    final userId = ref.watch(userIdProvider).valueOrNull ?? '';
    final canEdit = ledger.canEdit(expense, userId);
    final currency = ledger.group.currency;
    final isForeign = expense.currency != currency;
    final creator = ledger.member(expense.createdBy);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Harcama'),
        actions: [
          if (canEdit) ...[
            IconButton(
              tooltip: 'Harcamayı düzenle',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/groups/${ledger.group.id}/expenses/${expense.id}/edit'),
            ),
            IconButton(
              tooltip: 'Harcamayı sil',
              icon: const Icon(Icons.delete_outline),
              onPressed: () => _delete(context, ref, expense),
            ),
          ],
        ],
      ),
      body: ListView(
        padding: pagePadding,
        children: [
          Text(expense.title, style: context.text.headlineMedium),
          const SizedBox(height: 4),
          Text(
            '${categories[expense.categoryId]}, ${formatFullDay(expense.spentOn)}',
            style: context.text.bodyMedium?.copyWith(color: context.scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          Slip(
            children: [
              for (final share in expense.shares)
                SlipRow(ledger.member(share.userId).name, formatMoney(share.baseShare, currency)),
              const SlipRule(),
              SlipRow(
                '${ledger.member(expense.paidBy).name} ödedi',
                formatMoney(expense.baseAmount, currency),
                strong: true,
              ),
              if (isForeign) ...[
                const SizedBox(height: 8),
                Text(
                  '${formatMoney(expense.amount, expense.currency)} harcandı. '
                  '${formatDay(expense.spentOn)} kuru: 1 ${expense.currency} = ${formatRate(expense.rate)} $currency',
                  style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
                ),
              ],
            ],
          ),
          if (expense.note.isNotEmpty) ...[
            const SectionTitle('Not'),
            Text(expense.note, style: context.text.bodyMedium),
          ],
          if (expense.receipts.isNotEmpty || canEdit)
            _Receipts(ledger: ledger, expense: expense, canEdit: canEdit),
          _Comments(ledger: ledger, expense: expense, canWrite: ledger.member(userId).role.canWrite),
          const SizedBox(height: 24),
          Text(
            '${creator.name} ekledi, ${formatMoment(expense.createdAt)}',
            style: context.text.bodySmall?.copyWith(color: context.scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _Receipts extends ConsumerWidget {
  const _Receipts({required this.ledger, required this.expense, required this.canEdit});

  final Ledger ledger;
  final Expense expense;
  final bool canEdit;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Fotoğraf çek'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Galeriden seç'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final XFile? photo;
    try {
      photo = await ImagePicker().pickImage(source: source, maxWidth: 1600, imageQuality: 80);
    } on Exception {
      if (context.mounted) {
        showMessage(context, 'Fotoğrafa ulaşılamadı. Uygulamanın kamera ve galeri iznini aç.');
      }
      return;
    }
    if (photo == null) return;
    final bytes = await photo.readAsBytes();
    // Compressing re-encodes to JPEG except for PNG sources.
    final isPng = bytes.length > 4 && bytes[0] == 0x89 && bytes[1] == 0x50;
    await ref
        .read(repositoryProvider)
        .addReceipt(ledger.group.id, expense.id, bytes, isPng ? 'image/png' : 'image/jpeg');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SectionTitle('Fiş'),
      if (expense.receipts.isNotEmpty)
        SizedBox(
          height: 140,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: expense.receipts.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) => _ReceiptImage(
              key: ValueKey(expense.receipts[index]),
              path: expense.receipts[index],
              repository: ref.watch(repositoryProvider),
            ),
          ),
        ),
      if (canEdit)
        ActionButton(
          'Fiş ekle',
          style: ActionStyle.text,
          icon: Icons.add_a_photo_outlined,
          onPressed: () => _add(context, ref),
        ),
    ],
  );
}

class _ReceiptImage extends StatefulWidget {
  const _ReceiptImage({super.key, required this.path, required this.repository});

  final String path;
  final Repository repository;

  @override
  State<_ReceiptImage> createState() => _ReceiptImageState();
}

class _ReceiptImageState extends State<_ReceiptImage> {
  late final _bytes = widget.repository.receipt(widget.path);

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _bytes,
    builder: (context, snapshot) => SizedBox(
      width: 110,
      child: switch (snapshot) {
        AsyncSnapshot(hasData: true, :final data?) => Semantics(
          button: true,
          label: 'Fişi büyüt',
          child: GestureDetector(
            onTap: () => showDialog<void>(
              context: context,
              builder: (_) => Dialog(child: InteractiveViewer(child: Image.memory(data))),
            ),
            child: Image.memory(data, fit: BoxFit.cover),
          ),
        ),
        AsyncSnapshot(hasError: true) => const Center(
          child: Text('Fiş yüklenemedi', textAlign: TextAlign.center),
        ),
        _ => const Center(child: CircularProgressIndicator()),
      },
    ),
  );
}

class _Comments extends ConsumerStatefulWidget {
  const _Comments({required this.ledger, required this.expense, required this.canWrite});

  final Ledger ledger;
  final Expense expense;
  final bool canWrite;

  @override
  ConsumerState<_Comments> createState() => _CommentsState();
}

class _CommentsState extends ConsumerState<_Comments> {
  final _body = TextEditingController();

  @override
  void dispose() {
    _body.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final body = _body.text.trim();
    if (body.isEmpty) return;
    await ref.read(repositoryProvider).addComment(widget.expense.id, body);
    _body.clear();
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      const SectionTitle('Yorumlar'),
      AsyncView(
        value: ref.watch(commentsProvider(widget.expense.id)),
        onRetry: () => ref.invalidate(commentsProvider(widget.expense.id)),
        builder: (comments) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (comments.isEmpty) Text('Henüz yorum yok.', style: context.text.bodyMedium),
            for (final comment in comments)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Avatar.member(widget.ledger.member(comment.userId)),
                title: Text(comment.body, style: context.text.bodyMedium),
                subtitle: Text(
                  '${widget.ledger.member(comment.userId).name}, ${formatMoment(comment.createdAt)}',
                ),
              ),
          ],
        ),
      ),
      if (widget.canWrite) ...[
        const SizedBox(height: 8),
        TextField(
          controller: _body,
          maxLength: 500,
          minLines: 1,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(labelText: 'Yorum yaz', counterText: ''),
        ),
        Align(
          alignment: Alignment.centerRight,
          child: ActionButton('Yorumu gönder', style: ActionStyle.text, onPressed: _send),
        ),
      ],
    ],
  );
}
