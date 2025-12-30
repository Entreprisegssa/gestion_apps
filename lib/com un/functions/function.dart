// const functions = require('firebase-functions');
// const admin = require('firebase-admin');
// admin.initializeApp();

// const db = admin.firestore();

// // Cloud Function déclenchée par un planificateur (toutes les heures par exemple)
// exports.generatePrecalculatedReports = functions.pubsub.schedule('every 1 hours').onRun(async (context) => {
//   try {
//     // Récupérer tous les magasins actifs
//     const magasinsSnapshot = await db.collection('magasins')
//       .where('actif', '==', true)
//       .get();
    
//     if (magasinsSnapshot.empty) {
//       console.log('Aucun magasin actif trouvé');
//       return null;
//     }
    
//     // Créer une liste de promesses pour traiter chaque magasin en parallèle
//     const updatePromises = [];
    
//     // Périodes standard à précalculer
//     const periodes = [
//       { type: 'last_7_days', days: 7 },
//       { type: 'last_30_days', days: 30 },
//       { type: 'last_90_days', days: 90 },
//       { type: 'current_month', custom: true },
//       { type: 'previous_month', custom: true }
//     ];
    
//     // Pour chaque magasin
//     magasinsSnapshot.forEach(magasinDoc => {
//       const magasinId = magasinDoc.id;
      
//       // Pour chaque période
//       periodes.forEach(periode => {
//         updatePromises.push(generateMagasinReport(magasinId, periode.type, periode.days, periode.custom));
//       });
//     });
    
//     // Une fois tous les rapports de magasins générés, générer les rapports globaux
//     const magasinUpdates = await Promise.all(updatePromises);
    
//     // Générer les rapports globaux pour l'entreprise
//     const globalPromises = periodes.map(periode => 
//       generateGlobalReport(periode.type, periode.days, periode.custom)
//     );
    
//     await Promise.all(globalPromises);
    
//     console.log('Tous les rapports précalculés ont été générés avec succès');
//     return null;
//   } catch (error) {
//     console.error('Erreur lors de la génération des rapports précalculés:', error);
//     return null;
//   }
// });

// // Fonction pour générer un rapport précalculé pour un magasin et une période donnée
// async function generateMagasinReport(magasinId, periodeType, days = 30, isCustomPeriod = false) {
//   try {
//     const now = new Date();
//     let debut, fin;
    
//     // Déterminer la période
//     if (isCustomPeriod) {
//       if (periodeType === 'current_month') {
//         debut = new Date(now.getFullYear(), now.getMonth(), 1);
//         fin = now;
//       } else if (periodeType === 'previous_month') {
//         debut = new Date(now.getFullYear(), now.getMonth() - 1, 1);
//         fin = new Date(now.getFullYear(), now.getMonth(), 0);
//       }
//     } else {
//       debut = new Date(now.getTime() - (days * 24 * 60 * 60 * 1000));
//       fin = now;
//     }
    
//     // Récupérer les informations du magasin
//     const magasinSnapshot = await db.collection('magasins').doc(magasinId).get();
//     const magasinData = magasinSnapshot.data();
//     const magasinNom = magasinData.nom || 'Magasin inconnu';
    
//     // Récupérer les vendeurs du magasin
//     const vendeursSnapshot = await db.collection('appsusers')
//       .where('magasinId', '==', magasinId)
//       .where('active', '==', true)
//       .get();
    
//     const vendeurs = [];
//     vendeursSnapshot.forEach(userDoc => {
//       const userData = userDoc.data();
      
//       // Traiter les rôles comme dans ServiceReporting._processRoles
//       const roleFlags = processRoles(userData.role);
      
//       if (roleFlags.canSell) {
//         vendeurs.push({
//           id: userDoc.id,
//           nom: userData.nom || 'Sans nom',
//           role: roleFlags.mainRole
//         });
//       }
//     });
    
//     // Créer la structure du rapport
//     const rapport = {
//       metadata: {
//         periode: {
//           debut: admin.firestore.Timestamp.fromDate(debut),
//           fin: admin.firestore.Timestamp.fromDate(fin)
//         },
//         derniereMiseAJour: admin.firestore.FieldValue.serverTimestamp(),
//         periodeType: periodeType,
//         version: 1
//       },
//       magasin: {
//         id: magasinId,
//         nom: magasinNom
//       },
//       ventes: await genererRapportVentes(magasinId, debut, fin, vendeurs),
//       stock: await genererRapportStock(magasinId, debut, fin),
//       transferts: await genererRapportTransferts(magasinId, debut, fin),
//       ajustements: await genererRapportAjustements(magasinId, debut, fin),
//       kpi: {}, // Sera calculé après
//       vendeurs: {}
//     };
    
//     // Calculer les performances des vendeurs
//     rapport.vendeurs.performances = await genererPerformancesVendeurs(magasinId, debut, fin, vendeurs);
    
//     // Calculer les KPI généraux
//     rapport.kpi = calculerKPI(rapport);
    
//     // Sauvegarder le rapport complet
//     await db.collection('magasins')
//       .doc(magasinId)
//       .collection('rapports_precalcules')
//       .doc(periodeType)
//       .set(rapport);
    
//     console.log(`Rapport précalculé généré pour le magasin ${magasinId} (${periodeType})`);
//     return rapport;
//   } catch (error) {
//     console.error(`Erreur lors de la génération du rapport pour le magasin ${magasinId}:`, error);
//     throw error;
//   }
// }

// // Fonction pour générer le rapport global de l'entreprise pour une période donnée
// async function generateGlobalReport(periodeType, days = 30, isCustomPeriod = false) {
//   try {
//     const now = new Date();
//     let debut, fin;
    
//     // Déterminer la période comme dans generateMagasinReport
//     if (isCustomPeriod) {
//       if (periodeType === 'current_month') {
//         debut = new Date(now.getFullYear(), now.getMonth(), 1);
//         fin = now;
//       } else if (periodeType === 'previous_month') {
//         debut = new Date(now.getFullYear(), now.getMonth() - 1, 1);
//         fin = new Date(now.getFullYear(), now.getMonth(), 0);
//       }
//     } else {
//       debut = new Date(now.getTime() - (days * 24 * 60 * 60 * 1000));
//       fin = now;
//     }
    
//     // Récupérer tous les rapports précalculés des magasins pour cette période
//     const magasinsSnapshot = await db.collection('magasins')
//       .where('actif', '==', true)
//       .get();
    
//     // Récupérer les rapports de tous les magasins
//     const rapportsMagasins = [];
//     const promisesRapports = [];
    
//     magasinsSnapshot.forEach(magasinDoc => {
//       const magasinId = magasinDoc.id;
//       const promise = db.collection('magasins')
//         .doc(magasinId)
//         .collection('rapports_precalcules')
//         .doc(periodeType)
//         .get()
//         .then(doc => {
//           if (doc.exists) {
//             rapportsMagasins.push({
//               magasinId: magasinId,
//               nom: magasinDoc.data().nom || 'Magasin inconnu',
//               rapport: doc.data()
//             });
//           }
//         });
      
//       promisesRapports.push(promise);
//     });
    
//     // Attendre que tous les rapports soient récupérés
//     await Promise.all(promisesRapports);
    
//     // Préparer le rapport global
//     const rapportGlobal = {
//       metadata: {
//         periode: {
//           debut: admin.firestore.Timestamp.fromDate(debut),
//           fin: admin.firestore.Timestamp.fromDate(fin)
//         },
//         derniereMiseAJour: admin.firestore.FieldValue.serverTimestamp(),
//         periodeType: periodeType,
//         version: 1,
//         nombreMagasins: rapportsMagasins.length
//       },
//       entreprise: {
//         magasins: rapportsMagasins.map(m => ({ id: m.magasinId, nom: m.nom }))
//       },
//       ventes: genererSyntheseVentesGlobale(rapportsMagasins, debut, fin),
//       stock: genererSyntheseStockGlobale(rapportsMagasins, debut, fin),
//       transferts: genererSyntheseTransfertsGlobale(rapportsMagasins, debut, fin),
//       ajustements: genererSyntheseAjustementsGlobale(rapportsMagasins, debut, fin),
//       kpi: {},
//       performances: genererPerformancesMagasins(rapportsMagasins)
//     };
    
//     // Calculer les KPI globaux
//     rapportGlobal.kpi = calculerKPIGlobaux(rapportGlobal);
    
//     // Sauvegarder le rapport global
//     await db.collection('entreprise')
//       .doc('rapports_precalcules')
//       .collection('global')
//       .doc(periodeType)
//       .set(rapportGlobal);
    
//     console.log(`Rapport précalculé global généré (${periodeType})`);
//     return rapportGlobal;
//   } catch (error) {
//     console.error('Erreur lors de la génération du rapport global:', error);
//     throw error;
//   }
// }

// // Génération du rapport des ventes pour un magasin
// async function genererRapportVentes(magasinId, debut, fin, vendeurs) {
//   try {
//     // Structure pour stocker les données agrégées
//     const venteParJour = {};
//     const ventesParProduit = {};
//     const ventesParVendeur = {};
//     const ventesParCategorie = {};
//     const ventesData = [];
    
//     // Variables pour calculer les totaux
//     let totalVentes = 0;
//     let totalProduits = 0;
//     let montantMaxJour = 0;
//     let montantMinJour = Number.POSITIVE_INFINITY;
//     let nombreVentes = 0;
    
//     // Calculer le nombre de jours dans la période
//     const nombreJours = Math.floor((fin - debut) / (24 * 60 * 60 * 1000)) + 1;
    
//     // Initialiser les données par jour
//     for (let i = 0; i < nombreJours; i++) {
//       const jour = new Date(debut);
//       jour.setDate(debut.getDate() + i);
//       const jourFormate = jour.toISOString().slice(0, 10);
//       venteParJour[jourFormate] = 0;
//     }
    
//     // Récupérer les ventes sur la période
//     const ventesSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('ventes')
//       .where('date', '>=', admin.firestore.Timestamp.fromDate(debut))
//       .where('date', '<=', admin.firestore.Timestamp.fromDate(fin))
//       .where('annule', '==', false)
//       .orderBy('date', 'desc')
//       .get();
    
//     // Traiter les ventes
//     ventesSnapshot.forEach(venteDoc => {
//       const venteData = venteDoc.data();
//       const dateVente = venteData.date.toDate();
//       const jourVente = dateVente.toISOString().slice(0, 10);
      
//       // Ajouter au montant total du jour
//       const montantVente = venteData.totalVente || 0;
//       venteParJour[jourVente] = (venteParJour[jourVente] || 0) + montantVente;
      
//       // Compter les ventes par vendeur
//       const vendeurId = venteData.idVendeur || 'inconnu';
//       const vendeurNom = venteData.nomVendeur || 'Inconnu';
//       const vendeurKey = `${vendeurId}:${vendeurNom}`;
//       ventesParVendeur[vendeurKey] = (ventesParVendeur[vendeurKey] || 0) + montantVente;
      
