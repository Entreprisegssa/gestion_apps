import 'package:cloud_firestore/cloud_firestore.dart';

/// Modèle pour les entreprises clientes de l'entrepôt Yedie
class EntrepriseYedie {
  final String idEntreprise;
  final String nomEntreprise;
  final String? description;
  final String? logoUrl;
  final String? secteurActivite;
  final String? typeEntreprise; // 'SARL', 'SA', 'SAS', 'Entreprise individuelle', etc.
  
  // Informations de localisation de l'entreprise
  final String? adresse;
  final String? ville;
  final String? codePostal;
  final String? pays;
  
  // Informations de contact
  final String? telephone;
  final String? email;
  final String? siteWeb;
  
  // Contact principal de l'entreprise
  final String? nomContact;
  final String? prenomContact;
  final String? fonctionContact;
  final String? telephoneContact;
  final String? emailContact;
  
  // Informations légales (pour facturation et contrats)
  final String? numeroRegistreCommerce;
  final String? numeroIdentificationFiscale;
  final String? numeroTVA;
  
  // Gestion de l'entrepôt et stockage
  final bool isActif;
  final String? statutContrat; // 'actif', 'suspendu', 'résilié', 'en_attente'
  final DateTime? dateDebutContrat;
  final DateTime? dateFinContrat;
  final String? typeContrat; // 'mensuel', 'annuel', 'ponctuel'
  final num? tarifStockage; // Tarif par m² ou par palette
  final String? uniteFacturation; // 'm²', 'palette', 'produit'
  final num? espaceAlloue; // Espace alloué en m²
  final num? espaceUtilise; // Espace actuellement utilisé
  final String? zoneStockage; // Zone(s) assignée(s) dans l'entrepôt
  
  // Métadonnées
  final Timestamp dateCreation;
  final Timestamp? lastModified;
  final String? creePar;
  final String? creeParId;
  final String? commentaires;
  final String? conditionsSpeciales; // Conditions de stockage spéciales
  
  // Relations et données calculées
  final List<String> produitsStockes; // IDs des produits stockés
  final int nombreProduits; // Calculé depuis la liste ci-dessus
  final List<String> categoriesProduits; // Types de produits stockés
  final Map<String, dynamic>? metadonnees; // Données supplémentaires flexibles
  
  // Préférences de stockage
  final bool necessiteTemperatureControlee;
  final bool necessiteSecuriteRenforcee;
  final bool produitsDangereux;
  final bool necessiteManutentionSpeciale;
  final List<String>? servicesDemandes; // 'manutention', 'emballage', 'expedition', etc.
  
  // Facturation et paiement
  final String? modalitePaiement; // 'mensuel', 'trimestriel', 'annuel'
  final bool facturationActive;
  final num? soldeDu; // Montant dû
  final DateTime? dernierPaiement;
  
  // Notes et évaluations
  final String? noteInterne; // Notes internes sur le client
  final int? noteQualite; // Note de qualité du client (respect des règles, etc.)

  EntrepriseYedie({
    required this.idEntreprise,
    required this.nomEntreprise,
    this.description,
    this.logoUrl,
    this.secteurActivite,
    this.typeEntreprise,
    this.adresse,
    this.ville,
    this.codePostal,
    this.pays,
    this.telephone,
    this.email,
    this.siteWeb,
    this.nomContact,
    this.prenomContact,
    this.fonctionContact,
    this.telephoneContact,
    this.emailContact,
    this.numeroRegistreCommerce,
    this.numeroIdentificationFiscale,
    this.numeroTVA,
    this.isActif = true,
    this.statutContrat,
    this.dateDebutContrat,
    this.dateFinContrat,
    this.typeContrat,
    this.tarifStockage,
    this.uniteFacturation = 'm²',
    this.espaceAlloue,
    this.espaceUtilise = 0,
    this.zoneStockage,
    required this.dateCreation,
    this.lastModified,
    this.creePar,
    this.creeParId,
    this.commentaires,
    this.conditionsSpeciales,
    this.produitsStockes = const [],
    this.categoriesProduits = const [],
    this.metadonnees,
    this.necessiteTemperatureControlee = false,
    this.necessiteSecuriteRenforcee = false,
    this.produitsDangereux = false,
    this.necessiteManutentionSpeciale = false,
    this.servicesDemandes,
    this.modalitePaiement,
    this.facturationActive = true,
    this.soldeDu = 0,
    this.dernierPaiement,
    this.noteInterne,
    this.noteQualite,
  }) : nombreProduits = produitsStockes.length;

