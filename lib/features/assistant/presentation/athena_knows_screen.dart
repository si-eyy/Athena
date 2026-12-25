import 'package:athena/core/router/app_router.dart';
import 'package:athena/core/supabase/fresh_session.dart';
import 'package:athena/core/theme/app_colors.dart';
import 'package:athena/core/theme/athena_tokens.dart';
import 'package:athena/features/assistant/application/athena_memory.dart';
import 'package:athena/features/assistant/application/chat_controller.dart';
import 'package:athena/features/assistant/domain/athena_store.dart';
import 'package:athena/features/assistant/presentation/chat_page.dart';
import 'package:athena/features/assistant/presentation/chat_parts.dart';
import 'package:athena/features/assistant/presentation/offline_athena_sheet.dart';
import 'package:athena/features/home/presentation/home_parts.dart';
import 'package:athena/l10n/app_strings.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// What Athena has been told about the user and their partner, to read,
/// correct, add to or delete.
class AthenaKnowsScreen extends ConsumerWidget {
  const AthenaKnowsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(memoryProvider);
    final partner = ref.watch(partnerProvider)?.label ?? '';

    List<Widget> section(MemoryAbout about, String title, String empty) {
      final mine = [
        for (final m in notes.value ?? const <AthenaMemory>[])
          if (m.about == about) m,
      ];
      return [
        ChatGroupLabel(title),
        ChatGroupCard(
          children: [
            if (mine.isEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
                child: Text(
                  empty,
                  style: ChatSpec.text(
                    context,
                    13,
                    color: ChatSpec.body(context),
                    height: 19 / 13,
                  ),
                ),
              ),
            for (final m in mine)
              ChatGroupRow(
                title: m.text,
                maxLines: 6,
                onTap: () => _showNoteSheet(context, about, note: m),
                trailing: ChatRowButton(
                  icon: Icons.delete_outline_rounded,
                  label: '${AppStrings.knowsForget}: ${m.text}',
                  onPressed: () =>
                      ref.read(memoryProvider.notifier).forget(m.id),
                ),
              ),
            _AddRow(onTap: () => _showNoteSheet(context, about)),
          ],
        ),
        const SizedBox(height: 22),
      ];
    }

    return ChatPage(
      title: AppStrings.knowsTitle,
      onBack: () =>
          context.canPop() ? context.pop() : context.go(AppRoutes.athena),
      child: switch (notes) {
        AsyncValue(hasValue: false, :final error?) => ChatPageNotice(
          title: AppStrings.knowsFailed,
          body: loadErrorText(error),
          action: AppStrings.tryAgain,
          onAction: notes.isLoading
              ? null
              : () => ref.invalidate(memoryProvider),
        ),
        AsyncValue(hasValue: false) => const ChatPageLoading(),
        _ => ListView(
          padding: ChatPage.listPadding(context),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 20),
              child: Text(
                AppStrings.knowsIntro,
                style: ChatSpec.text(
                  context,
                  14,
                  color: ChatSpec.body(context),
                  height: 20 / 14,
                ),
              ),
            ),
            ...section(
              MemoryAbout.me,
              AppStrings.knowsYou,
              AppStrings.knowsYouEmpty,
            ),
            ...section(
              MemoryAbout.partner,
              AppStrings.knowsPartner(partner),
              AppStrings.knowsPartnerEmpty,
            ),
          ],
        ),
      },
    );
  }
}

class _AddRow extends StatelessWidget {
  const _AddRow({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    child: SizedBox(
      height: 48,
      child: Row(
        children: [
          const SizedBox(width: 16),
          Icon(Icons.add_rounded, size: 20, color: ChatSpec.blueInk(context)),
          const SizedBox(width: 8),
          Text(
            AppStrings.knowsAdd,
            style: ChatSpec.text(
              context,
              14,
              weight: FontWeight.w600,
              color: ChatSpec.blueInk(context),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Writes a new note, or changes [note].
Future<void> _showNoteSheet(
  BuildContext context,
  MemoryAbout about, {
  AthenaMemory? note,
}) => showModalBottomSheet<void>(
  context: context,
  useRootNavigator: true,
  useSafeArea: true,
  isScrollControlled: true,
  backgroundColor: Colors.transparent,
  elevation: 0,
  barrierColor: const Color(0x591A1D20),
  builder: (context) => _NoteSheet(about: about, note: note),
);

class _NoteSheet extends ConsumerStatefulWidget {
  const _NoteSheet({required this.about, this.note});

  final MemoryAbout about;
  final AthenaMemory? note;

  @override
  ConsumerState<_NoteSheet> createState() => _NoteSheetState();
}

class _NoteSheetState extends ConsumerState<_NoteSheet> {
  late final _text = TextEditingController(text: widget.note?.text)
    ..addListener(() => setState(() {}));

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final text = _text.text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (text.isEmpty) return;
    final memory = ref.read(memoryProvider.notifier);
    final note = widget.note;
    note == null ? memory.add(widget.about, text) : memory.edit(note.id, text);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final partner = widget.about == MemoryAbout.partner;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        margin: const EdgeInsets.all(12),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(
          color: HomeSpec.card(context),
          borderRadius: BorderRadius.circular(22),
          boxShadow: ChatSpec.lift(0.12),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.note == null ? AppStrings.knowsAdd : AppStrings.knowsEdit,
              style: ChatSpec.text(context, 17, weight: FontWeight.w600),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: _text,
              autofocus: true,
              minLines: 1,
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              inputFormatters: [
                LengthLimitingTextInputFormatter(AthenaMemory.maxLength),
              ],
              onSubmitted: (_) => _save(),
              style: ChatSpec.text(context, 15),
              cursorColor: ChatSpec.blueInk(context),
              decoration: InputDecoration(
                filled: true,
                fillColor: context.pick(
                  AppColors.neutralTint,
                  AppColors.darkInput,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 14,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide.none,
                ),
                hintText: partner
                    ? AppStrings.knowsPartnerHint
                    : AppStrings.knowsHint,
                hintStyle: ChatSpec.text(
                  context,
                  15,
                  color: ChatSpec.muted(context),
                ),
              ),
            ),
            const SizedBox(height: 16),
            ChatWideButton(
              AppStrings.knowsSave,
              _text.text.trim().isEmpty ? null : _save,
            ),
          ],
        ),
      ),
    );
  }
}