//       // Compter les ventes par produit et par catégorie
//       const produits = venteData.produits || [];
//       produits.forEach(produit => {
//         const produitId = produit.idProduit || '';
//         const produitNom = produit.nomProduit || 'Inconnu';
//         const produitKey = `${produitId}:${produitNom}`;
//         const prixTotal = produit.prixTotalProduit || 0;
//         const categorie = produit.categorie || 'Non catégorisé';
        
//         ventesParProduit[produitKey] = (ventesParProduit[produitKey] || 0) + prixTotal;
//         ventesParCategorie[categorie] = (ventesParCategorie[categorie] || 0) + prixTotal;
//         totalProduits += (produit.qteProduit || 0);
//       });
      
//       // Mettre à jour les totaux
//       totalVentes += montantVente;
//       nombreVentes++;
      
//       // Ajouter aux données détaillées
//       ventesData.push({
//         id: venteDoc.id,
//         date: admin.firestore.Timestamp.fromDate(dateVente),
//         montant: montantVente,
//         vendeur: vendeurNom,
//         vendeurId: vendeurId,
//         nombreProduits: produits.length
//       });
//     });
    
//     // Trouver le min et max par jour
//     for (const [jour, montant] of Object.entries(venteParJour)) {
//       if (montant > montantMaxJour) montantMaxJour = montant;
//       if (montant < montantMinJour && montant > 0) montantMinJour = montant;
//     }
//     if (montantMinJour === Number.POSITIVE_INFINITY) montantMinJour = 0;
    
//     // Formater les données pour les graphiques
//     const venteParJourGraph = Object.entries(venteParJour).map(([date, montant]) => ({
//       date,
//       montant
//     })).sort((a, b) => a.date.localeCompare(b.date));
    
//     // Préparer les données des tops produits
//     const topProduits = Object.entries(ventesParProduit).map(([key, montant]) => {
//       const [id, nom] = key.split(':');
//       return {
//         id,
//         nom: nom || 'Inconnu',
//         montant,
//         pourcentage: totalVentes > 0 ? `${((montant / totalVentes) * 100).toFixed(1)}%` : '0%'
//       };
//     }).sort((a, b) => b.montant - a.montant);
    
//     // Préparer les données des tops vendeurs
//     const topVendeurs = Object.entries(ventesParVendeur).map(([key, montant]) => {
//       const [id, nom] = key.split(':');
//       return {
//         id,
//         nom: nom || 'Inconnu',
//         montant,
//         pourcentage: totalVentes > 0 ? `${((montant / totalVentes) * 100).toFixed(1)}%` : '0%'
//       };
//     }).sort((a, b) => b.montant - a.montant);
    
//     // Préparer les données des ventes par catégorie
//     const ventesParCategorieGraph = Object.entries(ventesParCategorie).map(([categorie, montant]) => ({
//       categorie,
//       montant,
//       pourcentage: totalVentes > 0 ? `${((montant / totalVentes) * 100).toFixed(1)}%` : '0%'
//     })).sort((a, b) => b.montant - a.montant);
    
//     // Calculer quelques statistiques
//     const moyenneVentesParJour = nombreJours > 0 ? totalVentes / nombreJours : 0;
//     const moyenneMontantParVente = nombreVentes > 0 ? totalVentes / nombreVentes : 0;
//     const moyenneProduitParVente = nombreVentes > 0 ? totalProduits / nombreVentes : 0;
    
//     // Retourner les données structurées
//     return {
//       totaux: {
//         montant: totalVentes,
//         nombreVentes,
//         nombreProduits: totalProduits,
//         moyenneVentesParJour,
//         moyenneMontantParVente,
//         moyenneProduitParVente,
//         montantMaxJour,
//         montantMinJour
//       },
//       graphiques: {
//         venteParJour: venteParJourGraph,
//         topProduits: topProduits.slice(0, 10), // Top 10 seulement
//         topVendeurs,
//         ventesParCategorie: ventesParCategorieGraph
//       },
//       detailsVentes: ventesData
//     };
//   } catch (error) {
//     console.error(`Erreur lors de la génération du rapport des ventes pour le magasin ${magasinId}:`, error);
//     return {
//       totaux: { montant: 0, nombreVentes: 0, nombreProduits: 0 },
//       graphiques: { venteParJour: [], topProduits: [], topVendeurs: [] },
//       detailsVentes: []
//     };
//   }
// }

// // Génération du rapport de stock pour un magasin
// async function genererRapportStock(magasinId, debut, fin) {
//   try {
//     // Récupérer tous les produits du magasin
//     const produitsSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('produits')
//       .get();
    
//     if (produitsSnapshot.empty) {
//       return {
//         totaux: {
//           nombreProduits: 0,
//           valeurTotaleStock: 0,
//           nombreProduitsStockCritique: 0,
//           nombreProduitsStockNul: 0
//         },
//         graphiques: {
//           stockParCategorie: []
//         },
//         produits: []
//       };
//     }
    
//     // Structures pour stocker les données
//     const produitsData = [];
//     let valeurTotaleStock = 0;
//     let nombreProduitsStockCritique = 0;
//     let nombreProduitsStockNul = 0;
//     const stockParCategorie = {};
    
//     // Récupérer les entrées en stock pour la période
//     const entreeSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('entrees_stock')
//       .where('dateCreation', '>=', admin.firestore.Timestamp.fromDate(debut))
//       .where('dateCreation', '<=', admin.firestore.Timestamp.fromDate(fin))
//       .orderBy('dateCreation', 'desc')
//       .get();
    
//     // Récupérer les ventes (sorties de stock) pour la période
//     const venteSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('ventes')
//       .where('date', '>=', admin.firestore.Timestamp.fromDate(debut))
//       .where('date', '<=', admin.firestore.Timestamp.fromDate(fin))
//       .where('annule', '==', false)
//       .orderBy('date', 'desc')
//       .get();
    
//     // Comptabiliser les mouvements de stock par produit
//     const mouvementsParProduit = {};
    
//     // Traiter les entrées en stock
//     entreeSnapshot.forEach(doc => {
//       const data = doc.data();
//       const produitsList = data.produits || [];
      
//       produitsList.forEach(produit => {
//         const produitId = produit.id || '';
//         if (!produitId) return;
        
//         if (!mouvementsParProduit[produitId]) {
//           mouvementsParProduit[produitId] = {
//             entrees: 0,
//             sorties: 0,
//             ajustements: 0,
//             mouvements: []
//           };
//         }
        
//         const quantite = produit.qte || 0;
//         mouvementsParProduit[produitId].entrees += quantite;
        
//         // Ajouter aux mouvements détaillés
//         mouvementsParProduit[produitId].mouvements.push({
//           id: doc.id,
//           type: 'entree',
//           date: data.dateCreation,
//           quantite,
//           reference: data.numBon || '',
//           fournisseur: data.fournisseur || 'Fournisseur inconnu'
//         });
//       });
//     });
    
//     // Traiter les ventes (sorties)
//     venteSnapshot.forEach(doc => {
//       const data = doc.data();
//       const produitsList = data.produits || [];
      
//       produitsList.forEach(produit => {
//         const produitId = produit.idProduit || '';
//         if (!produitId) return;
        
//         if (!mouvementsParProduit[produitId]) {
//           mouvementsParProduit[produitId] = {
//             entrees: 0,
//             sorties: 0,
//             ajustements: 0,
//             mouvements: []
//           };
//         }
        
//         const quantite = produit.qteProduit || 0;
//         mouvementsParProduit[produitId].sorties += quantite;
        
//         // Ajouter aux mouvements détaillés
//         mouvementsParProduit[produitId].mouvements.push({
//           id: doc.id,
//           type: 'vente',
//           date: data.date,
//           quantite,
//           montant: produit.prixTotalProduit || 0,
//           vendeur: data.nomVendeur || 'Vendeur inconnu'
//         });
//       });
//     });
    
//     // Pour chaque produit, récupérer son état actuel et calculer sa valeur
//     produitsSnapshot.forEach(doc => {
//       const produit = doc.data();
      
//       // Calculer la valeur du stock
//       const prixAchat = produit.prixAchat || 0;
//       const valeurStock = produit.qte * prixAchat;
//       valeurTotaleStock += valeurStock;
      
//       // Vérifier si le stock est critique ou nul
//       const estCritique = (produit.qte || 0) <= (produit.qteCritique || 0);
//       const estNul = (produit.qte || 0) <= 0;
      
//       if (estCritique) nombreProduitsStockCritique++;
//       if (estNul) nombreProduitsStockNul++;
      
//       // Agréger par catégorie
//       const categorie = produit.categorie || 'Non catégorisé';
//       stockParCategorie[categorie] = (stockParCategorie[categorie] || 0) + valeurStock;
      
//       // Récupérer les mouvements
//       const mouvements = mouvementsParProduit[doc.id] || {
//         entrees: 0,
//         sorties: 0,
//         ajustements: 0,
//         mouvements: []
//       };
      
//       // Trier les mouvements par date
//       mouvements.mouvements.sort((a, b) => b.date.toMillis() - a.date.toMillis());
      
//       // Calculer le taux de rotation du stock
//       const sorties = mouvements.sorties || 0;
//       const tauxRotation = produit.qte > 0 ? sorties / produit.qte : 0;
      
//       // Ajouter aux données des produits
//       produitsData.push({
//         id: doc.id,
//         nom: produit.nomProduit || 'Produit sans nom',
//         categorie: produit.categorie || 'Non catégorisé',
//         unite: produit.unite || '',
//         stockActuel: produit.qte || 0,
//         stockCritique: produit.qteCritique || 0,
//         estCritique,
//         estNul,
//         prixAchat,
//         prixVente: produit.prixVente || 0,
//         valeurStock,
//         reference: produit.reference || '',
//         mouvements: {
//           entrees: mouvements.entrees,
//           sorties: mouvements.sorties,
//           ajustements: mouvements.ajustements,
//           tauxRotation,
//           details: mouvements.mouvements
//         }
//       });
//     });
    
//     // Trier par stock croissant (les plus critiques d'abord)
//     produitsData.sort((a, b) => a.stockActuel - b.stockActuel);
    
//     // Formater pour graphique
//     const stockParCategorieGraph = Object.entries(stockParCategorie).map(([categorie, valeur]) => ({
//       categorie,
//       valeur,
//       pourcentage: valeurTotaleStock > 0 ? `${((valeur / valeurTotaleStock) * 100).toFixed(1)}%` : '0%'
//     })).sort((a, b) => b.valeur - a.valeur);
    
