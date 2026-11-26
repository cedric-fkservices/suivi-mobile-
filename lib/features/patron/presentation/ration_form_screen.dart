import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../data/patron_service.dart';
import 'patron_providers.dart';
import 'widgets/ecran_patron.dart';

class _Repas {
  _Repas(this.heure, int part) : part = TextEditingController(text: '$part');

  String heure;
  final TextEditingController part;
}

/// Création ou modification d'une ration : bac, aliment, repas (heure et part), agents qui nourrissent.
class RationFormScreen extends ConsumerStatefulWidget {
  const RationFormScreen({this.ration, super.key});

  final Json? ration;

  @override
  ConsumerState<RationFormScreen> createState() => _RationFormScreenState();
}

class _RationFormScreenState extends ConsumerState<RationFormScreen> {
  static const _repasMax = 8;

  String? _emplacementId;
  String? _produitId;
  final List<_Repas> _repas = [];
  final Set<String> _agentIds = {};
  final _rationPatron = TextEditingController();
  List<Json> _emplacements = [];
  List<Json> _aliments = [];
  List<Json> _agents = [];
  bool _chargement = true;
  bool _envoi = false;
  String? _erreur;

  bool get _edition => widget.ration != null;

  @override
  void initState() {
    super.initState();
    final r = widget.ration;
    if (r != null) {
      _emplacementId = '${r['emplacementId']}';
      _produitId = '${r['produitId']}';
      for (final m in (r['repas'] as List).cast<Json>()) {
        _repas.add(_Repas('${m['heure']}', (m['part'] as num).round()));
      }
      _agentIds.addAll((r['agentIds'] as List).map((e) => '$e'));
      if (r['fixeeParPatron'] == true) {
        _rationPatron.text = ((r['grammesJour'] as int) / 1000)
            .toString()
            .replaceAll(RegExp(r'\.0$'), '');
      }
    } else {
      _repas
        ..add(_Repas('07:00', 50))
        ..add(_Repas('17:00', 50));
    }
    _charger();
  }

