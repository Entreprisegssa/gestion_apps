import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';

class ClientService {
  // Singleton pattern
  static final ClientService _instance = ClientService._internal();
  factory ClientService() => _instance;
  ClientService._internal();

  // Instance du FirebaseHelper
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Noms des collections Firestore
  final String _magasinsCollection = 'magasins';
  final String _clientsSubcollection = 'clients';

  // Seuil de fidélisation (nombre d'achats pour qu'un client soit considéré comme fidèle)
  final int _seuilFidelisation = 5; // Peut être modifié selon les besoins

  // OPÉRATIONS DE BASE CLIENTS
  // -------------------------------------------------------

  // Ajouter un nouveau client à un magasin spécifique
  Future<String> ajouterClient(
      String idMagasin, String nomMagasin, Client client) async {
    try {
      // Conversion du modèle en Map
      Map<String, dynamic> clientData = {
        'nomClient': client.nomClient,
        'contact': client.contact,
        'ville': client.ville,
        'photoUrl': '', // Laissé vide intentionnellement
        'nombreAchats': client.nombreAchats ?? 0,
        'montantTotalAchats': client.montantTotalAchats ?? 0.0,
        'fidelise': client.nombreAchats >= _seuilFidelisation,
        'derniereVisite': client.derniereVisite ?? FieldValue.serverTimestamp(),
        'isActive': client.isActive,
        'idMagasin': idMagasin,
        'nomMagasin': nomMagasin,
        'typeClient': client.typeClient,
        'date': FieldValue.serverTimestamp(),
      };

      // Chemin vers la sous-collection clients du magasin
      String clientsPath =
          '$_magasinsCollection/$idMagasin/$_clientsSubcollection';

      // Si l'ID est vide, laissez Firestore générer un ID automatiquement
      if (client.idClient == null || client.idClient!.isEmpty) {
        return await _firebaseHelper.addDocument(
          collectionPath: clientsPath,
          data: clientData,
        );
      } else {
        return await _firebaseHelper.addDocument(
          collectionPath: clientsPath,
          data: clientData,
          documentId: client.idClient ?? '',
        );
      }
    } catch (e) {
      throw Exception("Erreur lors de l'ajout du client: $e");
    }
  }