//     return {
//       totaux: {
//         nombreProduits: produitsSnapshot.size,
//         valeurTotaleStock,
//         nombreProduitsStockCritique,
//         nombreProduitsStockNul,
//         pourcentageCritique: produitsSnapshot.size > 0 
//           ? `${((nombreProduitsStockCritique / produitsSnapshot.size) * 100).toFixed(1)}%` 
//           : '0%'
//       },
//       graphiques: {
//         stockParCategorie: stockParCategorieGraph
//       },
//       produits: produitsData
//     };
//   } catch (error) {
//     console.error(`Erreur lors de la génération du rapport de stock pour le magasin ${magasinId}:`, error);
//     return {
//       totaux: {
//         nombreProduits: 0,
//         valeurTotaleStock: 0,
//         nombreProduitsStockCritique: 0,
//         nombreProduitsStockNul: 0
//       },
//       graphiques: {
//         stockParCategorie: []
//       },
//       produits: []
//     };
//   }
// }

// // Génération du rapport des transferts pour un magasin
// async function genererRapportTransferts(magasinId, debut, fin) {
//   try {
//     // Récupérer les transferts entrants
//     const transfertsEntrantsSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('transferts_recus')
//       .where('dateTransfert', '>=', admin.firestore.Timestamp.fromDate(debut))
//       .where('dateTransfert', '<=', admin.firestore.Timestamp.fromDate(fin))
//       .orderBy('dateTransfert', 'desc')
//       .get();
    
//     // Récupérer les transferts sortants
//     const transfertsSortantsSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('transferts_realises')
//       .where('dateTransfert', '>=', admin.firestore.Timestamp.fromDate(debut))
//       .where('dateTransfert', '<=', admin.firestore.Timestamp.fromDate(fin))
//       .orderBy('dateTransfert', 'desc')
//       .get();
    
//     const transfertsEntrants = [];
//     const transfertsSortants = [];
    
//     // Traiter les transferts entrants
//     transfertsEntrantsSnapshot.forEach(doc => {
//       const data = doc.data();
//       transfertsEntrants.push({...data, id: doc.id});
//     });
    
//     // Traiter les transferts sortants
//     transfertsSortantsSnapshot.forEach(doc => {
//       const data = doc.data();
//       transfertsSortants.push({...data, id: doc.id});
//     });
    
//     // Calculer les statistiques
//     const totalTransfertsEntrants = transfertsEntrants.length;
//     const totalTransfertsSortants = transfertsSortants.length;
    
//     // Regroupement des produits transférés
//     const produitsEntrants = {};
//     const produitsSortants = {};
    
//     // Traiter les produits des transferts entrants
//     transfertsEntrants.forEach(transfert => {
//       const produits = transfert.produits || [];
//       produits.forEach(produit => {
//         const produitId = produit.produitId || '';
//         const produitNom = produit.produitNom || 'Inconnu';
//         const quantite = parseFloat(produit.quantite) || 0;
        
//         if (!produitsEntrants[produitId]) {
//           produitsEntrants[produitId] = {
//             id: produitId,
//             nom: produitNom,
//             quantiteTotale: 0,
//             unite: produit.unite || '',
//             transferts: []
//           };
//         }
        
//         produitsEntrants[produitId].quantiteTotale += quantite;
//         produitsEntrants[produitId].transferts.push({
//           transfertId: transfert.id,
//           date: transfert.dateTransfert,
//           quantite,
//           magasinSource: transfert.magasinSourceNom || 'Inconnu'
//         });
//       });
//     });
    
//     // Traiter les produits des transferts sortants
//     transfertsSortants.forEach(transfert => {
//       const produits = transfert.produits || [];
//       produits.forEach(produit => {
//         const produitId = produit.produitId || '';
//         const produitNom = produit.produitNom || 'Inconnu';
//         const quantite = parseFloat(produit.quantite) || 0;
        
//         if (!produitsSortants[produitId]) {
//           produitsSortants[produitId] = {
//             id: produitId,
//             nom: produitNom,
//             quantiteTotale: 0,
//             unite: produit.unite || '',
//             transferts: []// Traiter les produits des transferts sortants (suite)
//           produitsSortants[produitId].quantiteTotale += quantite;
//           produitsSortants[produitId].transferts.push({
//             transfertId: transfert.id,
//             date: transfert.dateTransfert,
//             quantite,
//             magasinDestination: transfert.magasinDestinationNom || 'Inconnu'
//           });
//         });
//       });
    
//     // Transformer en listes pour faciliter l'utilisation
//     const produitsEntrantsList = Object.values(produitsEntrants);
//     const produitsSortantsList = Object.values(produitsSortants);
    
//     // Trier par quantité totale décroissante
//     produitsEntrantsList.sort((a, b) => b.quantiteTotale - a.quantiteTotale);
//     produitsSortantsList.sort((a, b) => b.quantiteTotale - a.quantiteTotale);
    
//     return {
//       totaux: {
//         entrants: totalTransfertsEntrants,
//         sortants: totalTransfertsSortants,
//       },
//       produits: {
//         entrants: produitsEntrantsList,
//         sortants: produitsSortantsList,
//       },
//       transferts: {
//         entrants: transfertsEntrants,
//         sortants: transfertsSortants,
//       }
//     };
//   } catch (error) {
//     console.error(`Erreur lors de la génération du rapport des transferts pour le magasin ${magasinId}:`, error);
//     return {
//       totaux: { entrants: 0, sortants: 0 },
//       produits: { entrants: [], sortants: [] },
//       transferts: { entrants: [], sortants: [] }
//     };
//   }
// }

// // Génération du rapport des ajustements pour un magasin
// async function genererRapportAjustements(magasinId, debut, fin) {
//   try {
//     // Récupérer tous les bons d'entrée qui peuvent contenir des ajustements
//     const bonsSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('entrees_stock')
//       .where('dateCreation', '<=', admin.firestore.Timestamp.fromDate(fin))
//       .get();
    
//     const ajustements = [];
//     const ajustementsParProduit = {};
//     const totalAjustementParMotif = {};
    
//     // Pour chaque bon, récupérer ses ajustements
//     const ajustementPromises = [];
    
//     bonsSnapshot.forEach(bonDoc => {
//       const bonId = bonDoc.id;
//       const bonData = bonDoc.data();
      
//       // Récupérer les traces d'ajustements pour ce bon
//       const promise = db.collection('magasins')
//         .doc(magasinId)
//         .collection('entrees_stock')
//         .doc(bonId)
//         .collection('traces_ajustements')
//         .doc('historique')
//         .get()
//         .then(tracesSnapshot => {
//           if (tracesSnapshot.exists) {
//             const tracesData = tracesSnapshot.data();
            
//             if (tracesData && tracesData.ajustements) {
//               const ajustementsList = tracesData.ajustements;
              
//               for (const ajustement of ajustementsList) {
//                 // Vérifier si l'ajustement est dans la période
//                 if (ajustement.dateAjustement) {
//                   const dateAjustement = ajustement.dateAjustement.toDate();
                  
//                   if (dateAjustement >= debut && dateAjustement <= fin) {
//                     // Construire l'ajustement
//                     const ajustementData = {
//                       produitId: ajustement.produitId || '',
//                       nomProduit: ajustement.nomProduit || 'Inconnu',
//                       unite: ajustement.unite || '',
//                       quantiteAvant: ajustement.quantiteAvant || 0,
//                       quantiteApres: ajustement.quantiteApres || 0,
//                       difference: ajustement.difference || 0,
//                       typeAjustement: ajustement.typeAjustement || 'inconnu',
//                       motif: ajustement.motif || '',
//                       userId: ajustement.userId || '',
//                       userNom: ajustement.userNom || 'Utilisateur inconnu',
//                       date: ajustement.dateAjustement,
//                       bonId,
//                       bonReference: bonData.numBon || '',
//                       fournisseur: bonData.fournisseur || 'Fournisseur inconnu'
//                     };
                    
//                     ajustements.push(ajustementData);
                    
//                     // Ajouter aux ajustements par produit
//                     const produitId = ajustement.produitId || '';
//                     if (!ajustementsParProduit[produitId]) {
//                       ajustementsParProduit[produitId] = [];
//                     }
//                     ajustementsParProduit[produitId].push(ajustementData);
                    
//                     // Compter par motif
//                     const motif = ajustement.motif || 'Non spécifié';
//                     totalAjustementParMotif[motif] = (totalAjustementParMotif[motif] || 0) + 1;
//                   }
//                 }
//               }
//             }
//           }
//         });
      
//       ajustementPromises.push(promise);
//     });
    
//     // Attendre que tous les ajustements soient récupérés
//     await Promise.all(ajustementPromises);
    
//     // Trier les ajustements par date (du plus récent au plus ancien)
//     ajustements.sort((a, b) => b.date.toMillis() - a.date.toMillis());
    
//     // Préparer des résumés par produit
//     const resumeParProduit = [];
    
//     Object.entries(ajustementsParProduit).forEach(([produitId, ajustementsList]) => {
//       // Calculer les totaux pour ce produit
//       let totalAugmentation = 0;
//       let totalDiminution = 0;
      
//       for (const ajustement of ajustementsList) {
//         const difference = ajustement.difference || 0;
//         if (difference > 0) {
//           totalAugmentation += difference;
//         } else {
//           totalDiminution += Math.abs(difference);
//         }
//       }
      
//       // Ajouter au résumé
//       if (ajustementsList.length > 0) {
//         resumeParProduit.push({
//           produitId,
//           nomProduit: ajustementsList[0].nomProduit || 'Inconnu',
//           unite: ajustementsList[0].unite || '',
//           nombreAjustements: ajustementsList.length,
//           totalAugmentation,
//           totalDiminution,
//           bilan: totalAugmentation - totalDiminution
//         });
//       }
//     });
    
//     // Trier par nombre d'ajustements décroissant
//     resumeParProduit.sort((a, b) => b.nombreAjustements - a.nombreAjustements);
    
//     // Formater les motifs pour graphique
//     const motifsGraph = Object.entries(totalAjustementParMotif).map(([motif, nombre]) => ({
//       motif,
//       nombre
//     })).sort((a, b) => b.nombre - a.nombre);
    
//     return {
//       totaux: {
//         nombreAjustements: ajustements.length
//       },
//       produits: resumeParProduit,
//       motifs: motifsGraph,
//       ajustements: ajustements
//     };
//   } catch (error) {
//     console.error(`Erreur lors de la génération du rapport des ajustements pour le magasin ${magasinId}:`, error);
//     return {
//       totaux: { nombreAjustements: 0 },
//       produits: [],
//       motifs: [],
//       ajustements: []
//     };
//   }
// }

// // Génération des performances des vendeurs
// async function genererPerformancesVendeurs(magasinId, debut, fin, vendeurs) {
//   try {
//     // Récupérer les ventes de la période
//     const venteSnapshot = await db.collection('magasins')
//       .doc(magasinId)
//       .collection('ventes')
//       .where('date', '>=', admin.firestore.Timestamp.fromDate(debut))
//       .where('date', '<=', admin.firestore.Timestamp.fromDate(fin))
//       .where('annule', '==', false)
//       .orderBy('date', 'desc')
//       .get();
    
//     // Préparer les objets pour les statistiques des vendeurs
//     const vendeursMap = {};
    
