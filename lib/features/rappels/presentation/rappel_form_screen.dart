import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/date_heure.dart';
import '../../../core/widgets/required_label.dart';
import '../../locations/presentation/providers/location_providers.dart';
import '../data/rappel_models.dart';
import 'rappels_providers.dart';

class RappelFormScreen extends ConsumerStatefulWidget {
  const RappelFormScreen({this.rappel, super.key});

  final RappelEntity? rappel;

  @override
  ConsumerState<RappelFormScreen> createState() => _RappelFormScreenState();
}

class _RappelFormScreenState extends ConsumerState<RappelFormScreen> {
  late final TextEditingController _titre = TextEditingController(
    text: widget.rappel?.titre ?? '',
  );
  late final TextEditingController _message = TextEditingController(
    text: widget.rappel?.message ?? '',
  );
  late DateTime? _dateHeure = widget.rappel?.dateHeure;
  late int _avance = widget.rappel?.avanceMinutes ?? 0;
  late final Set<String> _emplacements = {...?widget.rappel?.emplacementIds};
  bool _enCours = false;

  @override
  void dispose() {
    _titre.dispose();
    _message.dispose();
    super.dispose();
  }

  Future<void> _choisirDateHeure() async {
    final maintenant = DateTime.now();
    final depart = _dateHeure != null && _dateHeure!.isAfter(maintenant)
        ? _dateHeure!
        : maintenant.add(const Duration(hours: 1));

    final jour = await showDatePicker(
      context: context,
      helpText: 'Jour du rappel',
      initialDate: depart,
      firstDate: DateTime(maintenant.year, maintenant.month, maintenant.day),
      lastDate: DateTime(maintenant.year + 2),
    );
    if (jour == null || !mounted) return;

    final heure = await showTimePicker(
      context: context,
      helpText: 'Heure du rappel',
      initialTime: TimeOfDay.fromDateTime(depart),
    );
    if (heure == null) return;

    setState(() {
      _dateHeure = DateTime(
        jour.year,
        jour.month,
        jour.day,
        heure.hour,
        heure.minute,
      );
    });
  }

  Future<void> _enregistrer() async {
    final messageur = ScaffoldMessenger.of(context);
    if (_titre.text.trim().isEmpty) {
      messageur.showSnackBar(
        const SnackBar(content: Text('Indiquez ce qu’il faut vous rappeler.')),
      );
      return;
    }
    if (_dateHeure == null) {
      messageur.showSnackBar(
        const SnackBar(content: Text('Choisissez le jour et l’heure.')),
      );
      return;
    }

    setState(() => _enCours = true);
    final service = ref.read(rappelServiceProvider);
    try {
      if (widget.rappel == null) {
        await service.creer(
          titre: _titre.text,
          message: _message.text,
          dateHeure: _dateHeure!,
          avanceMinutes: _avance,
          emplacementIds: _emplacements.toList(),
        );
      } else {
        await service.modifier(
          id: widget.rappel!.id,
          titre: _titre.text,
          message: _message.text,
          dateHeure: _dateHeure!,
          avanceMinutes: _avance,
          emplacementIds: _emplacements.toList(),
        );
      }
      ref.invalidate(rappelsProvider);
      if (!mounted) return;
      Navigator.of(context).pop();
      messageur.showSnackBar(
        SnackBar(
          content: Text(
            widget.rappel == null ? 'Rappel programmé.' : 'Rappel modifié.',
          ),
          backgroundColor: AppColors.textSuccess,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _enCours = false);
      messageur.showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final emplacements = ref.watch(locationsStreamProvider).value ?? const [];

    return Scaffold(
      backgroundColor: AppColors.bgCanvas,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).maybePop(),
                    icon: const Icon(
                      Icons.chevron_left,
                      color: AppColors.textPrimary,
                    ),
                    tooltip: 'Retour',
                  ),
                  Expanded(
                    child: Text(
                      widget.rappel == null
                          ? 'Nouveau rappel'
                          : 'Modifier le rappel',
                      style: const TextStyle(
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
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  TextField(
                    controller: _titre,
                    maxLength: 150,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      label: Text.rich(
                        TextSpan(text: 'Rappel', children: [requiredStar]),
                      ),
                      hintText: 'Traitement',
                    ),
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _choisirDateHeure,
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        label: Text.rich(
                          TextSpan(
                            text: 'Jour et heure',
                            children: [requiredStar],
                          ),
                        ),
                        suffixIcon: Icon(Icons.event),
                      ),
                      child: Text(
                        _dateHeure == null
                            ? 'Choisir…'
                            : dateHeureLisible(_dateHeure!),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int>(
                    initialValue: _avance,
                    decoration: const InputDecoration(labelText: 'Me prévenir'),
                    items: [
                      for (final a in avancesRappel)
                        DropdownMenuItem(
                          value: a.minutes,
                          child: Text(a.libelle),
                        ),
                    ],
                    onChanged: (v) => setState(() => _avance = v ?? 0),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Emplacements concernés',
                    style: TextStyle(
                      fontFamily: AppTextStyles.fontFamily,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (emplacements.isEmpty)
                    const Text(
                      'Aucun emplacement.',
                      style: TextStyle(
                        fontFamily: AppTextStyles.fontFamily,
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    )
                  else
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final e in emplacements)
                          FilterChip(
                            label: Text(e.nom),
                            selected: _emplacements.contains(e.id),
                            onSelected: (choisi) => setState(() {
                              choisi
                                  ? _emplacements.add(e.id)
                                  : _emplacements.remove(e.id);
                            }),
                          ),
                      ],
                    ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _message,
                    maxLines: 3,
                    maxLength: 1000,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(labelText: 'Détail'),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _enCours ? null : _enregistrer,
                    child: _enCours
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.textInverse,
                            ),
                          )
                        : Text(
                            widget.rappel == null
                                ? 'Programmer'
                                : 'Enregistrer',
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