  Future<void> _charger() async {
    final service = ref.read(patronServiceProvider);
    try {
      final r = await Future.wait([
        service.emplacements(),
        service.aliments(),
        service.agents(),
      ]);
      if (!mounted) return;
      setState(() {
        _emplacements = r[0];
        _aliments = r[1];
        _agents = r[2];
        _chargement = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.toString();
          _chargement = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _rationPatron.dispose();
    for (final r in _repas) {
      r.part.dispose();
    }
    super.dispose();
  }

  int get _total =>
      _repas.fold(0, (s, r) => s + (int.tryParse(r.part.text.trim()) ?? 0));

  void _repartir() {
    final n = _repas.length;
    final part = 100 ~/ n;
    for (var i = 0; i < n; i++) {
      _repas[i].part.text = '${i == n - 1 ? 100 - part * (n - 1) : part}';
    }
    setState(() {});
  }

  Future<void> _heure(_Repas repas) async {
    final actuelle = repas.heure.split(':');
    final t = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(
        hour: int.tryParse(actuelle.first) ?? 7,
        minute: int.tryParse(actuelle.last) ?? 0,
      ),
    );
    if (t != null) {
      setState(
        () => repas.heure =
            '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}',
      );
    }
  }

  Future<void> _enregistrer() async {
    if (_emplacementId == null || _produitId == null) {
      setState(() => _erreur = 'Choisissez le bac et l\'aliment.');
      return;
    }
    if (_total != 100) {
      setState(() => _erreur = 'Les parts des repas font $_total % : elles doivent faire 100 %.');
      return;
    }
    if (_repas.map((r) => r.heure).toSet().length != _repas.length) {
      setState(() => _erreur = 'Deux repas ne peuvent pas avoir la même heure.');
      return;
    }
    final kg = _rationPatron.text.trim().isEmpty
        ? null
        : double.tryParse(_rationPatron.text.trim().replaceAll(',', '.'));
    if (_rationPatron.text.trim().isNotEmpty && (kg == null || kg <= 0)) {
      setState(() => _erreur = 'La ration du jour doit être un nombre de kg positif.');
      return;
    }

    setState(() {
      _envoi = true;
      _erreur = null;
    });
    try {
      await ref.read(patronServiceProvider).enregistrerRation(
        id: widget.ration?['id'] as String?,
        emplacementId: _emplacementId!,
        produitId: _produitId!,
        repas: [
          for (final r in _repas)
            (heure: r.heure, part: int.parse(r.part.text.trim())),
        ],
        agentIds: _agentIds.toList(),
        rationPatronKg: kg,
      );
      ref.invalidate(rationsProvider);
      if (!mounted) return;
      message(context, _edition ? 'Ration modifiée.' : 'Ration affectée.');
      Navigator.of(context).pop();
    } catch (e) {
      if (mounted) {
        setState(() {
          _erreur = e.toString();
          _envoi = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return EcranPatron(
      titre: _edition ? 'Modifier la ration' : 'Nouvelle ration',
      child: _chargement
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
              children: [
                DropdownButtonFormField<String>(
                  initialValue: _emplacementId,
                  decoration: const InputDecoration(labelText: 'Bac'),
                  items: [
                    for (final e in _emplacements)
                      DropdownMenuItem(
                        value: '${e['id']}',
                        child: Text('${e['nom']}'),
                      ),
                  ],
                  onChanged: _edition
                      ? null
                      : (v) => setState(() => _emplacementId = v),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _produitId,
                  decoration: const InputDecoration(labelText: 'Aliment'),
                  items: [
                    for (final a in _aliments)
                      DropdownMenuItem(
                        value: '${a['id']}',
                        child: Text('${a['nom']}'),
                      ),
                  ],
                  onChanged: _edition
                      ? null
                      : (v) => setState(() => _produitId = v),
                ),
                if (_aliments.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      'Aucun aliment en stock : ajoutez-en un dans Stocks (catégorie aliments).',
                      style: styleDetail,
                    ),
                  ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Expanded(child: Text('Repas', style: styleTitre)),
                    TextButton(
                      onPressed: _repartir,
                      child: const Text('Répartir également'),
                    ),
                  ],
                ),
                for (var i = 0; i < _repas.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        OutlinedButton.icon(
                          // Le thème de l'app étire les boutons : dans une ligne, il faut une largeur libre.
                          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                          onPressed: () => _heure(_repas[i]),
                          icon: const Icon(Icons.schedule, size: 18),
                          label: Text(_repas[i].heure),
                        ),
                        const SizedBox(width: 12),
                        SizedBox(
                          width: 90,
                          child: TextField(
                            controller: _repas[i].part,
                            keyboardType: TextInputType.number,
                            onChanged: (_) => setState(() {}),
                            decoration: const InputDecoration(
                              suffixText: '%',
                              isDense: true,
                            ),
                          ),
                        ),
                        const Spacer(),
                        IconButton(
                          onPressed: _repas.length <= 1
                              ? null
                              : () => setState(() {
                                  _repas.removeAt(i).part.dispose();
                                  _repartir();
                                }),
                          icon: const Icon(Icons.remove_circle_outline),
                          tooltip: 'Retirer ce repas',
                        ),
                      ],
                    ),
                  ),
                Row(
                  children: [
                    Text(
                      'Total : $_total %',
                      style: styleDetail.copyWith(
                        color: _total == 100
                            ? AppColors.textSuccess
                            : AppColors.textDanger,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: _repas.length >= _repasMax
                          ? null
                          : () => setState(() {
                              _repas.add(_Repas('12:00', 0));
                              _repartir();
                            }),
                      icon: const Icon(Icons.add),
                      label: const Text('Ajouter un repas'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const Text('Agents qui nourrissent', style: styleTitre),
                const Text(
                  'Une tâche de nourrissage est créée à chaque repas pour ces agents. Aucun agent : pas de tâche automatique.',
                  style: styleDetail,
                ),
                for (final a in _agents)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    dense: true,
                    title: Text('${a['nom']}'),
                    value: _agentIds.contains('${a['uid']}'),
                    onChanged: (v) => setState(() {
                      v == true
                          ? _agentIds.add('${a['uid']}')
                          : _agentIds.remove('${a['uid']}');
                    }),
                  ),
                const SizedBox(height: 12),
                TextField(
                  controller: _rationPatron,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Ration du jour fixée par vous (kg, facultatif)',
                    helperText:
                        'Vide : la ration suit la ration conseillée du cycle.',
                  ),
                ),
                if (_erreur != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    _erreur!,
                    style: const TextStyle(color: AppColors.textDanger),
                  ),
                ],
                const SizedBox(height: 20),
                FilledButton(
                  onPressed: _envoi ? null : _enregistrer,
                  child: Text(_envoi ? 'Enregistrement…' : 'Enregistrer'),
                ),
              ],
            ),
    );
  }
}