//     // Initialiser les données pour chaque vendeur
//     vendeurs.forEach(vendeur => {
//       vendeursMap[vendeur.id] = {
//         id: vendeur.id,
//         nom: vendeur.nom,
//         role: vendeur.role,
//         nombreVentes: 0,
//         montantTotal: 0,
//         panierMoyen: 0,
//         ventesParJour: {},
//         nombreClients: 0,
//         produitsPlusVendus: {},
//         detailsVentes: []
//       };
      
//       // Initialiser les ventes par jour
//       const nombreJours = Math.floor((fin - debut) / (24 * 60 * 60 * 1000)) + 1;
//       for (let i = 0; i < nombreJours; i++) {
//         const jour = new Date(debut);
//         jour.setDate(debut.getDate() + i);
//         const jourFormate = jour.toISOString().slice(0, 10);
//         vendeursMap[vendeur.id].ventesParJour[jourFormate] = 0;
//       }
//     });
    
//     // Traiter les ventes
//     venteSnapshot.forEach(doc => {
//       const data = doc.data();
//       const vendeurId = data.idVendeur || '';
      
//       // Ignorer si le vendeur n'est pas dans notre liste (peut-être un ex-employé)
//       if (!vendeurId || !vendeursMap[vendeurId]) return;
      
//       // Mettre à jour les statistiques du vendeur
//       vendeursMap[vendeurId].nombreVentes++;
//       vendeursMap[vendeurId].montantTotal += (data.totalVente || 0);
      
//       // Mettre à jour les ventes par jour
//       const dateVente = data.date.toDate();
//       const jourVente = dateVente.toISOString().slice(0, 10);
//       vendeursMap[vendeurId].ventesParJour[jourVente] = 
//         (vendeursMap[vendeurId].ventesParJour[jourVente] || 0) + (data.totalVente || 0);
      
//       // Mettre à jour les produits vendus
//       const produits = data.produits || [];
//       produits.forEach(produit => {
//         const produitNom = produit.nomProduit || 'Inconnu';
//         const montant = produit.prixTotalProduit || 0;
//         vendeursMap[vendeurId].produitsPlusVendus[produitNom] = 
//           (vendeursMap[vendeurId].produitsPlusVendus[produitNom] || 0) + montant;
//       });
      
//       // Ajouter aux détails des ventes
//       vendeursMap[vendeurId].detailsVentes.push({
//         id: doc.id,
//         date: data.date,
//         montant: data.totalVente || 0,
//         nombreProduits: produits.length
//       });
//     });
    
//     // Finaliser les calculs et formater les données
//     const performancesVendeurs = [];
    
//     for (const [vendeurId, vendeur] of Object.entries(vendeursMap)) {
//       // Calculer le panier moyen
//       if (vendeur.nombreVentes > 0) {
//         vendeur.panierMoyen = vendeur.montantTotal / vendeur.nombreVentes;
//       }
      
//       // Formater les ventes par jour pour graphique
//       const ventesParJourGraph = Object.entries(vendeur.ventesParJour).map(([jour, montant]) => ({
//         date: jour,
//         montant
//       })).sort((a, b) => a.date.localeCompare(b.date));
      
//       // Transformer les produits les plus vendus en liste triée
//       const produitsPlusVendus = Object.entries(vendeur.produitsPlusVendus).map(([produit, montant]) => ({
//         produit,
//         montant
//       })).sort((a, b) => b.montant - a.montant);
      
//       // Remplacer les données originales par les versions formatées
//       vendeur.ventesParJour = ventesParJourGraph;
//       vendeur.produitsPlusVendus = produitsPlusVendus.slice(0, 5); // Top 5 seulement
      
//       performancesVendeurs.push(vendeur);
//     }
    
//     // Trier les vendeurs par montant total de ventes (décroissant)
//     performancesVendeurs.sort((a, b) => b.montantTotal - a.montantTotal);
    
//     return performancesVendeurs;
//   } catch (error) {
//     console.error(`Erreur lors de la génération des performances des vendeurs pour le magasin ${magasinId}:`, error);
//     return [];
//   }
// }

// // Fonction pour générer la synthèse des ventes globale de l'entreprise
// function genererSyntheseVentesGlobale(rapportsMagasins, debut, fin) {
//   try {
//     // Structures pour stocker les données agrégées
//     const venteParJour = {};
//     const ventesParProduit = {};
//     const ventesParMagasin = {};
//     const ventesParVendeur = {};
//     const detailsVentesParMagasin = [];
    
//     // Variables pour calculer les totaux
//     let totalVentes = 0;
//     let totalProduits = 0;
//     let nombreVentes = 0;
//     let montantMaxJour = 0;
//     let montantMinJour = Number.POSITIVE_INFINITY;
    
//     // Calculer le nombre de jours dans la période
//     const nombreJours = Math.floor((fin - debut) / (24 * 60 * 60 * 1000)) + 1;
    
//     // Initialiser les données par jour
//     for (let i = 0; i < nombreJours; i++) {
//       const jour = new Date(debut);
//       jour.setDate(debut.getDate() + i);
//       const jourFormate = jour.toISOString().slice(0, 10);
//       venteParJour[jourFormate] = 0;
//     }
    
//     // Agréger les données de chaque magasin
//     for (const { magasinId, nom, rapport } of rapportsMagasins) {
//       if (!rapport.ventes) continue;
      
//       const donneesVentes = rapport.ventes;
      
//       // Ajouter aux totaux
//       totalVentes += donneesVentes.totaux.montant || 0;
//       totalProduits += donneesVentes.totaux.nombreProduits || 0;
//       nombreVentes += donneesVentes.totaux.nombreVentes || 0;
      
//       // Ajouter aux ventes par magasin
//       ventesParMagasin[nom] = donneesVentes.totaux.montant || 0;
      
//       // Ajouter aux détails par magasin
//       detailsVentesParMagasin.push({
//         magasinId,
//         magasinNom: nom,
//         montantTotal: donneesVentes.totaux.montant || 0,
//         nombreVentes: donneesVentes.totaux.nombreVentes || 0,
//         nombreProduits: donneesVentes.totaux.nombreProduits || 0,
//         moyenneVentesQuotidienne: donneesVentes.totaux.moyenneVentesParJour || 0,
//         panierMoyen: donneesVentes.totaux.moyenneMontantParVente || 0
//       });
      
//       // Agréger les ventes par jour
//       if (donneesVentes.graphiques && donneesVentes.graphiques.venteParJour) {
//         donneesVentes.graphiques.venteParJour.forEach(vente => {
//           const date = vente.date;
//           const montant = vente.montant || 0;
//           if (date && venteParJour[date] !== undefined) {
//             venteParJour[date] += montant;
//           }
//         });
//       }
      
//       // Agréger les ventes par produit
//       if (donneesVentes.graphiques && donneesVentes.graphiques.topProduits) {
//         donneesVentes.graphiques.topProduits.forEach(produit => {
//           const id = produit.id || '';
//           const nom = produit.nom || 'Inconnu';
//           const produitKey = `${id}:${nom}`;
//           const montant = produit.montant || 0;
          
//           ventesParProduit[produitKey] = (ventesParProduit[produitKey] || 0) + montant;
//         });
//       }
      
//       // Agréger les ventes par vendeur
//       if (donneesVentes.graphiques && donneesVentes.graphiques.topVendeurs) {
//         donneesVentes.graphiques.topVendeurs.forEach(vendeur => {
//           const id = vendeur.id || '';
//           const nomVendeur = vendeur.nom || 'Inconnu';
//           const magasinPrefix = `${nom}: `;
//           const vendeurKey = `${id}:${magasinPrefix}${nomVendeur}`;
//           const montant = vendeur.montant || 0;
          
//           ventesParVendeur[vendeurKey] = (ventesParVendeur[vendeurKey] || 0) + montant;
//         });
//       }
//     }
    
//     // Trouver le min et max par jour
//     for (const montant of Object.values(venteParJour)) {
//       if (montant > montantMaxJour) montantMaxJour = montant;
//       if (montant < montantMinJour && montant > 0) montantMinJour = montant;
//     }
//     if (montantMinJour === Number.POSITIVE_INFINITY) montantMinJour = 0;
    
//     // Formater les données pour les graphiques
//     const venteParJourGraph = Object.entries(venteParJour).map(([date, montant]) => ({
//       date,
//       montant
//     })).sort((a, b) => a.date.localeCompare(b.date));
    
//     // Préparer les données des tops produits
//     const topProduits = Object.entries(ventesParProduit).map(([key, montant]) => {
//       const [id, nom] = key.split(':');
//       return {
//         id,
//         nom: nom || 'Inconnu',
//         montant,
//         pourcentage: totalVentes > 0 ? `${((montant / totalVentes) * 100).toFixed(1)}%` : '0%'
//       };
//     }).sort((a, b) => b.montant - a.montant);
    
//     // Préparer les données des tops vendeurs
//     const topVendeurs = Object.entries(ventesParVendeur).map(([key, montant]) => {
//       const [id, nom] = key.split(':');
//       return {
//         id,
//         nom: nom || 'Inconnu',
//         montant,
//         pourcentage: totalVentes > 0 ? `${((montant / totalVentes) * 100).toFixed(1)}%` : '0%'
//       };
//     }).sort((a, b) => b.montant - a.montant);
    
//     // Préparer les données des ventes par magasin pour graphique
//     const ventesParMagasinGraph = Object.entries(ventesParMagasin).map(([magasin, montant]) => ({
//       magasin,
//       montant,
//       pourcentage: totalVentes > 0 ? `${((montant / totalVentes) * 100).toFixed(1)}%` : '0%'
//     })).sort((a, b) => b.montant - a.montant);
    
//     // Calculer quelques statistiques
//     const moyenneVentesParJour = nombreJours > 0 ? totalVentes / nombreJours : 0;
//     const moyenneMontantParVente = nombreVentes > 0 ? totalVentes / nombreVentes : 0;
//     const moyenneProduitParVente = nombreVentes > 0 ? totalProduits / nombreVentes : 0;
    
//     return {
//       totaux: {
//         montant: totalVentes,
//         nombreVentes,
//         nombreProduits: totalProduits,
//         moyenneVentesParJour: moyenneVentesParJour,
//         moyenneMontantParVente,
//         moyenneProduitParVente,
//         montantMaxJour,
//         montantMinJour
//       },
//       graphiques: {
//         venteParJour: venteParJourGraph,
//         topProduits: topProduits.slice(0, 10), // Top 10 seulement
//         topVendeurs: topVendeurs.slice(0, 10), // Top 10 seulement
//         ventesParMagasin: ventesParMagasinGraph
//       },
//       detailsParMagasin: detailsVentesParMagasin
//     };
//   } catch (error) {
//     console.error('Erreur lors de la génération de la synthèse des ventes globale:', error);
//     return {
//       totaux: { montant: 0, nombreVentes: 0, nombreProduits: 0 },
//       graphiques: { venteParJour: [], topProduits: [], topVendeurs: [], ventesParMagasin: [] },
//       detailsParMagasin: []
//     };
//   }
// }