  // Récupérer tous les clients d'un magasin spécifique
  Future<List<Client>> getClientsParMagasin(String idMagasin) async {
    try {
      // Chemin vers la sous-collection clients du magasin
      String clientsPath =
          '$_magasinsCollection/$idMagasin/$_clientsSubcollection';

      // Utiliser le FirebaseHelper pour récupérer les documents
      QuerySnapshot snapshot = await _firebaseHelper.getDocuments(
        collectionPath: clientsPath,
      );

      // Convertir les documents en modèles Client
      return snapshot.docs.map((doc) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        return Client(
          idClient: doc.id,
          nomClient: data['nomClient'] ?? '',
          contact: data['contact'] ?? '',
          ville: data['ville'] ?? '',
          photoUrl: data['photoUrl'] ?? '',
          nombreAchats: data['nombreAchats'] ?? 0,
          montantTotalAchats: data['montantTotalAchats'] ?? 0.0,
          fidelise: data['fidelise'] ?? false,
          derniereVisite: data['derniereVisite'] != null
              ? (data['derniereVisite'] as Timestamp).toDate()
              : null,
          idMagasin: data['idMagasin'] ?? '',
          nomMagasin: data['nomMagasin'] ?? '',
          isActive: data['isActive'] ?? true,
          date: data['date'],
          typeClient: data['typeClient'],
        );
      }).toList();
    } catch (e) {
      throw Exception(
          "Erreur lors de la récupération des clients du magasin: $e");
    }
  }

  // Rechercher un client par nom, contact ou email dans un magasin spécifique
  Future<List<Client>> rechercherClientParMagasin(
      String idMagasin, String query) async {
    try {
      // Convertir la requête en minuscules pour une recherche insensible à la casse
      String queryLower = query.toLowerCase();

      // Récupérer tous les clients du magasin puis filtrer côté client
      List<Client> clientsMagasin = await getClientsParMagasin(idMagasin);

      return clientsMagasin.where((client) {
        return client.nomClient.toLowerCase().contains(queryLower) ||
            client.contact.toLowerCase().contains(queryLower) ||
            client.ville.toLowerCase().contains(queryLower);
      }).toList();
    } catch (e) {
      throw Exception(
          "Erreur lors de la recherche de clients dans le magasin: $e");
    }
  }

  // Mettre à jour un client
  Future<void> mettreAJourClient(String idMagasin, Client client) async {
    try {
      // Vérifier si le client est fidélisé en fonction du nombre d'achats
      bool estFidelise = client.nombreAchats >= _seuilFidelisation;

      // Conversion du modèle en Map
      Map<String, dynamic> clientData = {
        'nomClient': client.nomClient,
        'contact': client.contact,
        'photoUrl': client.photoUrl,
        'nombreAchats': client.nombreAchats,
        'montantTotalAchats': client.montantTotalAchats,
        'fidelise': estFidelise,
        'derniereVisite': client.derniereVisite,
        'idMagasin': client.idMagasin,
        'nomMagasin': client.nomMagasin,
        'isActive': client.isActive,
        'dateModification': FieldValue.serverTimestamp(),
        'typeClient': client.typeClient,
        'ville': client.ville,
      };

      // Chemin vers le document du client
      String clientPath =
          '$_magasinsCollection/$idMagasin/$_clientsSubcollection';

      // Utiliser le FirebaseHelper pour mettre à jour le document
      await _firebaseHelper.updateDocument(
        collectionPath: clientPath,
        documentId: client.idClient ?? '',
        data: clientData,
        merge:
            true, // Utiliser merge pour ne mettre à jour que les champs fournis
      );
    } catch (e) {
      throw Exception("Erreur lors de la mise à jour du client: $e");
    }
  }

  // Enregistrer un nouvel achat pour un client
  Future<void> enregistrerAchat(
      String idMagasin, String idClient, double montantAchat) async {
    try {
      // Chemin vers le document du client
      String clientPath =
          '$_magasinsCollection/$idMagasin/$_clientsSubcollection';

      // Récupérer les données actuelles du client
      DocumentSnapshot clientDoc = await _firebaseHelper.getDocument(
        collectionPath: clientPath,
        documentId: idClient,
      );

      if (!clientDoc.exists) {
        throw Exception("Client non trouvé");
      }

      Map<String, dynamic> clientData =
          clientDoc.data() as Map<String, dynamic>;

      // Mettre à jour les statistiques d'achat
      int nouveauNombreAchats = (clientData['nombreAchats'] ?? 0) + 1;
      double nouveauMontantTotal =
          (clientData['montantTotalAchats'] ?? 0.0) + montantAchat;
      bool nouveauStatutFidelise = nouveauNombreAchats >= _seuilFidelisation;

      // Mise à jour des données dans Firestore
      await _firebaseHelper.updateDocument(
        collectionPath: clientPath,
        documentId: idClient,
        data: {
          'nombreAchats': nouveauNombreAchats,
          'montantTotalAchats': nouveauMontantTotal,
          'fidelise': nouveauStatutFidelise,
          'derniereVisite': FieldValue.serverTimestamp(),
          'dateModification': FieldValue.serverTimestamp(),
        },
        merge: true,
      );
    } catch (e) {
      throw Exception("Erreur lors de l'enregistrement de l'achat: $e");
    }
  }

  // Supprimer un client
  Future<bool> supprimerClient(String idMagasin, String idClient) async {
    try {
      // Chemin vers le document du client
      String clientPath =
          '$_magasinsCollection/$idMagasin/$_clientsSubcollection';

      // Utiliser le FirebaseHelper pour supprimer le document
      await _firebaseHelper.deleteDocument(
        collectionPath: clientPath,
        documentId: idClient,
      );
      return true;
    } catch (e) {
      print("Erreur lors de la suppression du client: $e");
      return false;
    }
  }

  // Écouter les changements sur la collection des clients d'un magasin
  Stream<List<Client>> ecouterClientsParMagasin(String idMagasin) {
    try {
      // Chemin vers la sous-collection clients du magasin
      String clientsPath =
          '$_magasinsCollection/$idMagasin/$_clientsSubcollection';

      // Utiliser le FirebaseHelper pour écouter la collection
      return _firebaseHelper
          .listenToCollection(collectionPath: clientsPath)
          .map((QuerySnapshot snapshot) {
        return snapshot.docs.map((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          return Client(
            idClient: doc.id,
            nomClient: data['nomClient'] ?? '',
            contact: data['contact'] ?? '',
            ville: data['ville'] ?? '',
            photoUrl: data['photoUrl'] ?? '',
            nombreAchats: data['nombreAchats'] ?? 0,
            montantTotalAchats: data['montantTotalAchats'] ?? 0.0,
            fidelise: data['fidelise'] ?? false,
            derniereVisite: data['derniereVisite'] != null
                ? (data['derniereVisite'] as Timestamp).toDate()
                : null,
            idMagasin: data['idMagasin'] ?? '',
            nomMagasin: data['nomMagasin'] ?? '',
            isActive: data['isActive'] ?? true,
            date: data['date'],
            typeClient: data['typeClient'],
          );
        }).toList();
      });
    } catch (e) {
      throw Exception("Erreur lors de l'écoute des clients du magasin: $e");
    }
  }

  // Changer le statut actif/inactif d'un client
  Future<void> changerStatutClient(
      String idMagasin, String idClient, bool nouveauStatut) async {
    try {
      // Chemin vers le document du client
      String clientPath =
          '$_magasinsCollection/$idMagasin/$_clientsSubcollection';

      // Utiliser le FirebaseHelper pour mettre à jour uniquement le champ isActive
      await _firebaseHelper.updateDocument(
        collectionPath: clientPath,
        documentId: idClient,
        data: {
          'isActive': nouveauStatut,
          'dateModification': FieldValue.serverTimestamp(),
        },
        merge: true,
      );
    } catch (e) {
      throw Exception("Erreur lors du changement de statut du client: $e");
    }
  }

  // FONCTIONS DE CLASSEMENT
  // -------------------------------------------------------

  /// Obtient tous les clients d'un magasin avec leur rang selon un critère spécifique
  /// Critères possibles: 'score' (combiné), 'montant', 'achats'
  Future<List<Map<String, dynamic>>> getClientsAvecRangParMagasin(
      String idMagasin,
      {String critere = 'score'}) async {
    try {
      List<Client> clients = await getClientsParMagasin(idMagasin);

      // Pas de classement si aucun client
      if (clients.isEmpty) {
        return [];
      }

      // Trouver les valeurs maximales pour normalisation
      double maxMontant = 0;
      int maxAchats = 0;

      for (var client in clients) {
        if (client.montantTotalAchats > maxMontant)
          maxMontant = client.montantTotalAchats;
        if (client.nombreAchats > maxAchats) maxAchats = client.nombreAchats;
      }

      // Éviter la division par zéro
      if (maxMontant == 0) maxMontant = 1;
      if (maxAchats == 0) maxAchats = 1;

      // Liste pour stocker les clients avec leur score
      List<Map<String, dynamic>> clientsAvecScore = [];

      // Calculer le score pour chaque client selon le critère
      for (var client in clients) {
        double score;

        switch (critere) {
          case 'montant':
            score = client.montantTotalAchats;
            break;
          case 'achats':
            score = client.nombreAchats.toDouble();
            break;
          case 'score':
          default:
            // Score combiné (70% montant, 30% nombre d'achats)
            score = (client.montantTotalAchats / maxMontant * 0.7) +
                (client.nombreAchats / maxAchats * 0.3);
            break;
        }

        clientsAvecScore.add({
          'client': client,
          'score': score,
        });
      }

      // Trier par score en ordre décroissant
      clientsAvecScore.sort((a, b) => b['score'].compareTo(a['score']));

      // Attribuer le rang
      List<Map<String, dynamic>> clientsAvecRang = [];
      for (int i = 0; i < clientsAvecScore.length; i++) {
        // Gestion des égalités: même score = même rang
        int rang = i + 1;
        if (i > 0 &&
            clientsAvecScore[i]['score'] == clientsAvecScore[i - 1]['score']) {
          rang = clientsAvecRang[i - 1]['rang'];
        }

        clientsAvecRang.add({
          'client': clientsAvecScore[i]['client'],
          'score': clientsAvecScore[i]['score'],
          'rang': rang,
        });
      }

      return clientsAvecRang;
    } catch (e) {
      throw Exception(
          "Erreur lors du calcul du classement des clients par magasin: $e");
    }
  }

  /// Obtient le rang d'un client spécifique dans un magasin
  Future<int> getRangClientDansMagasin(String idMagasin, String idClient,
      {String critere = 'score'}) async {
    try {
      List<Map<String, dynamic>> clientsAvecRang =
          await getClientsAvecRangParMagasin(idMagasin, critere: critere);

      // Rechercher le client dans la liste classée
      for (var clientAvecRang in clientsAvecRang) {
        if (clientAvecRang['client'].idClient == idClient) {
          return clientAvecRang['rang'];
        }
      }

      // Client non trouvé
      return 0;
    } catch (e) {
      throw Exception("Erreur lors de la récupération du rang du client: $e");
    }
  }

  /// Obtient les meilleurs clients d'un magasin avec leur rang
  Future<List<Map<String, dynamic>>> getTopClientsAvecRangParMagasin(
      String idMagasin,
      {int limit = 10,
      String critere = 'score'}) async {
    try {
      List<Map<String, dynamic>> clientsAvecRang =
          await getClientsAvecRangParMagasin(idMagasin, critere: critere);

      // Retourner uniquement les N premiers clients
      return clientsAvecRang.take(limit).toList();
    } catch (e) {
      throw Exception(
          "Erreur lors de la récupération des top clients avec rang: $e");
    }
  }

  // FONCTIONS DE FILTRAGE
  // -------------------------------------------------------

  /// Obtient uniquement les clients fidélisés d'un magasin
  Future<List<Client>> getClientsFidelisesParMagasin(String idMagasin) async {
    try {
      List<Client> clients = await getClientsParMagasin(idMagasin);
      return clients.where((client) => client.fidelise).toList();
    } catch (e) {
      throw Exception(
          "Erreur lors de la récupération des clients fidélisés: $e");
    }
  }

  /// Obtient les clients actifs d'un magasin
  Future<List<Client>> getClientsActifsParMagasin(String idMagasin) async {
    try {
      List<Client> clients = await getClientsParMagasin(idMagasin);
      return clients.where((client) => client.isActive).toList();
    } catch (e) {
      throw Exception("Erreur lors de la récupération des clients actifs: $e");
    }
  }

  /// Obtient les clients inactifs d'un magasin
  Future<List<Client>> getClientsInactifsParMagasin(String idMagasin) async {
    try {
      List<Client> clients = await getClientsParMagasin(idMagasin);
      return clients.where((client) => !client.isActive).toList();
    } catch (e) {
      throw Exception(
          "Erreur lors de la récupération des clients inactifs: $e");
    }
  }

  /// Obtient les clients qui ont effectué des achats récemment
  Future<List<Client>> getClientsRecentsByMagasin(String idMagasin,
      {int nbJours = 30}) async {
    try {
      List<Client> clients = await getClientsParMagasin(idMagasin);

      // Date pivot pour les achats récents
      DateTime datePivot = DateTime.now().subtract(Duration(days: nbJours));

      return clients
          .where((client) =>
              client.derniereVisite != null &&
              client.derniereVisite!.isAfter(datePivot))
          .toList();
    } catch (e) {
      throw Exception("Erreur lors de la récupération des clients récents: $e");
    }
  }

  // FONCTIONS DE STATISTIQUES
  // -------------------------------------------------------

  /// Obtient les statistiques des clients par magasin
  Future<Map<String, dynamic>> getStatistiquesClientParMagasin(
      String idMagasin) async {
    try {
      List<Client> clients = await getClientsParMagasin(idMagasin);

      int totalClients = clients.length;
      int clientsActifs = clients.where((c) => c.isActive).length;
      int clientsFidelises = clients.where((c) => c.fidelise).length;
      double montantTotalVentes =
          clients.fold(0.0, (sum, client) => sum + client.montantTotalAchats);
      int nombreTotalAchats =
          clients.fold(0, (sum, client) => sum + client.nombreAchats);
      double panierMoyen =
          nombreTotalAchats > 0 ? montantTotalVentes / nombreTotalAchats : 0.0;

      // Ajouter le calcul de moyenne par client
      double montantMoyenParClient =
          totalClients > 0 ? montantTotalVentes / totalClients : 0.0;
      double nombreMoyenAchatsParClient =
          totalClients > 0 ? nombreTotalAchats / totalClients : 0.0;

      // Identifier le client avec le montant le plus élevé
      Client? clientMeilleurMontant = clients.isEmpty
          ? null
          : clients.reduce(
              (a, b) => a.montantTotalAchats > b.montantTotalAchats ? a : b);

      // Identifier le client avec le plus grand nombre d'achats
      Client? clientPlusAchats = clients.isEmpty
          ? null
          : clients.reduce((a, b) => a.nombreAchats > b.nombreAchats ? a : b);

      return {
        'totalClients': totalClients,
        'clientsActifs': clientsActifs,
        'clientsFidelises': clientsFidelises,
        'tauxFidelisation':
            totalClients > 0 ? (clientsFidelises / totalClients * 100) : 0.0,
        'montantTotalVentes': montantTotalVentes,
        'nombreTotalAchats': nombreTotalAchats,
        'panierMoyen': panierMoyen,
        'montantMoyenParClient': montantMoyenParClient,
        'nombreMoyenAchatsParClient': nombreMoyenAchatsParClient,
        'meilleurClientMontant': clientMeilleurMontant != null
            ? {
                'idClient': clientMeilleurMontant.idClient,
                'nomClient': clientMeilleurMontant.nomClient,
                'montant': clientMeilleurMontant.montantTotalAchats,
              }
            : null,
        'meilleurClientAchats': clientPlusAchats != null
            ? {
                'idClient': clientPlusAchats.idClient,
                'nomClient': clientPlusAchats.nomClient,
                'nombreAchats': clientPlusAchats.nombreAchats,
              }
            : null,
      };
    } catch (e) {
      throw Exception(
          "Erreur lors de la récupération des statistiques des clients: $e");
    }
  }
}
// Modifiez votre classe Client pour gérer correctement les valeurs nulles

