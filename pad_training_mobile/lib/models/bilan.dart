/// Le bilan chiffré des présences d'une session.
class Bilan {
  const Bilan({
    required this.inscrits,
    required this.presents,
    required this.partiels,
    required this.absents,
    required this.aRenseigner,
    required this.resume,
  });

  factory Bilan.fromJson(Map<String, dynamic> json) {
    return Bilan(
      inscrits: json['inscrits'] as int,
      presents: json['presents'] as int,
      partiels: json['partiels'] as int,
      absents: json['absents'] as int,
      aRenseigner: json['a_renseigner'] as int,
      resume: json['resume'] as String,
    );
  }

  final int inscrits;
  final int presents;
  final int partiels;
  final int absents;
  final int aRenseigner;

  /// "5 présents sur 6"
  final String resume;

  /// Ceux qui ont pris part à la session (présents et partiels).
  int get participants => presents + partiels;

  bool get toutRenseigne => aRenseigner == 0;
}