// // Fonction pour générer la synthèse des stocks globale de l'entreprise
// function genererSyntheseStockGlobale(rapportsMagasins, debut, fin) {
//   try {
//     // Structures pour stocker les données agrégées
//     const produitsGlobaux = {};
//     const stockParCategorie = {};
//     const detailsStockParMagasin = [];
    
//     // Variables pour calculer les totaux
//     let valeurTotaleStock = 0;
//     let nombreProduitsTotal = 0;
//     let nombreProduitsStockCritique = 0;
//     let nombreProduitsStockNul = 0;
    
//     // Agréger les données de chaque magasin
//     for (const { magasinId, nom, rapport } of rapportsMagasins) {
//       if (!rapport.stock) continue;
      
//       const donneesStock = rapport.stock;
      
//       // Ajouter aux totaux
//       valeurTotaleStock += donneesStock.totaux.valeurTotaleStock || 0;
//       nombreProduitsStockCritique += donneesStock.totaux.nombreProduitsStockCritique || 0;
//       nombreProduitsStockNul += donneesStock.totaux.nombreProduitsStockNul || 0;
      
//       // Ajouter aux détails par magasin
//       detailsStockParMagasin.push({
//         magasinId,
//         magasinNom: nom,
//         valeurStock: donneesStock.totaux.valeurTotaleStock || 0,
//         nombreProduits: donneesStock.totaux.nombreProduits || 0,
//         nombreProduitsStockCritique: donneesStock.totaux.nombreProduitsStockCritique || 0,
//         nombreProduitsStockNul: donneesStock.totaux.nombreProduitsStockNul || 0,
//         pourcentageCritique: donneesStock.totaux.pourcentageCritique || '0%'
//       });
      
//       // Agréger le stock par catégorie
//       if (donneesStock.graphiques && donneesStock.graphiques.stockParCategorie) {
//         donneesStock.graphiques.stockParCategorie.forEach(categorieItem => {
//           const categorie = categorieItem.categorie || 'Non catégorisé';
//           const valeur = categorieItem.valeur || 0;
//           stockParCategorie[categorie] = (stockParCategorie[categorie] || 0) + valeur;
//         });
//       }
      
//       // Agréger les produits
//       if (donneesStock.produits) {
//         nombreProduitsTotal += donneesStock.produits.length;
        
//         donneesStock.produits.forEach(produit => {
//           const produitId = produit.id || '';
//           const produitNom = produit.nom || 'Inconnu';
          
//           if (produitId) {
//             if (!produitsGlobaux[produitId]) {
//               produitsGlobaux[produitId] = {
//                 id: produitId,
//                 nom: produitNom,
//                 categorie: produit.categorie || 'Non catégorisé',
//                 unite: produit.unite || '',
//                 stockTotal: 0,
//                 valeurTotale: 0,
//                 detailsParMagasin: []
//               };
//             }
            
//             // Mettre à jour les stocks totaux
//             produitsGlobaux[produitId].stockTotal += (produit.stockActuel || 0);
//             produitsGlobaux[produitId].valeurTotale += (produit.valeurStock || 0);
            
//             // Ajouter les détails par magasin
//             produitsGlobaux[produitId].detailsParMagasin.push({
//               magasinId,
//               magasinNom: nom,
//               stock: produit.stockActuel || 0,
//               valeur: produit.valeurStock || 0,
//               prixAchat: produit.prixAchat || 0,
//               prixVente: produit.prixVente || 0,
//               estCritique: produit.estCritique || false,
//               estNul: produit.estNul || false
//             });
//           }
//         });
//       }
//     }
    
//     // Transformer les produits en liste et trier
//     const produitsListe = Object.values(produitsGlobaux);
//     produitsListe.sort((a, b) => b.valeurTotale - a.valeurTotale);
    
//     // Formater le stock par catégorie pour graphique
//     const stockParCategorieGraph = Object.entries(stockParCategorie).map(([categorie, valeur]) => ({
//       categorie,
//       valeur,
//       pourcentage: valeurTotaleStock > 0 ? `${((valeur / valeurTotaleStock) * 100).toFixed(1)}%` : '0%'
//     })).sort((a, b) => b.valeur - a.valeur);
    
//     return {
//       totaux: {
//         valeurTotaleStock,
//         nombreProduitsUniques: produitsListe.length,
//         nombreProduitsTotal, // Inclut les doublons entre magasins
//         nombreProduitsStockCritique,
//         nombreProduitsStockNul
//       },
//       graphiques: {
//         stockParCategorie: stockParCategorieGraph
//       },
//       produits: produitsListe,
//       detailsParMagasin: detailsStockParMagasin
//     };
//   } catch (error) {
//     console.error('Erreur lors de la génération de la synthèse des stocks globale:', error);
//     return {
//       totaux: { valeurTotaleStock: 0, nombreProduitsUniques: 0 },
//       graphiques: { stockParCategorie: [] },
//       produits: [],
//       detailsParMagasin: []
//     };
//   }
// }

// // Fonction pour générer la synthèse des transferts globale
// function genererSyntheseTransfertsGlobale(rapportsMagasins, debut, fin) {
//   try {
//     // Structures pour stocker les données agrégées
//     const matriceTransferts = {};
//     const totalTransfertsParMagasin = {};
//     const totalTransfertsEntrantsParMagasin = {};
//     const totalTransfertsSortantsParMagasin = {};
//     const produitsTransferes = {};
    
//     // Variables pour calculer les totaux
//     let totalTransferts = 0;
//     const statutsGlobaux = {};
    
//     // Initialiser la matrice pour tous les magasins
//     for (const { magasinId } of rapportsMagasins) {
//       matriceTransferts[magasinId] = {};
      
//       for (const { magasinId: autreMagasinId } of rapportsMagasins) {
//         if (autreMagasinId !== magasinId) {
//           matriceTransferts[magasinId][autreMagasinId] = 0;
//         }
//       }
      
//       totalTransfertsParMagasin[magasinId] = 0;
//       totalTransfertsEntrantsParMagasin[magasinId] = 0;
//       totalTransfertsSortantsParMagasin[magasinId] = 0;
//     }
    
//     // Agréger les données de chaque magasin
//     for (const { magasinId, nom, rapport } of rapportsMagasins) {
//       if (!rapport.transferts) continue;
      
//       const donneesTransferts = rapport.transferts;
      
//       // Traiter les transferts sortants
//       if (donneesTransferts.transferts && donneesTransferts.transferts.sortants) {
//         for (const transfert of donneesTransferts.transferts.sortants) {
//           const destinationId = transfert.magasinDestinationId || '';
          
//           if (destinationId && matriceTransferts[magasinId] && matriceTransferts[magasinId][destinationId] !== undefined) {
//             matriceTransferts[magasinId][destinationId] += 1;
//             totalTransferts++;
//             totalTransfertsParMagasin[magasinId] = (totalTransfertsParMagasin[magasinId] || 0) + 1;
//             totalTransfertsSortantsParMagasin[magasinId] = (totalTransfertsSortantsParMagasin[magasinId] || 0) + 1;
//           }
          
//           // Compter par statut
//           const statut = transfert.statut || 'inconnu';
//           statutsGlobaux[statut] = (statutsGlobaux[statut] || 0) + 1;
          
//           // Agréger les produits transférés
//           const produits = transfert.produits || [];
//           for (const produit of produits) {
//             const produitId = produit.produitId || '';
//             const produitNconst produitNom = produit.produitNom || 'Inconnu';
//            const quantite = parseFloat(produit.quantite) || 0;
           
//            if (produitId) {
//              if (!produitsTransferes[produitId]) {
//                produitsTransferes[produitId] = {
//                  id: produitId,
//                  nom: produitNom,
//                  unite: produit.unite || '',
//                  quantiteTotale: 0,
//                  nombreTransferts: 0
//                };
//              }
             
//              produitsTransferes[produitId].quantiteTotale += quantite;
//              produitsTransferes[produitId].nombreTransferts += 1;
//            }
//          }
//        }
//      }
     
//      // Compter les transferts entrants
//      if (donneesTransferts.transferts && donneesTransferts.transferts.entrants) {
//        totalTransfertsEntrantsParMagasin[magasinId] = (totalTransfertsEntrantsParMagasin[magasinId] || 0) + 
//          donneesTransferts.transferts.entrants.length;
//      }
//    }
   
//    // Transformer les produits en liste et trier
//    const produitsListe = Object.values(produitsTransferes);
//    produitsListe.sort((a, b) => b.quantiteTotale - a.quantiteTotale);
   
//    // Préparer les données de la matrice de transferts pour visualisation
//    const matriceTransfertsData = [];
//    const magasinIdsToNames = {};
   
//    // Créer un mapping des IDs vers les noms
//    for (const { magasinId, nom } of rapportsMagasins) {
//      magasinIdsToNames[magasinId] = nom;
//    }
   
//    // Générer les données de la matrice
//    for (const [sourceId, destinations] of Object.entries(matriceTransferts)) {
//      for (const [destinationId, nombre] of Object.entries(destinations)) {
//        if (nombre > 0) {
//          matriceTransfertsData.push({
//            source: magasinIdsToNames[sourceId] || 'Inconnu',
//            destination: magasinIdsToNames[destinationId] || 'Inconnu',
//            nombre
//          });
//        }
//      }
//    }
   
//    // Trier par nombre décroissant
//    matriceTransfertsData.sort((a, b) => b.nombre - a.nombre);
   
//    // Préparer les données des transferts par magasin
//    const transfertsParMagasin = rapportsMagasins.map(({ magasinId, nom }) => ({
//      magasinId,
//      magasinNom: nom,
//      totalTransferts: totalTransfertsParMagasin[magasinId] || 0,
//      transfertsEntrants: totalTransfertsEntrantsParMagasin[magasinId] || 0,
//      transfertsSortants: totalTransfertsSortantsParMagasin[magasinId] || 0
//    })).sort((a, b) => b.totalTransferts - a.totalTransferts);
   
//    // Formater les statuts pour graphique
//    const statutsGraph = Object.entries(statutsGlobaux).map(([statut, nombre]) => ({
//      statut,
//      nombre,
//      pourcentage: totalTransferts > 0 ? `${((nombre / totalTransferts) * 100).toFixed(1)}%` : '0%'
//    })).sort((a, b) => b.nombre - a.nombre);
   
//    return {
//      totaux: {
//        nombreTransferts: totalTransferts,
//        nombreMagasins: rapportsMagasins.length
//      },
//      matriceTransferts: matriceTransfertsData,
//      statuts: statutsGraph,
//      transfertsParMagasin,
//      produitsTransferes: produitsListe.slice(0, 20) // Top 20 seulement
//    };
//  } catch (error) {
//    console.error('Erreur lors de la génération de la synthèse des transferts globale:', error);
//    return {
//      totaux: { nombreTransferts: 0, nombreMagasins: 0 },
//      matriceTransferts: [],
//      statuts: [],
//      transfertsParMagasin: [],
//      produitsTransferes: []
//    };
//  }
// }