class Client {
  final String? idClient;
  final String idMagasin;
  final String nomMagasin;
  final String nomClient;
  final String contact;
  final String ville;
  final String photoUrl;
  final bool isActive;
  final bool fidelise;
  final String typeClient;
  final int nombreAchats;
  final double montantTotalAchats;
  final DateTime? derniereVisite;
  final Timestamp? date;

  Client({
    this.idClient,
    required this.idMagasin,
    required this.nomMagasin,
    required this.nomClient,
    required this.contact,
    this.ville = '',
    this.photoUrl = '',
    this.isActive = true,
    this.fidelise = false,
    required this.typeClient,
    this.nombreAchats = 0,
    this.montantTotalAchats = 0.0,
    this.derniereVisite,
    this.date,
  });

  // Méthode factory pour créer un Client à partir d'un Document Firestore
  factory Client.fromDocument(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return Client(
      idClient: doc.id,
      idMagasin: data['idMagasin'] ?? '',
      nomMagasin: data['nomMagasin'] ?? '',
      nomClient: data['nomClient'] ?? '',
      contact: data['contact'] ?? '',
      ville: data['ville'] ?? '',
      photoUrl: data['photoUrl'] ?? '',
      isActive: data['isActive'] ?? true,
      fidelise: data['fidelise'] ?? false,
      typeClient: data['typeClient'] ?? 'Particulier',
      nombreAchats: data['nombreAchats'] ?? 0,
      montantTotalAchats: (data['montantTotalAchats'] ?? 0.0).toDouble(),
      derniereVisite: data['derniereVisite'] != null
          ? (data['derniereVisite'] as Timestamp).toDate()
          : null,
      date: data['date'] as Timestamp?,
    );
  }