  factory EntrepriseYedie.fromMap(Map<String, dynamic> map) {
    return EntrepriseYedie(
      idEntreprise: map['idEntreprise'] ?? '',
      nomEntreprise: map['nomEntreprise'] ?? '',
      description: map['description'],
      logoUrl: map['logoUrl'],
      secteurActivite: map['secteurActivite'],
      typeEntreprise: map['typeEntreprise'],
      adresse: map['adresse'],
      ville: map['ville'],
      codePostal: map['codePostal'],
      pays: map['pays'],
      telephone: map['telephone'],
      email: map['email'],
      siteWeb: map['siteWeb'],
      nomContact: map['nomContact'],
      prenomContact: map['prenomContact'],
      fonctionContact: map['fonctionContact'],
      telephoneContact: map['telephoneContact'],
      emailContact: map['emailContact'],
      numeroRegistreCommerce: map['numeroRegistreCommerce'],
      numeroIdentificationFiscale: map['numeroIdentificationFiscale'],
      numeroTVA: map['numeroTVA'],
      isActif: map['isActif'] ?? true,
      statutContrat: map['statutContrat'],
      dateDebutContrat: map['dateDebutContrat'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['dateDebutContrat']) 
          : null,
      dateFinContrat: map['dateFinContrat'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['dateFinContrat']) 
          : null,
      typeContrat: map['typeContrat'],
      tarifStockage: map['tarifStockage'],
      uniteFacturation: map['uniteFacturation'] ?? 'm²',
      espaceAlloue: map['espaceAlloue'],
      espaceUtilise: map['espaceUtilise'] ?? 0,
      zoneStockage: map['zoneStockage'],
      dateCreation: map['dateCreation'] ?? Timestamp.now(),
      lastModified: map['lastModified'],
      creePar: map['creePar'],
      creeParId: map['creeParId'],
      commentaires: map['commentaires'],
      conditionsSpeciales: map['conditionsSpeciales'],
      produitsStockes: List<String>.from(map['produitsStockes'] ?? []),
      categoriesProduits: List<String>.from(map['categoriesProduits'] ?? []),
      metadonnees: map['metadonnees'],
      necessiteTemperatureControlee: map['necessiteTemperatureControlee'] ?? false,
      necessiteSecuriteRenforcee: map['necessiteSecuriteRenforcee'] ?? false,
      produitsDangereux: map['produitsDangereux'] ?? false,
      necessiteManutentionSpeciale: map['necessiteManutentionSpeciale'] ?? false,
      servicesDemandes: map['servicesDemandes'] != null 
          ? List<String>.from(map['servicesDemandes']) 
          : null,
      modalitePaiement: map['modalitePaiement'],
      facturationActive: map['facturationActive'] ?? true,
      soldeDu: map['soldeDu'] ?? 0,
      dernierPaiement: map['dernierPaiement'] != null 
          ? DateTime.fromMillisecondsSinceEpoch(map['dernierPaiement']) 
          : null,
      noteInterne: map['noteInterne'],
      noteQualite: map['noteQualite'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idEntreprise': idEntreprise,
      'nomEntreprise': nomEntreprise,
      'description': description,
      'logoUrl': logoUrl,
      'secteurActivite': secteurActivite,
      'typeEntreprise': typeEntreprise,
      'adresse': adresse,
      'ville': ville,
      'codePostal': codePostal,
      'pays': pays,
      'telephone': telephone,
      'email': email,
      'siteWeb': siteWeb,
      'nomContact': nomContact,
      'prenomContact': prenomContact,
      'fonctionContact': fonctionContact,
      'telephoneContact': telephoneContact,
      'emailContact': emailContact,
      'numeroRegistreCommerce': numeroRegistreCommerce,
      'numeroIdentificationFiscale': numeroIdentificationFiscale,
      'numeroTVA': numeroTVA,
      'isActif': isActif,
      'statutContrat': statutContrat,
      'dateDebutContrat': dateDebutContrat?.millisecondsSinceEpoch,
      'dateFinContrat': dateFinContrat?.millisecondsSinceEpoch,
      'typeContrat': typeContrat,
      'tarifStockage': tarifStockage,
      'uniteFacturation': uniteFacturation,
      'espaceAlloue': espaceAlloue,
      'espaceUtilise': espaceUtilise,
      'zoneStockage': zoneStockage,
      'dateCreation': dateCreation,
      'lastModified': lastModified,
      'creePar': creePar,
      'creeParId': creeParId,
      'commentaires': commentaires,
      'conditionsSpeciales': conditionsSpeciales,
      'produitsStockes': produitsStockes,
      'nombreProduits': nombreProduits,
      'categoriesProduits': categoriesProduits,
      'metadonnees': metadonnees,
      'necessiteTemperatureControlee': necessiteTemperatureControlee,
      'necessiteSecuriteRenforcee': necessiteSecuriteRenforcee,
      'produitsDangereux': produitsDangereux,
      'necessiteManutentionSpeciale': necessiteManutentionSpeciale,
      'servicesDemandes': servicesDemandes,
      'modalitePaiement': modalitePaiement,
      'facturationActive': facturationActive,
      'soldeDu': soldeDu,
      'dernierPaiement': dernierPaiement?.millisecondsSinceEpoch,
      'noteInterne': noteInterne,
      'noteQualite': noteQualite,
    };
  }

  /// Créer une copie avec des modifications
  EntrepriseYedie copyWith({
    String? idEntreprise,
    String? nomEntreprise,
    String? description,
    String? logoUrl,
    String? secteurActivite,
    String? typeEntreprise,
    String? adresse,
    String? ville,
    String? codePostal,
    String? pays,
    String? telephone,
    String? email,
    String? siteWeb,
    String? nomContact,
    String? prenomContact,
    String? fonctionContact,
    String? telephoneContact,
    String? emailContact,
    String? numeroRegistreCommerce,
    String? numeroIdentificationFiscale,
    String? numeroTVA,
    bool? isActif,
    String? statutContrat,
    DateTime? dateDebutContrat,
    DateTime? dateFinContrat,
    String? typeContrat,
    num? tarifStockage,
    String? uniteFacturation,
    num? espaceAlloue,
    num? espaceUtilise,
    String? zoneStockage,
    Timestamp? dateCreation,
    Timestamp? lastModified,
    String? creePar,
    String? creeParId,
    String? commentaires,
    String? conditionsSpeciales,
    List<String>? produitsStockes,
    List<String>? categoriesProduits,
    Map<String, dynamic>? metadonnees,
    bool? necessiteTemperatureControlee,
    bool? necessiteSecuriteRenforcee,
    bool? produitsDangereux,
    bool? necessiteManutentionSpeciale,
    List<String>? servicesDemandes,
    String? modalitePaiement,
    bool? facturationActive,
    num? soldeDu,
    DateTime? dernierPaiement,
    String? noteInterne,
    int? noteQualite,
  }) {
    return EntrepriseYedie(
      idEntreprise: idEntreprise ?? this.idEntreprise,
      nomEntreprise: nomEntreprise ?? this.nomEntreprise,
      description: description ?? this.description,
      logoUrl: logoUrl ?? this.logoUrl,
      secteurActivite: secteurActivite ?? this.secteurActivite,
      typeEntreprise: typeEntreprise ?? this.typeEntreprise,
      adresse: adresse ?? this.adresse,
      ville: ville ?? this.ville,
      codePostal: codePostal ?? this.codePostal,
      pays: pays ?? this.pays,
      telephone: telephone ?? this.telephone,
      email: email ?? this.email,
      siteWeb: siteWeb ?? this.siteWeb,
      nomContact: nomContact ?? this.nomContact,
      prenomContact: prenomContact ?? this.prenomContact,
      fonctionContact: fonctionContact ?? this.fonctionContact,
      telephoneContact: telephoneContact ?? this.telephoneContact,
      emailContact: emailContact ?? this.emailContact,
      numeroRegistreCommerce: numeroRegistreCommerce ?? this.numeroRegistreCommerce,
      numeroIdentificationFiscale: numeroIdentificationFiscale ?? this.numeroIdentificationFiscale,
      numeroTVA: numeroTVA ?? this.numeroTVA,
      isActif: isActif ?? this.isActif,
      statutContrat: statutContrat ?? this.statutContrat,
      dateDebutContrat: dateDebutContrat ?? this.dateDebutContrat,
      dateFinContrat: dateFinContrat ?? this.dateFinContrat,
      typeContrat: typeContrat ?? this.typeContrat,
      tarifStockage: tarifStockage ?? this.tarifStockage,
      uniteFacturation: uniteFacturation ?? this.uniteFacturation,
      espaceAlloue: espaceAlloue ?? this.espaceAlloue,
      espaceUtilise: espaceUtilise ?? this.espaceUtilise,
      zoneStockage: zoneStockage ?? this.zoneStockage,
      dateCreation: dateCreation ?? this.dateCreation,
      lastModified: lastModified ?? this.lastModified,
      creePar: creePar ?? this.creePar,
      creeParId: creeParId ?? this.creeParId,
      commentaires: commentaires ?? this.commentaires,
      conditionsSpeciales: conditionsSpeciales ?? this.conditionsSpeciales,
      produitsStockes: produitsStockes ?? this.produitsStockes,
      categoriesProduits: categoriesProduits ?? this.categoriesProduits,
      metadonnees: metadonnees ?? this.metadonnees,
      necessiteTemperatureControlee: necessiteTemperatureControlee ?? this.necessiteTemperatureControlee,
      necessiteSecuriteRenforcee: necessiteSecuriteRenforcee ?? this.necessiteSecuriteRenforcee,
      produitsDangereux: produitsDangereux ?? this.produitsDangereux,
      necessiteManutentionSpeciale: necessiteManutentionSpeciale ?? this.necessiteManutentionSpeciale,
      servicesDemandes: servicesDemandes ?? this.servicesDemandes,
      modalitePaiement: modalitePaiement ?? this.modalitePaiement,
      facturationActive: facturationActive ?? this.facturationActive,
      soldeDu: soldeDu ?? this.soldeDu,
      dernierPaiement: dernierPaiement ?? this.dernierPaiement,
      noteInterne: noteInterne ?? this.noteInterne,
      noteQualite: noteQualite ?? this.noteQualite,
    );
  }

  /// Ajouter un produit à la liste des produits stockés
  EntrepriseYedie ajouterProduitStocke(String produitId) {
    if (produitsStockes.contains(produitId)) {
      return this; // Déjà présent
    }
    
    final nouvelleList = List<String>.from(produitsStockes)
      ..add(produitId);
    
    return copyWith(
      produitsStockes: nouvelleList,
      lastModified: Timestamp.now(),
    );
  }

  /// Retirer un produit de la liste des produits stockés
  EntrepriseYedie retirerProduitStocke(String produitId) {
    final nouvelleList = List<String>.from(produitsStockes)
      ..remove(produitId);
    
    return copyWith(
      produitsStockes: nouvelleList,
      lastModified: Timestamp.now(),
    );
  }

  /// Vérifier si l'entreprise stocke un produit
  bool stockeProduit(String produitId) {
    return produitsStockes.contains(produitId);
  }

  /// Calculer le taux d'occupation de l'espace
  double get tauxOccupation {
    if (espaceAlloue == null || espaceAlloue == 0) return 0.0;
    return (espaceUtilise ?? 0) / espaceAlloue! * 100;
  }

  /// Obtenir l'espace restant
  num get espaceRestant {
    if (espaceAlloue == null) return 0;
    return espaceAlloue! - (espaceUtilise ?? 0);
  }

  /// Vérifier si l'entreprise a des besoins spéciaux
  bool get aDesBesoinsSpeciaux {
    return necessiteTemperatureControlee || 
           necessiteSecuriteRenforcee || 
           produitsDangereux || 
           necessiteManutentionSpeciale;
  }

  /// Obtenir la liste des besoins spéciaux
  List<String> get besoinsSpeciaux {
    final List<String> besoins = [];
    
    if (necessiteTemperatureControlee) besoins.add('Température contrôlée');
    if (necessiteSecuriteRenforcee) besoins.add('Sécurité renforcée');
    if (produitsDangereux) besoins.add('Produits dangereux');
    if (necessiteManutentionSpeciale) besoins.add('Manutention spéciale');
    
    return besoins;
  }

  /// Vérifier si le contrat est actif
  bool get contratActif {
    if (!isActif) return false;
    if (dateFinContrat == null) return true;
    return DateTime.now().isBefore(dateFinContrat!);
  }

  /// Obtenir le statut du contrat formaté
  String get statutContratFormatte {
    if (statutContrat != null) return statutContrat!;
    return contratActif ? 'Actif' : 'Expiré';
  }

  /// Obtenir l'adresse complète formatée
  String get adresseComplete {
    final List<String> parties = [];
    
    if (adresse != null && adresse!.isNotEmpty) {
      parties.add(adresse!);
    }
    
    if (codePostal != null && codePostal!.isNotEmpty) {
      parties.add(codePostal!);
    }
    
    if (ville != null && ville!.isNotEmpty) {
      parties.add(ville!);
    }
    
    if (pays != null && pays!.isNotEmpty) {
      parties.add(pays!);
    }
    
    return parties.join(', ');
  }

  /// Obtenir le nom du contact complet
  String get contactComplet {
    if (nomContact == null && prenomContact == null) {
      return 'Aucun contact défini';
    }
    
    final List<String> parties = [];
    
    if (prenomContact != null && prenomContact!.isNotEmpty) {
      parties.add(prenomContact!);
    }
    
    if (nomContact != null && nomContact!.isNotEmpty) {
      parties.add(nomContact!);
    }
    
    return parties.join(' ');
  }

  /// Obtenir le tarif formaté
  String get tarifFormatte {
    if (tarifStockage == null) return 'Non défini';
    return '${tarifStockage!} FCFA/${uniteFacturation ?? 'm²'}';
  }

  /// Vérifier si l'entreprise a un solde dû
  bool get aSoldeDu {
    return soldeDu != null && soldeDu! > 0;
  }

  @override
  String toString() {
    return 'EntrepriseYedie(id: $idEntreprise, nom: $nomEntreprise, secteur: $secteurActivite, actif: $isActif, produits: $nombreProduits)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is EntrepriseYedie &&
           other.idEntreprise == idEntreprise &&
           other.nomEntreprise == nomEntreprise;
  }

  @override
  int get hashCode {
    return idEntreprise.hashCode ^ nomEntreprise.hashCode;
  }
}