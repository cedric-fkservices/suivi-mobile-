import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../domain/entities/activity_entity.dart';
import '../providers/activity_providers.dart';

class EditActivitySheet extends ConsumerStatefulWidget {
  const EditActivitySheet({required this.activity, super.key});

  final ActivityEntity activity;

  @override
  ConsumerState<EditActivitySheet> createState() => _EditActivitySheetState();
}

class _EditActivitySheetState extends ConsumerState<EditActivitySheet> {
  late final _titre = TextEditingController(text: widget.activity.titre);
  late final _instructions = TextEditingController(
    text: widget.activity.instructions,
  );
  late String _agentId = widget.activity.agentId;
  late DateTime _heurePrevue = widget.activity.heurePrevue;
  late bool _photoObligatoire = widget.activity.photoPreuveObligatoire;

  @override
  void dispose() {
    _titre.dispose();
    _instructions.dispose();
    super.dispose();
  }

  Future<void> _choisirDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _heurePrevue,
      firstDate: DateTime.now().subtract(const Duration(days: 30)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;
    setState(
      () => _heurePrevue = DateTime(
        date.year,
        date.month,
        date.day,
        _heurePrevue.hour,
        _heurePrevue.minute,
      ),
    );
  }

  Future<void> _choisirHeure() async {
    final heure = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_heurePrevue),
    );
    if (heure == null) return;
    setState(
      () => _heurePrevue = DateTime(
        _heurePrevue.year,
        _heurePrevue.month,
        _heurePrevue.day,
        heure.hour,
        heure.minute,
      ),
    );
  }

  Future<void> _enregistrer() async {
    final a = widget.activity;
    if (_titre.text.trim().isEmpty) return;

    final ok = await ref
        .read(activityControllerProvider.notifier)
        .updateActivity(
          id: a.id,
          titre: _titre.text.trim() == a.titre ? null : _titre.text.trim(),
          instructions: _instructions.text.trim() == a.instructions
              ? null
              : _instructions.text.trim(),
          agentId: _agentId == a.agentId ? null : _agentId,
          heurePrevue: _heurePrevue == a.heurePrevue ? null : _heurePrevue,
          photoPreuveObligatoire: _photoObligatoire == a.photoPreuveObligatoire
              ? null
              : _photoObligatoire,
        );
    if (ok && mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final agents = (ref.watch(usersStreamProvider).value ?? const [])
        .where(
          (u) => u.isAgent && (u.actif || u.uid == widget.activity.agentId),
        )
        .toList();
    final isLoading = ref.watch(activityControllerProvider).isLoading;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Modifier l'activité", style: AppTextStyles.headingMd),
            if (widget.activity.repetitionActive)
              const Padding(
                padding: EdgeInsets.only(top: 6),
                child: Text(
                  'Seule cette occurrence est modifiée. Pour les prochaines, modifiez la répétition.',
                  style: AppTextStyles.bodySm,
                ),
              ),
            const SizedBox(height: 16),
            TextField(
              controller: _titre,
              decoration: const InputDecoration(label: RequiredLabel('Titre')),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _instructions,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Instructions'),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: agents.any((u) => u.uid == _agentId)
                  ? _agentId
                  : null,
              decoration: const InputDecoration(
                label: RequiredLabel('Agent assigné'),
              ),
              items: [
                for (final agent in agents)
                  DropdownMenuItem(
                    value: agent.uid,
                    child: Text(
                      agent.actif ? agent.nom : '${agent.nom} (inactif)',
                    ),
                  ),
              ],
              onChanged: (v) => setState(() => _agentId = v ?? _agentId),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _choisirDate,
                    icon: const Icon(Icons.calendar_today_outlined, size: 16),
                    label: Text(DateFr.date(_heurePrevue)),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _choisirHeure,
                    icon: const Icon(Icons.schedule, size: 16),
                    label: Text(DateFr.heure(_heurePrevue)),
                  ),
                ),
              ],
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Photo de preuve obligatoire'),
              value: _photoObligatoire,
              activeTrackColor: AppColors.bgPrimary,
              onChanged: (v) => setState(() => _photoObligatoire = v),
            ),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: isLoading ? null : _enregistrer,
              child: isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppColors.textInverse,
                      ),
                    )
                  : const Text('Enregistrer'),
            ),
          ],
        ),
      ),
    );
  }
}