  // Méthode pour cloner un client avec quelques modifications
  Client copyWith({
    String? idClient,
    String? idMagasin,
    String? nomMagasin,
    String? nomClient,
    String? contact,
    String? ville,
    String? photoUrl,
    bool? isActive,
    bool? fidelise,
    String? typeClient,
    int? nombreAchats,
    double? montantTotalAchats,
    DateTime? derniereVisite,
    Timestamp? date,
  }) {
    return Client(
      idClient: idClient ?? this.idClient,
      idMagasin: idMagasin ?? this.idMagasin,
      nomMagasin: nomMagasin ?? this.nomMagasin,
      nomClient: nomClient ?? this.nomClient,
      contact: contact ?? this.contact,
      ville: ville ?? this.ville,
      photoUrl: photoUrl ?? this.photoUrl,
      isActive: isActive ?? this.isActive,
      fidelise: fidelise ?? this.fidelise,
      typeClient: typeClient ?? this.typeClient,
      nombreAchats: nombreAchats ?? this.nombreAchats,
      montantTotalAchats: montantTotalAchats ?? this.montantTotalAchats,
      derniereVisite: derniereVisite ?? this.derniereVisite,
      date: date ?? this.date,
    );
  }

  // Méthode pour convertir le client en Map pour Firestore
  Map<String, dynamic> toMap() {
    return {
      'idMagasin': idMagasin,
      'nomMagasin': nomMagasin,
      'nomClient': nomClient,
      'contact': contact,
      'ville': ville,
      'photoUrl': photoUrl,
      'isActive': isActive,
      'fidelise': fidelise,
      'typeClient': typeClient,
      'nombreAchats': nombreAchats,
      'montantTotalAchats': montantTotalAchats,
      'derniereVisite':
          derniereVisite != null ? Timestamp.fromDate(derniereVisite!) : null,
      'date': date ?? Timestamp.now(),
    };
  }
}
