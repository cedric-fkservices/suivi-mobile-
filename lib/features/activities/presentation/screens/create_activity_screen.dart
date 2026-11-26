import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/widgets/required_label.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../../../core/utils/date_format.dart';
import '../../../auth/presentation/providers/auth_providers.dart';
import '../../../locations/presentation/providers/location_providers.dart';
import '../../../lots/presentation/providers/lot_providers.dart';
import '../../domain/entities/activity_entity.dart';
import '../../domain/entities/activity_template_entity.dart';
import '../providers/activity_providers.dart';

class CreateActivityScreen extends ConsumerStatefulWidget {
  const CreateActivityScreen({super.key});

  @override
  ConsumerState<CreateActivityScreen> createState() =>
      _CreateActivityScreenState();
}

class _CreateActivityScreenState extends ConsumerState<CreateActivityScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titreController = TextEditingController();
  final _instructionsController = TextEditingController();

  String? _lotId;
  String? _lotCode;
  final Map<String, String> _bacs = {};

  Frequence _frequence = Frequence.quotidienne;
  final Set<int> _joursSemaine = {};
  DateTime? _dateFin;

  String? _type;
  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  String? _agentId;
  String? _agentNom;
  bool _photoPreuveObligatoire = true;
  int? _dureeMinutes;
  bool _repetitionActive = false;

  DateTime? get _heurePrevue {
    if (_selectedDate == null || _selectedTime == null) return null;
    return DateTime(
      _selectedDate!.year,
      _selectedDate!.month,
      _selectedDate!.day,
      _selectedTime!.hour,
      _selectedTime!.minute,
    );
  }

  static const _mois = [
    'janv.',
    'févr.',
    'mars',
    'avr.',
    'mai',
    'juin',
    'juil.',
    'août',
    'sept.',
    'oct.',
    'nov.',
    'déc.',
  ];

  String _formatDate(DateTime date) {
    return '${date.day} ${_mois[date.month - 1]} ${date.year}';
  }

  @override
  void dispose() {
    _titreController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  Future<void> _pickType() async {
    final selected = await showModalBottomSheet<String>(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(
                  'Type d\'activité',
                  style: TextStyle(
                    fontFamily: AppTextStyles.fontFamily,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Consumer(
                builder: (context, ref, _) => ref
                    .watch(activityTypesProvider)
                    .when(
                      data: (types) => types.isEmpty
                          ? const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text(
                                "Aucun type d'activité : ajoutez-en depuis le site web (« Types d'activités »).",
                                textAlign: TextAlign.center,
                              ),
                            )
                          : Flexible(
                              child: ListView(
                                shrinkWrap: true,
                                children: [
                                  for (final type in types)
                                    ListTile(
                                      title: Text(type.nom),
                                      onTap: () =>
                                          Navigator.of(context).pop(type.nom),
                                    ),
                                ],
                              ),
                            ),
                      loading: () => const Padding(
                        padding: EdgeInsets.all(32),
                        child: CircularProgressIndicator(),
                      ),
                      error: (e, _) => Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          '$e',
                          style: const TextStyle(color: AppColors.textDanger),
                        ),
                      ),
                    ),
              ),
            ],
          ),
        );
      },
    );
    if (selected != null) setState(() => _type = selected);
  }

  Future<void> _pickDate() async {
    final result = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (result != null) setState(() => _selectedDate = result);
  }

  Future<void> _pickTime() async {
    final result = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (result != null) setState(() => _selectedTime = result);
  }

  /// Agents choisis, dans l'ordre : le premier est l'agent principal, les autres le secondent.
  final Map<String, String> _agents = {};

  Future<void> _pickAgent() async {
    final choisis = Map<String, String>.of(_agents);
    final valide = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, majFeuille) => Consumer(
          builder: (context, ref, child) {
            final usersAsync = ref.watch(usersStreamProvider);

            return SafeArea(
              child: usersAsync.when(
                data: (users) {
                  final agents = users.where((u) => u.isAgent).toList();

                  if (agents.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(24),
                      child: Center(
                        child: Text(
                          'Aucun agent disponible.\nCréez un agent dans la section Utilisateurs.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTextStyles.fontFamily,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    );
                  }

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Assigner un ou plusieurs agents',
                            style: TextStyle(
                              fontFamily: AppTextStyles.fontFamily,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Le premier choisi est l\'agent principal.',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      Flexible(
                        child: ListView(
                          shrinkWrap: true,
                          children: [
                            for (final agent in agents)
                              CheckboxListTile(
                                value: choisis.containsKey(agent.uid),
                                title: Text(
                                  agent.nom,
                                  style: const TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  choisis.keys.firstOrNull == agent.uid
                                      ? '${agent.telephone} · principal'
                                      : agent.telephone,
                                  style: const TextStyle(
                                    fontFamily: AppTextStyles.fontFamily,
                                    fontSize: 13,
                                    color: AppColors.textSecondary,
                                  ),
                                ),
                                onChanged: (v) => majFeuille(() {
                                  if (v == true) {
                                    choisis[agent.uid] = agent.nom;
                                  } else {
                                    choisis.remove(agent.uid);
                                  }
                                }),
                              ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: SizedBox(
                          width: double.infinity,
                          child: ElevatedButton(
                            onPressed: choisis.isEmpty
                                ? null
                                : () => Navigator.of(context).pop(true),
                            child: const Text('Valider'),
                          ),
                        ),
                      ),
                    ],
                  );
                },
                loading: () => const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, stack) => Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Erreur de chargement : $err',
                      style: const TextStyle(color: AppColors.textDanger),
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );

    if (valide == true) {
      setState(() {
        _agents
          ..clear()
          ..addAll(choisis);
        _agentId = _agents.keys.firstOrNull;
        _agentNom = _agents.isEmpty ? null : _agents.values.join(', ');
      });
    }
  }

  Future<void> _pickLot() async {
    final lots = (ref.read(lotsStreamProvider).value ?? const [])
        .where((l) => l.isActif)
        .toList();
    final choix = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text('Cycle', style: AppTextStyles.headingMd),
            ),
            ListTile(
              title: const Text('Aucun cycle'),
              onTap: () => Navigator.of(context).pop(''),
            ),
            for (final lot in lots)
              ListTile(
                title: Text(lot.code),
                subtitle: Text(
                  '${lot.espece} · ${lot.affectations.isEmpty ? lot.emplacementNom : lot.affectations.map((a) => a.emplacementNom).join(', ')}',
                ),
                onTap: () => Navigator.of(context).pop(lot.id),
              ),
          ],
        ),
      ),
    );
    if (choix == null) return;
    setState(() {
      if (choix.isEmpty) {
        _lotId = null;
        _lotCode = null;
        return;
      }
      final lot = lots.firstWhere((l) => l.id == choix);
      _lotId = lot.id;
      _lotCode = lot.code;
      _bacs.clear();
      if (lot.affectations.isNotEmpty) {
        for (final a in lot.affectations) {
          _bacs[a.emplacementId] = a.emplacementNom;
        }
      } else if (lot.emplacementId.isNotEmpty) {
        _bacs[lot.emplacementId] = lot.emplacementNom;
      }
    });
  }

  Future<void> _pickEmplacement() async {
    final emplacements = ref.read(locationsStreamProvider).value ?? const [];
    final choisis = {..._bacs.keys};
    final valide = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, majFeuille) => SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Bacs', style: AppTextStyles.headingMd),
                ),
              ),
              CheckboxListTile(
                title: const Text('Tous les bacs'),
                value:
                    emplacements.isNotEmpty &&
                    choisis.length == emplacements.length,
                onChanged: (v) => majFeuille(() {
                  choisis.clear();
                  if (v == true) choisis.addAll(emplacements.map((e) => e.id));
                }),
              ),
              const Divider(height: 1),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final e in emplacements)
                      CheckboxListTile(
                        title: Text(e.nom),
                        value: choisis.contains(e.id),
                        onChanged: (v) => majFeuille(() {
                          if (v == true) {
                            choisis.add(e.id);
                          } else {
                            choisis.remove(e.id);
                          }
                        }),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text('Valider'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (valide != true) return;
    setState(() {
      _bacs
        ..clear()
        ..addEntries(
          emplacements
              .where((e) => choisis.contains(e.id))
              .map((e) => MapEntry(e.id, e.nom)),
        );
    });
  }

  Future<void> _pickDateFin() async {
    final debut = _selectedDate ?? DateTime.now();
    final date = await showDatePicker(
      context: context,
      helpText: 'Dernier jour de la répétition',
      initialDate: _dateFin ?? debut.add(const Duration(days: 30)),
      firstDate: debut,
      lastDate: debut.add(const Duration(days: 365 * 3)),
    );
    if (date != null) setState(() => _dateFin = date);
  }

  void _onCreateActivity() async {
    if (_type == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner un type d\'activité.'),
        ),
      );
      return;
    }

    if (_heurePrevue == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez sélectionner la date et l\'heure.'),
        ),
      );
      return;
    }

    if (_agentId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez assigner un agent.')),
      );
      return;
    }

    if (_lotId == null && _bacs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choisissez un cycle ou au moins un bac.'),
        ),
      );
      return;
    }

    if (_repetitionActive &&
        _frequence == Frequence.hebdomadaire &&
        _joursSemaine.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Choisissez au moins un jour de la semaine.'),
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      FocusScope.of(context).unfocus();

      final lots = ref.read(lotsStreamProvider).value ?? const [];
      String? cycleDuBac(String bacId) {
        if (_lotId != null) return _lotId;
        for (final lot in lots) {
          if (lot.isActif &&
              lot.affectations.any((a) => a.emplacementId == bacId)) {
            return lot.id;
          }
        }
        return null;
      }

      Future<bool> creer(String? bacId) => ref
          .read(activityControllerProvider.notifier)
          .createActivity(
            type: _type!,
            titre: _titreController.text.trim(),
            instructions: _instructionsController.text.trim(),
            lotId: bacId == null ? _lotId : cycleDuBac(bacId),
            emplacementId: bacId,
            heurePrevue: _heurePrevue!,
            agentId: _agentId!,
            autresAgentIds: _agents.keys.skip(1).toList(),
            photoPreuveObligatoire: _photoPreuveObligatoire,
            dureeMinutes: _dureeMinutes,
            repetition: _repetitionActive
                ? RepetitionParams(
                    frequence: _frequence,
                    joursSemaine: _joursSemaine.toList()..sort(),
                    dateFin: _dateFin,
                  )
                : null,
          );

      var ok = true;
      if (_bacs.isEmpty) {
        ok = await creer(null);
      } else {
        for (final bacId in _bacs.keys) {
          ok = await creer(bacId);
          if (!ok) break;
        }
      }

      if (mounted) {
        if (ok) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Activité créée et assignée avec succès !'),
              backgroundColor: AppColors.textSuccess,
            ),
          );
          Navigator.of(context).pop();
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Garde les flux actifs : les sélecteurs de cycle et de bacs lisent leur dernière valeur au clic.
    ref.watch(locationsStreamProvider);
    ref.watch(lotsStreamProvider);
    ref.listen<AsyncValue<void>>(activityControllerProvider, (previous, next) {
      if (next.hasError) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(next.error.toString()),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    });

    final activityState = ref.watch(activityControllerProvider);
    final isLoading = activityState.isLoading;

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'Retour',
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 44,
                      minHeight: 44,
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Expanded(
                    child: Text(
                      'Nouvelle activité',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 17,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _FieldLabel("Type d'activité", required: true),
                      const SizedBox(height: 6),
                      _SelectorField(
                        value: _type ?? 'Sélectionner',
                        onTap: _pickType,
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Libellé', required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _titreController,
                        decoration: const InputDecoration(
                          hintText: 'Ex: Nourrir Bac 3',
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Veuillez entrer un libellé';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Instructions', required: true),
                      const SizedBox(height: 6),
                      TextFormField(
                        controller: _instructionsController,
                        minLines: 3,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          hintText:
                              "300 g d'aliment 4mm, répartis à la surface…",
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Veuillez entrer des instructions';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel('Cycle (ou choisir des bacs)'),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _lotCode ?? 'Aucun',
                                  onTap: _pickLot,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel('Bacs (ou choisir un cycle)'),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _bacs.isEmpty
                                      ? 'Aucun'
                                      : _bacs.length ==
                                              (ref
                                                      .read(
                                                        locationsStreamProvider,
                                                      )
                                                      .value
                                                      ?.length ??
                                                  -1)
                                      ? 'Tous les bacs'
                                      : _bacs.values.join(', '),
                                  onTap: _pickEmplacement,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel('Date', required: true),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _selectedDate == null
                                      ? 'Sélectionner'
                                      : _formatDate(_selectedDate!),
                                  onTap: _pickDate,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const _FieldLabel('Heure', required: true),
                                const SizedBox(height: 6),
                                _SelectorField(
                                  value: _selectedTime == null
                                      ? 'Sélectionner'
                                      : _selectedTime!.format(context),
                                  onTap: _pickTime,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Assigné à', required: true),
                      const SizedBox(height: 6),
                      _SelectorField(
                        value: _agentNom ?? 'Sélectionner un ou plusieurs agents',
                        onTap: _pickAgent,
                      ),
                      const SizedBox(height: 12),
                      const _FieldLabel('Durée limite (minuteur)'),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          for (final minutes in const <int?>[
                            null,
                            15,
                            30,
                            45,
                            60,
                            120,
                          ])
                            ChoiceChip(
                              label: Text(
                                minutes == null
                                    ? 'Sans limite'
                                    : ActivityEntity.libelleDuree(minutes),
                              ),
                              selected: _dureeMinutes == minutes,
                              onSelected: (_) =>
                                  setState(() => _dureeMinutes = minutes),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        "Le compte à rebours démarre quand l'agent lance l'activité.",
                        style: AppTextStyles.bodySm,
                      ),
                      const SizedBox(height: 12),
                      _ToggleRow(
                        label: 'Photo de preuve obligatoire',
                        value: _photoPreuveObligatoire,
                        onChanged: (value) =>
                            setState(() => _photoPreuveObligatoire = value),
                      ),
                      const SizedBox(height: 12),
                      _ToggleRow(
                        label: 'Répéter cette activité',
                        value: _repetitionActive,
                        onChanged: (value) =>
                            setState(() => _repetitionActive = value),
                      ),
                      if (_repetitionActive) ...[
                        const SizedBox(height: 12),
                        const _FieldLabel('Fréquence', required: true),
                        const SizedBox(height: 6),
                        SegmentedButton<Frequence>(
                          segments: [
                            for (final f in Frequence.values)
                              ButtonSegment(value: f, label: Text(f.label)),
                          ],
                          selected: {_frequence},
                          showSelectedIcon: false,
                          onSelectionChanged: (s) =>
                              setState(() => _frequence = s.first),
                        ),
                        if (_frequence == Frequence.hebdomadaire) ...[
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            children: [
                              for (var jour = 1; jour <= 7; jour++)
                                FilterChip(
                                  label: Text(DateFr.joursCourts[jour - 1]),
                                  selected: _joursSemaine.contains(jour),
                                  onSelected: (sel) => setState(() {
                                    sel
                                        ? _joursSemaine.add(jour)
                                        : _joursSemaine.remove(jour);
                                  }),
                                ),
                            ],
                          ),
                        ],
                        if (_frequence == Frequence.mensuelle)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text(
                              "Chaque mois, le même jour que la date choisie (le dernier jour du mois si ce jour n'existe pas).",
                              style: TextStyle(
                                fontFamily: AppTextStyles.fontFamily,
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        const SizedBox(height: 12),
                        const _FieldLabel("Jusqu'au (facultatif)"),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Expanded(
                              child: _SelectorField(
                                value: _dateFin == null
                                    ? 'Sans fin'
                                    : DateFr.date(_dateFin!),
                                onTap: _pickDateFin,
                              ),
                            ),
                            if (_dateFin != null)
                              IconButton(
                                tooltip: 'Sans fin',
                                onPressed: () =>
                                    setState(() => _dateFin = null),
                                icon: const Icon(Icons.close),
                              ),
                          ],
                        ),
                      ],
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
              ),
            ),
            DecoratedBox(
              decoration: const BoxDecoration(
                color: AppColors.bgSurface,
                border: Border(top: BorderSide(color: AppColors.borderDefault)),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: ElevatedButton(
                  onPressed: isLoading ? null : _onCreateActivity,
                  child: isLoading
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.textInverse,
                          ),
                        )
                      : const Text('Créer et assigner'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text, {this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) {
    return Text.rich(
      TextSpan(text: text, children: [if (required) requiredStar]),
      style: const TextStyle(
        fontFamily: AppTextStyles.fontFamily,
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: AppColors.textSecondary,
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  const _ToggleRow({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.bgSurface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderDefault),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontFamily: AppTextStyles.fontFamily,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeTrackColor: AppColors.bgPrimary,
          ),
        ],
      ),
    );
  }
}

class _SelectorField extends StatelessWidget {
  const _SelectorField({required this.value, required this.onTap});

  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.bgSurface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderDefault),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontFamily: AppTextStyles.fontFamily,
                  fontSize: 14,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }
}