// // Fonction pour générer la synthèse des ajustements globale
// function genererSyntheseAjustementsGlobale(rapportsMagasins, debut, fin) {
//  try {
//    // Structures pour stocker les données agrégées
//    const totalAjustementsParMagasin = {};
//    const ajustementsParProduit = {};
//    const totalAjustementParMotif = {};
//    const tousAjustements = [];
   
//    // Variables pour calculer les totaux
//    let totalAjustements = 0;
//    let totalAugmentations = 0;
//    let totalDiminutions = 0;
   
//    // Agréger les données de chaque magasin
//    for (const { magasinId, nom, rapport } of rapportsMagasins) {
//      if (!rapport.ajustements) continue;
     
//      const donneesAjustements = rapport.ajustements;
     
//      // Ajouter aux totaux
//      const nombreAjustements = donneesAjustements.totaux.nombreAjustements || 0;
//      totalAjustements += nombreAjustements;
//      totalAjustementsParMagasin[magasinId] = nombreAjustements;
     
//      // Agréger les motifs
//      if (donneesAjustements.motifs) {
//        for (const motif of donneesAjustements.motifs) {
//          const motifTexte = motif.motif || 'Non spécifié';
//          const nombre = motif.nombre || 0;
//          totalAjustementParMotif[motifTexte] = (totalAjustementParMotif[motifTexte] || 0) + nombre;
//        }
//      }
     
//      // Agréger les ajustements par produit
//      if (donneesAjustements.produits) {
//        for (const produit of donneesAjustements.produits) {
//          const produitId = produit.produitId || '';
//          const nomProduit = produit.nomProduit || 'Inconnu';
         
//          if (produitId) {
//            if (!ajustementsParProduit[produitId]) {
//              ajustementsParProduit[produitId] = {
//                id: produitId,
//                nom: nomProduit,
//                unite: produit.unite || '',
//                nombreAjustements: 0,
//                totalAugmentation: 0,
//                totalDiminution: 0,
//                bilan: 0,
//                parMagasin: {}
//              };
//            }
           
//            // Mettre à jour les totaux pour ce produit
//            ajustementsParProduit[produitId].nombreAjustements += produit.nombreAjustements || 0;
//            ajustementsParProduit[produitId].totalAugmentation += produit.totalAugmentation || 0;
//            ajustementsParProduit[produitId].totalDiminution += produit.totalDiminution || 0;
//            ajustementsParProduit[produitId].bilan = 
//              ajustementsParProduit[produitId].totalAugmentation - 
//              ajustementsParProduit[produitId].totalDiminution;
           
//            // Ajouter les détails par magasin
//            ajustementsParProduit[produitId].parMagasin[magasinId] = {
//              magasinId,
//              magasinNom: nom,
//              nombreAjustements: produit.nombreAjustements || 0,
//              totalAugmentation: produit.totalAugmentation || 0,
//              totalDiminution: produit.totalDiminution || 0,
//              bilan: (produit.totalAugmentation || 0) - (produit.totalDiminution || 0)
//            };
           
//            // Mettre à jour les totaux globaux
//            totalAugmentations += produit.totalAugmentation || 0;
//            totalDiminutions += produit.totalDiminution || 0;
//          }
//        }
//      }
     
//      // Ajouter tous les ajustements individuels avec référence au magasin
//      if (donneesAjustements.ajustements) {
//        for (const ajustement of donneesAjustements.ajustements) {
//          const ajustementComplet = { ...ajustement, magasinId, magasinNom: nom };
//          tousAjustements.push(ajustementComplet);
//        }
//      }
//    }
   
//    // Transformer les produits en liste et trier
//    const produitsListe = Object.values(ajustementsParProduit);
//    produitsListe.sort((a, b) => b.nombreAjustements - a.nombreAjustements);
   
//    // Préparer les données des ajustements par magasin
//    const ajustementsParMagasin = rapportsMagasins.map(({ magasinId, nom }) => ({
//      magasinId,
//      magasinNom: nom,
//      nombreAjustements: totalAjustementsParMagasin[magasinId] || 0
//    })).sort((a, b) => b.nombreAjustements - a.nombreAjustements);
   
//    // Formater les motifs pour graphique
//    const motifsGraph = Object.entries(totalAjustementParMotif).map(([motif, nombre]) => ({
//      motif,
//      nombre,
//      pourcentage: totalAjustements > 0 ? `${((nombre / totalAjustements) * 100).toFixed(1)}%` : '0%'
//    })).sort((a, b) => b.nombre - a.nombre);
   
//    // Trier tous les ajustements par date (du plus récent au plus ancien)
//    tousAjustements.sort((a, b) => {
//      if (a.date && b.date) {
//        return b.date.toMillis ? b.date.toMillis() - a.date.toMillis() : 
//               b.date - a.date;
//      }
//      return 0;
//    });
   
//    return {
//      totaux: {
//        nombreAjustements: totalAjustements,
//        totalAugmentations,
//        totalDiminutions,
//        bilanNet: totalAugmentations - totalDiminutions
//      },
//      parMotif: motifsGraph,
//      parMagasin: ajustementsParMagasin,
//      produits: produitsListe.slice(0, 20), // Top 20 seulement
//      ajustements: tousAjustements.slice(0, 100) // Limiter pour éviter les données trop volumineuses
//    };
//  } catch (error) {
//    console.error('Erreur lors de la génération de la synthèse des ajustements globale:', error);
//    return {
//      totaux: { nombreAjustements: 0, totalAugmentations: 0, totalDiminutions: 0, bilanNet: 0 },
//      parMotif: [],
//      parMagasin: [],
//      produits: [],
//      ajustements: []
//    };
//  }
// }

// // Fonction pour générer les performances des magasins
// function genererPerformancesMagasins(rapportsMagasins) {
//  try {
//    // Calculer les totaux globaux pour référence
//    let totalVentesGlobal = 0;
//    let valeurStockGlobal = 0;
   
//    for (const { rapport } of rapportsMagasins) {
//      if (rapport.ventes) totalVentesGlobal += rapport.ventes.totaux.montant || 0;
//      if (rapport.stock) valeurStockGlobal += rapport.stock.totaux.valeurTotaleStock || 0;
//    }
   
//    // Structures pour stocker les données agrégées
//    const performancesMagasins = [];
//    const evolutionVentesParMagasin = [];
   
//    // Calculer les performances pour chaque magasin
//    for (const { magasinId, nom, rapport } of rapportsMagasins) {
//      // Ventes pour ce magasin
//      const montantVentes = rapport.ventes ? rapport.ventes.totaux.montant || 0 : 0;
//      const nombreVentes = rapport.ventes ? rapport.ventes.totaux.nombreVentes || 0 : 0;
     
//      // Stock pour ce magasin
//      const valeurStock = rapport.stock ? rapport.stock.totaux.valeurTotaleStock || 0 : 0;
//      const nombreProduits = rapport.stock ? rapport.stock.totaux.nombreProduits || 0 : 0;
     
//      // Calcul du pourcentage de contribution aux ventes globales
//      const pourcentageVentes = totalVentesGlobal > 0
//        ? ((montantVentes / totalVentesGlobal) * 100).toFixed(1) + '%'
//        : '0%';
     
//      // Calcul du pourcentage de contribution au stock global
//      const pourcentageStock = valeurStockGlobal > 0
//        ? ((valeurStock / valeurStockGlobal) * 100).toFixed(1) + '%'
//        : '0%';
     
//      // KPIs du magasin
//      const ventesQuotidiennes = rapport.ventes ? rapport.ventes.totaux.moyenneVentesParJour || 0 : 0;
//      const panierMoyen = rapport.ventes ? rapport.ventes.totaux.moyenneMontantParVente || 0 : 0;
//      const tauxRotation = rapport.kpi ? rapport.kpi.tauxRotation?.valeur || '0' : '0';
//      const pourcentageCritique = rapport.stock ? rapport.stock.totaux.pourcentageCritique || '0%' : '0%';
     
//      // Tendance du chiffre d'affaires
//      const tendance = rapport.kpi ? rapport.kpi.chiffreAffaires?.tendance || '0%' : '0%';
//      const tendancePositive = rapport.kpi ? rapport.kpi.chiffreAffaires?.tendancePositive || false : false;
     
//      // Récupérer les données de performance du magasin
//      performancesMagasins.push({
//        magasinId,
//        magasinNom: nom,
//        ville: rapport.magasin?.ville || '',
//        ventes: {
//          montantTotal: montantVentes,
//          pourcentage: pourcentageVentes,
//          nombreVentes,
//          ventesQuotidiennes,
//          panierMoyen,
//          tendance,
//          tendancePositive
//        },
//        stock: {
//          valeur: valeurStock,
//          pourcentage: pourcentageStock,
//          tauxRotation,
//          pourcentageCritique,
//          nombreProduits
//        }
//      });
     
//      // Récupérer les données d'évolution des ventes sur la période
//      if (rapport.ventes && rapport.ventes.graphiques && rapport.ventes.graphiques.venteParJour) {
//        const ventesJournalieres = rapport.ventes.graphiques.venteParJour;
       
//        // Ajouter le nom du magasin à chaque point de données
//        const ventesMagasin = ventesJournalieres.map(vente => ({
//          magasinId,
//          magasinNom: nom,
//          date: vente.date,
//          montant: vente.montant
//        }));
       
//        evolutionVentesParMagasin.push(...ventesMagasin);
//      }
//    }
   
//    // Trier les magasins par ventes décroissantes
//    performancesMagasins.sort((a, b) => b.ventes.montantTotal - a.ventes.montantTotal);
   
//    return {
//      performances: performancesMagasins,
//      evolutionVentes: evolutionVentesParMagasin
//    };
//  } catch (error) {
//    console.error('Erreur lors de la génération des performances des magasins:', error);
//    return {
//      performances: [],
//      evolutionVentes: []
//    };
//  }
// }

// // Fonction pour calculer les KPI
// function calculerKPI(rapport) {
//  try {
//    const kpi = {};
   
//    // Données de ventes
//    const ventes = rapport.ventes || {};
//    const totalVentes = ventes.totaux?.montant || 0;
//    const nombreVentes = ventes.totaux?.nombreVentes || 0;
//    const panierMoyen = ventes.totaux?.moyenneMontantParVente || 0;
//    const ventesQuotidiennes = ventes.totaux?.moyenneVentesParJour || 0;
   
//    // Données de stock
//    const stock = rapport.stock || {};
//    const valeurStock = stock.totaux?.valeurTotaleStock || 0;
//    const pourcentageStockCritique = stock.totaux?.pourcentageCritique || '0%';
   
//    // Calculer le taux de rotation du stock
//    const tauxRotation = valeurStock > 0 ? (totalVentes / valeurStock).toFixed(2) : '0';
   
//    // Construire l'objet KPI
//    kpi.chiffreAffaires = {
//      valeur: totalVentes,
//      tendance: '0%', // À calculer avec des données historiques
//      tendancePositive: true
//    };
   
