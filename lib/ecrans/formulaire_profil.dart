import 'package:flutter/material.dart';
import 'package:moteur_regles/moteur_regles.dart';

import 'libelles.dart';

/// Champs du profil, avec leur validation.
class FormulaireProfil extends StatefulWidget {
  const FormulaireProfil({
    super.key,
    this.profil,
    required this.libelleBouton,
    required this.surValidation,
    this.actif = true,
  });

  final Profil? profil;
  final String libelleBouton;
  final ValueChanged<Profil> surValidation;
  final bool actif;

  @override
  State<FormulaireProfil> createState() => _FormulaireProfilState();
}

class _FormulaireProfilState extends State<FormulaireProfil> {
  final _cle = GlobalKey<FormState>();
  late Sexe? _sexe = widget.profil?.sexe;
  late final _age = TextEditingController(
    text: widget.profil?.age.toString() ?? '',
  );
  late final _taille = TextEditingController(
    text: _texte(widget.profil?.tailleCm),
  );
  late final _poids = TextEditingController(
    text: _texte(widget.profil?.poidsKg),
  );

  @override
  void dispose() {
    _age.dispose();
    _taille.dispose();
    _poids.dispose();
    super.dispose();
  }

  static String _texte(double? valeur) {
    if (valeur == null) return '';
    final texte = valeur.toString().replaceAll('.', ',');
    return texte.endsWith(',0') ? texte.substring(0, texte.length - 2) : texte;
  }

  static double? _nombre(String texte) =>
      double.tryParse(texte.trim().replaceAll(',', '.'));

  void _valider() {
    if (!_cle.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    widget.surValidation(
      Profil(
        sexe: _sexe!,
        age: int.parse(_age.text.trim()),
        tailleCm: _nombre(_taille.text)!,
        poidsKg: _nombre(_poids.text)!,
      ),
    );
  }

  Widget _champ(
    String libelle,
    TextEditingController controleur, {
    required String? Function(String texte) validation,
    String? unite,
  }) => Padding(
    padding: const EdgeInsets.only(top: 16),
    child: TextFormField(
      controller: controleur,
      keyboardType: TextInputType.numberWithOptions(decimal: unite != null),
      decoration: InputDecoration(
        labelText: libelle,
        suffixText: unite,
        border: const OutlineInputBorder(),
      ),
      validator: (texte) => validation(texte ?? ''),
    ),
  );

  static String? _entre(String texte, double min, double max) {
    final valeur = _nombre(texte);
    return valeur != null && valeur >= min && valeur <= max
        ? null
        : 'Indique une valeur entre ${min.round()} et ${max.round()}';
  }

  @override
  Widget build(BuildContext context) => Form(
    key: _cle,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormField<Sexe>(
          initialValue: _sexe,
          validator: (_) => _sexe == null ? 'Choisis une option' : null,
          builder: (champ) => InputDecorator(
            decoration: InputDecoration(
              labelText: 'Sexe (pour la formule de calcul)',
              border: InputBorder.none,
              errorText: champ.errorText,
            ),
            child: SegmentedButton<Sexe>(
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(value: Sexe.femme, label: Text('Femme')),
                ButtonSegment(value: Sexe.homme, label: Text('Homme')),
              ],
              selected: {?_sexe},
              onSelectionChanged: (choix) {
                setState(() => _sexe = choix.firstOrNull);
                champ.didChange(_sexe);
              },
            ),
          ),
        ),
        _champ(
          'Âge',
          _age,
          validation: (texte) {
            final age = int.tryParse(texte.trim());
            if (age == null || age > 120) return 'Indique ton âge en années';
            return age < 18 ? "L'appli est réservée aux adultes" : null;
          },
        ),
        _champ(
          'Taille',
          _taille,
          unite: 'cm',
          validation: (texte) => _entre(texte, 100, 250),
        ),
        _champ(
          'Poids',
          _poids,
          unite: 'kg',
          validation: (texte) => _entre(texte, poidsMin, poidsMax),
        ),
        const SizedBox(height: 24),
        FilledButton(
          onPressed: widget.actif ? _valider : null,
          child: Text(widget.libelleBouton),
        ),
      ],
    ),
  );
}