//    kpi.nombreVentes = {
//      valeur: nombreVentes,
//      tendance: '0%', // À calculer avec des données historiques
//      tendancePositive: true
//    };
   
//    kpi.panierMoyen = {
//      valeur: panierMoyen,
//      tendance: '0%', // À calculer avec des données historiques
//      tendancePositive: true
//    };
   
//    kpi.ventesQuotidiennes = {
//      valeur: ventesQuotidiennes
//    };
   
//    kpi.valorisationStock = {
//      valeur: valeurStock,
//      pourcentageCritique
//    };
   
//    kpi.tauxRotation = {
//      valeur: tauxRotation
//    };
   
//    return kpi;
//  } catch (error) {
//    console.error('Erreur lors du calcul des KPI:', error);
//    return {};
//  }
// }

// // Fonction pour calculer les KPI globaux
// function calculerKPIGlobaux(rapportGlobal) {
//  try {
//    const kpi = {};
   
//    // Données de ventes
//    const ventes = rapportGlobal.ventes || {};
//    const totalVentes = ventes.totaux?.montant || 0;
//    const nombreVentes = ventes.totaux?.nombreVentes || 0;
//    const panierMoyen = ventes.totaux?.moyenneMontantParVente || 0;
//    const ventesQuotidiennes = ventes.totaux?.moyenneVentesParJour || 0;
   
//    // Données de stock
//    const stock = rapportGlobal.stock || {};
//    const valeurStock = stock.totaux?.valeurTotaleStock || 0;
//    const nombreProduitsUniques = stock.totaux?.nombreProduitsUniques || 0;
//    const nombreProduitsStockCritique = stock.totaux?.nombreProduitsStockCritique || 0;
   
//    // Calculer les pourcentages
//    const pourcentageStockCritique = nombreProduitsUniques > 0
//      ? ((nombreProduitsStockCritique / nombreProduitsUniques) * 100).toFixed(1) + '%'
//      : '0%';
   
//    // Calculer le taux de rotation
//    const tauxRotation = valeurStock > 0 ? (totalVentes / valeurStock).toFixed(2) : '0';
   
//    // Construire l'objet KPI
//    kpi.chiffreAffaires = {
//      valeur: totalVentes,
//      tendance: '0%', // À calculer avec des données historiques
//      tendancePositive: true
//    };
   
//    kpi.nombreVentes = {
//      valeur: nombreVentes,
//      tendance: '0%', // À calculer avec des données historiques
//      tendancePositive: true
//    };
   
//    kpi.panierMoyen = {
//      valeur: panierMoyen,
//      tendance: '0%', // À calculer avec des données historiques
//      tendancePositive: true
//    };
   
//    kpi.ventesQuotidiennes = {
//      valeur: ventesQuotidiennes
//    };
   
//    kpi.valorisationStock = {
//      valeur: valeurStock,
//      pourcentageCritique
//    };
   
//    kpi.tauxRotation = {
//      valeur: tauxRotation
//    };
   
//    return kpi;
//  } catch (error) {
//    console.error('Erreur lors du calcul des KPI globaux:', error);
//    return {};
//  }
// }

// // Fonction pour traiter les rôles (similaire à ServiceReporting._processRoles)
// function processRoles(roles) {
//  // Par défaut, pas de permissions
//  const roleFlags = {
//    // Rôles principaux
//    isAdmin: false,
//    isGerant: false,
//    isInterne: false,
//    isInterneSuper: false,
//    isExterne: false,
//    isVendeur: false,
//    isControleur: false,

//    // Permissions spécifiques
//    canSell: false,
//    canManageStock: false,
//    canManageTransfers: false,
//    canManagePrices: false,
//    canManageAdjustments: false,
//    canManageProducts: false,
//    canManageStores: false,
//    canManageAccounts: false
//  };
 
//  // Valeurs par défaut pour le retour
//  let mainRole = 'Utilisateur';
//  const permissions = [];

//  try {
//    // Convertir les rôles en liste
//    let rolesList = [];
//    if (Array.isArray(roles)) {
//      rolesList = roles.map(r => String(r).toLowerCase());
//    } else if (typeof roles === 'string') {
//      rolesList = [roles.toLowerCase()];
//    }
   
//    // Première passe : définir les rôles spécifiques
//    for (const role of rolesList) {
//      switch (role.toLowerCase()) {
//        case 'admin':
//          roleFlags.isAdmin = true;
//          enableAllPermissions(roleFlags);
//          break;
//        case 'controleur':
//        case 'contrôleur':
//        case 'contrôle':
//          roleFlags.isControleur = true;
//          roleFlags.canManageTransfers = true;
//          roleFlags.canManageAdjustments = true;
//          break;
//        case 'interne_super':
//          roleFlags.isInterneSuper = true;
//          roleFlags.canSell = true;
//          roleFlags.canManageStock = true;
//          roleFlags.canManageTransfers = true;
//          roleFlags.canManagePrices = true;
//          roleFlags.canManageAdjustments = true;
//          break;
//        case 'interne':
//          roleFlags.isInterne = true;
//          roleFlags.canSell = true;
//          roleFlags.canManageStock = true;
//          roleFlags.canManageTransfers = true;
//          break;
//        case 'externe':
//          roleFlags.isExterne = true;
//          roleFlags.canManageProducts = true;
//          roleFlags.canManageStores = true;
//          roleFlags.canManageAccounts = true;
//          break;
//        case 'peut vendre':
//          roleFlags.canSell = true;
//          roleFlags.isVendeur = true;
//          break;
//        case 'peut gérer les entrées en stock':
//          roleFlags.canManageStock = true;
//          break;
//        case 'peut gérer les transferts de produits':
//          roleFlags.canManageTransfers = true;
//          break;
//        case 'peut gérer les prix de ventes':
//          roleFlags.canManagePrices = true;
//          break;
//        case 'peut gérer les ajustements de stock':
//          roleFlags.canManageAdjustments = true;
//          break;
//        case 'peut gérer les produits':
//          roleFlags.canManageProducts = true;
//          break;
//        case 'peut gérer les magasins':
//          roleFlags.canManageStores = true;
//          break;
//        case 'peut gérer sous comptes':
//          roleFlags.canManageAccounts = true;
//          break;
//      }
//    }
   
//    // Identifier le rôle de Gérant
//    let internPermissionsCount = 0;
//    if (rolesList.includes('peut vendre')) internPermissionsCount++;
//    if (rolesList.includes('peut gérer les entrées en stock')) internPermissionsCount++;
//    if (rolesList.includes('peut gérer les transferts de produits')) internPermissionsCount++;
   
//    if (internPermissionsCount >= 2 && !roleFlags.isAdmin && !roleFlags.isControleur) {
//      roleFlags.isGerant = true;
//      roleFlags.canSell = true;
//      if (roleFlags.isVendeur) {
//        roleFlags.isVendeur = false;
//      }
//    }
   
//    // Vendeur simple
//    if (rolesList.includes('peut vendre') && 
//        internPermissionsCount === 1 && 
//        !roleFlags.isAdmin && 
//        !roleFlags.isControleur && 
//        !roleFlags.isGerant) {
//      roleFlags.isVendeur = true;
//      roleFlags.canSell = true;
//    }
   
//    // Déterminer le rôle principal
//    if (roleFlags.isAdmin) {
//      mainRole = 'Administrateur';
//    } else if (roleFlags.isControleur) {
//      mainRole = 'Contrôleur';
//    } else if (roleFlags.isGerant) {
//      mainRole = 'Gérant';
//    } else if (roleFlags.isInterneSuper) {
//      mainRole = 'Super Utilisateur Interne';
//    } else if (roleFlags.isExterne) {
//      mainRole = 'Administrateur Externe';
//    } else if (roleFlags.isVendeur) {
//      mainRole = 'Vendeur';
//    }
   
//    // Déterminer les permissions
//    if (roleFlags.canSell) permissions.push('Peut vendre');
//    if (roleFlags.canManageStock) permissions.push('Peut gérer les entrées en stock');
//    if (roleFlags.canManageTransfers) permissions.push('Peut gérer les transferts de produits');
//    if (roleFlags.canManagePrices) permissions.push('Peut gérer les prix de ventes');
//    if (roleFlags.canManageAdjustments) permissions.push('Peut gérer les ajustements de stock');
//    if (roleFlags.canManageProducts) permissions.push('Peut gérer les produits');
//    if (roleFlags.canManageStores) permissions.push('Peut gérer les magasins');
//    if (roleFlags.canManageAccounts) permissions.push('Peut gérer sous comptes');
   
//    if (roleFlags.isAdmin) {
//      permissions.length = 0;
//      permissions.push('Toutes les permissions');
//    }
   
//    return {
//      mainRole,
//      permissions,
//      roleFlags
//    };
//  } catch (error) {
//    console.error('Erreur lors du traitement des rôles:', error);
//    return { mainRole, permissions, roleFlags };
//  }
// }

// // Fonction pour activer toutes les permissions
// function enableAllPermissions(flags) {
//  for (const key in flags) {
//    flags[key] = true;
//  }
// }

// // Cloud Function pour recalculer les rapports d'un magasin spécifique
// exports.recalculateMagasinReports = functions.https.onCall(async (data, context) => {
//  // Vérifier l'authentification
//  if (!context.auth) {
//    throw new functions.https.HttpsError('unauthenticated', 'Vous devez être connecté pour exécuter cette fonction.');
//  }
 
//  // Vérifier les paramètres
//  const magasinId = data.magasinId;
//  if (!magasinId) {
//    throw new functions.https.HttpsError('invalid-argument', 'L\'identifiant du magasin est requis.');
//  }
 
//  try {
//    // Vérifier si le magasin existe
//    const magasinDoc = await db.collection('magasins').doc(magasinId).get();
//    if (!magasinDoc.exists) {
//      throw new functions.https.HttpsError('not-found', 'Magasin non trouvé.');
//    }
   
//    // Générer les rapports pour les périodes standard
//    const periodes = [
//      { type: 'last_7_days', days: 7 },
//      { type: 'last_30_days', days: 30 },
//      { type: 'last_90_days', days: 90 },
//      { type: 'current_month', custom: true },
//      { type: 'previous_month', custom: true }
//    ];
   
//    const promises = periodes.map(periode => 
//      generateMagasinReport(magasinId, periode.type, periode.days, periode.custom)
//    );
   
//    await Promise.all(promises);
   
//    return { success: true, message: 'Rapports recalculés avec succès' };
//  } catch (error) {
//    console.error('Erreur lors du recalcul des rapports:', error);
//    throw new functions.https.HttpsError('internal', 'Erreur lors du recalcul des rapports: ' + error.message);
//  }
// });

// // Cloud Function déclenchée après une nouvelle vente
// exports.onNewSale = functions.firestore
//  .document('magasins/{magasinId}/ventes/{venteId}')
//  .onCreate(async (snapshot, context) => {
//    const magasinId = context.params.magasinId;
//    const venteData = snapshot.data();
   
//    try {
//      // Mettre à jour les statistiques journalières du vendeur
//      if (venteData.idVendeur) {
//        await updateVendeurDailyStatistics(magasinId, venteData.idVendeur, venteData);
//      }
     
//      // Déclencher une mise à jour des statistiques du magasin
//      // En pratique, on pourrait le faire de manière plus fine en ne mettant à jour que les données nécessaires
//      // Pour une première implémentation, on se contente de mettre à jour le rapport complet
//      const now = new Date();
//      await generateMagasinReport(magasinId, 'last_30_days', 30, false);
     
//      return true;
//    } catch (error) {
//      console.error('Erreur lors du traitement de la nouvelle vente:', error);
//      return false;
//    }
//  });

// // Cloud Function déclenchée après un nouvel ajustement de stock
// exports.onNewStockAdjustment = functions.firestore
//  .document('magasins/{magasinId}/entrees_stock/{bonIexports.onNewStockAdjustment = functions.firestore
//  .document('magasins/{magasinId}/entrees_stock/{bonId}/traces_ajustements/historique')
//  .onWrite(async (change, context) => {
//    const magasinId = context.params.magasinId;
//    const bonId = context.params.bonId;
   
//    // Si le document a été supprimé, rien à faire
//    if (!change.after.exists) {
//      return null;
//    }
   
//    try {
//      // Récupérer les données après modification
//      const newData = change.after.data();
//      const oldData = change.before.exists ? change.before.data() : { ajustements: [] };
     
//      // Si les ajustements n'ont pas changé, rien à faire
//      if (JSON.stringify(newData.ajustements) === JSON.stringify(oldData.ajustements)) {
//        return null;
//      }
     
//      // Déclencher une mise à jour des statistiques d'ajustements du magasin
//      await generateMagasinReport(magasinId, 'last_30_days', 30, false);
     
//      return true;
//    } catch (error) {
//      console.error('Erreur lors du traitement du nouvel ajustement:', error);
//      return false;
//    }
//  });

// // Cloud Function déclenchée après un nouveau transfert
// exports.onNewTransfer = functions.firestore
//  .document('magasins/{magasinId}/transferts_realises/{transfertId}')
//  .onCreate(async (snapshot, context) => {
//    const magasinId = context.params.magasinId;
//    const transfertData = snapshot.data();
   
//    try {
//      // Récupérer l'ID du magasin de destination
//      const magasinDestinationId = transfertData.magasinDestinationId;
     
//      if (magasinDestinationId) {
//        // Mettre à jour les statistiques des deux magasins concernés
//        await Promise.all([
//          generateMagasinReport(magasinId, 'last_30_days', 30, false),
//          generateMagasinReport(magasinDestinationId, 'last_30_days', 30, false)
//        ]);
//      } else {
//        // Si pas de destination, mettre à jour uniquement le magasin source
//        await generateMagasinReport(magasinId, 'last_30_days', 30, false);
//      }
     
//      return true;
//    } catch (error) {
//      console.error('Erreur lors du traitement du nouveau transfert:', error);
//      return false;
//    }
//  });

// // Cloud Function déclenchée après réception d'un transfert
// exports.onTransferReceived = functions.firestore
//  .document('magasins/{magasinId}/transferts_recus/{transfertId}')
//  .onCreate(async (snapshot, context) => {
//    const magasinId = context.params.magasinId;
//    const transfertData = snapshot.data();
   
//    try {
//      // Récupérer l'ID du magasin source
//      const magasinSourceId = transfertData.magasinSourceId;
     
//      if (magasinSourceId) {
//        // Mettre à jour les statistiques des deux magasins concernés
//        await Promise.all([
//          generateMagasinReport(magasinId, 'last_30_days', 30, false),
//          generateMagasinReport(magasinSourceId, 'last_30_days', 30, false)
//        ]);
//      } else {
//        // Si pas de source, mettre à jour uniquement le magasin de destination
//        await generateMagasinReport(magasinId, 'last_30_days', 30, false);
//      }
     
//      return true;
//    } catch (error) {
//      console.error('Erreur lors du traitement du transfert reçu:', error);
//      return false;
//    }
//  });

// // Cloud Function déclenchée lors de la modification d'un produit (stock, prix, etc.)
// exports.onProductUpdate = functions.firestore
//  .document('magasins/{magasinId}/produits/{produitId}')
//  .onUpdate(async (change, context) => {
//    const magasinId = context.params.magasinId;
//    const produitId = context.params.produitId;
   
//    const beforeData = change.before.data();
//    const afterData = change.after.data();
   
//    // Vérifier si les données qui nous intéressent ont changé
//    const stockChanged = beforeData.qte !== afterData.qte;
//    const priceChanged = beforeData.prixAchat !== afterData.prixAchat || beforeData.prixVente !== afterData.prixVente;
   
//    if (!stockChanged && !priceChanged) {
//      return null; // Aucune donnée pertinente n'a changé
//    }
   
//    try {
//      // Si le stock a changé, mettre à jour les rapports de stock
//      if (stockChanged) {
//        await generateMagasinReport(magasinId, 'last_30_days', 30, false);
//      }
     
//      return true;
//    } catch (error) {
//      console.error('Erreur lors du traitement de la mise à jour du produit:', error);
//      return false;
//    }
//  });

// // Cloud Function pour générer un rapport à la demande (API publique)
// exports.generateCustomReport = functions.https.onCall(async (data, context) => {
//  // Vérifier l'authentification
//  if (!context.auth) {
//    throw new functions.https.HttpsError('unauthenticated', 'Vous devez être connecté pour exécuter cette fonction.');
//  }
 
//  // Récupérer les paramètres
//  const { magasinId, dateDebut, dateFin, type } = data;
 
//  // Vérifier les paramètres obligatoires
//  if (!type || (type === 'magasin' && !magasinId) || !dateDebut || !dateFin) {
//    throw new functions.https.HttpsError('invalid-argument', 'Paramètres incomplets.');
//  }
 
//  try {
//    const debutDate = new Date(dateDebut);
//    const finDate = new Date(dateFin);
   
//    // Vérifier que les dates sont valides
//    if (isNaN(debutDate) || isNaN(finDate)) {
//      throw new functions.https.HttpsError('invalid-argument', 'Dates invalides.');
//    }
   
//    // Limiter la période à 1 an maximum
//    if ((finDate - debutDate) > 365 * 24 * 60 * 60 * 1000) {
//      throw new functions.https.HttpsError('invalid-argument', 'La période ne peut pas dépasser 1 an.');
//    }
   
//    // Générer le rapport en fonction du type
//    let result;
//    if (type === 'magasin') {
//      // Vérifier si le magasin existe
//      const magasinDoc = await db.collection('magasins').doc(magasinId).get();
//      if (!magasinDoc.exists) {
//        throw new functions.https.HttpsError('not-found', 'Magasin non trouvé.');
//      }
     
//      // Générer le rapport pour le magasin
//      result = await generateMagasinReport(magasinId, 'custom', null, false, debutDate, finDate);
//    } else if (type === 'global') {
//      // Générer le rapport global
//      result = await generateGlobalReport('custom', null, false, debutDate, finDate);
//    } else {
//      throw new functions.https.HttpsError('invalid-argument', 'Type de rapport non reconnu.');
//    }
   
//    // Retourner uniquement les données (sans les métadonnées)
//    delete result.metadata;
//    return result;
//  } catch (error) {
//    console.error('Erreur lors de la génération du rapport personnalisé:', error);
//    throw new functions.https.HttpsError('internal', 'Erreur lors de la génération du rapport: ' + error.message);
//  }
// });

// // Cloud Function pour purger les anciens rapports
// exports.purgeOldReports = functions.pubsub.schedule('every 24 hours').onRun(async (context) => {
//  try {
//    const now = new Date();
//    const sixMonthsAgo = new Date(now.getFullYear(), now.getMonth() - 6, now.getDate());
   
//    // Récupérer tous les magasins
//    const magasinsSnapshot = await db.collection('magasins').get();
   
//    for (const magasinDoc of magasinsSnapshot.docs) {
//      const magasinId = magasinDoc.id;
     
//      // Récupérer tous les rapports personnalisés du magasin
//      const rapportsSnapshot = await db.collection('magasins')
//        .doc(magasinId)
//        .collection('rapports_precalcules')
//        .doc('custom')
//        .collection('archives')
//        .where('metadata.derniereMiseAJour', '<', admin.firestore.Timestamp.fromDate(sixMonthsAgo))
//        .get();
     
//      // Supprimer les anciens rapports
//      const batch = db.batch();
//      rapportsSnapshot.docs.forEach(doc => {
//        batch.delete(doc.ref);
//      });
     
//      if (rapportsSnapshot.size > 0) {
//        await batch.commit();
//        console.log(`${rapportsSnapshot.size} rapports supprimés pour le magasin ${magasinId}`);
//      }
//    }
   
//    // Faire de même pour les rapports globaux
//    const rapportsGlobauxSnapshot = await db.collection('entreprise')
//      .doc('rapports_precalcules')
//      .collection('global')
//      .doc('custom')
//      .collection('archives')
//      .where('metadata.derniereMiseAJour', '<', admin.firestore.Timestamp.fromDate(sixMonthsAgo))
//      .get();
   
//    if (rapportsGlobauxSnapshot.size > 0) {
//      const batch = db.batch();
//      rapportsGlobauxSnapshot.docs.forEach(doc => {
//        batch.delete(doc.ref);
//      });
//      await batch.commit();
//      console.log(`${rapportsGlobauxSnapshot.size} rapports globaux supprimés`);
//    }
   
//    return null;
//  } catch (error) {
//    console.error('Erreur lors de la purge des anciens rapports:', error);
//    return null;
//  }
// });

// // Fonction pour exécuter generatePrecalculatedReports manuellement via HTTP
// exports.triggerReportGeneration = functions.https.onRequest(async (req, res) => {
//  try {
//    // Vérifier la méthode HTTP
//    if (req.method !== 'POST') {
//      res.status(405).send('Méthode non autorisée');
//      return;
//    }
   
//    // Vérifier l'authentification (par exemple avec un token d'API)
//    const authHeader = req.headers.authorization;
//    if (!authHeader || !authHeader.startsWith('Bearer ')) {
//      res.status(401).send('Non autorisé');
//      return;
//    }
   
//    const token = authHeader.split('Bearer ')[1];
//    // Vérifier le token (exemple simplifié)
//    if (token !== functions.config().api?.token) {
//      res.status(403).send('Accès refusé');
//      return;
//    }
   
//    // Déclencher la génération des rapports
//    await generatePrecalculatedReports();
   
//    res.status(200).send({ success: true, message: 'Génération des rapports lancée avec succès' });
//  } catch (error) {
//    console.error('Erreur lors du déclenchement de la génération des rapports:', error);
//    res.status(500).send({ success: false, error: error.message });
//  }
// });