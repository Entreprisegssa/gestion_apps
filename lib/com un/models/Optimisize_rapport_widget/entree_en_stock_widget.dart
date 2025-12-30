import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class EntreesStockRecentesWidget extends StatelessWidget {
  final Map<String, dynamic> entreesData;

  const EntreesStockRecentesWidget({
    Key? key,
    required this.entreesData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Récupérer les entrées par jour pour afficher l'évolution
    final entreesParJour = entreesData['graphiques']?['entreesParJour'] ?? [];
    
    // Récupérer les top produits entrés
    final topProduits = entreesData['graphiques']?['topProduits'] ?? [];
    
    // Récupérer les fournisseurs
    final fournisseurs = entreesData['graphiques']?['fournisseurs'] ?? [];

    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Entrées en stock récentes',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF333333),
                  ),
                ),
                _buildViewMoreButton(context),
              ],
            ),
            const SizedBox(height: 16),
            
            // Afficher les totaux
            _buildTotauxSection(),
            
            const SizedBox(height: 16),
            
            // Graphique d'évolution des entrées
            if (entreesParJour.isNotEmpty) _buildEntreesEvolutionChart(entreesParJour),
            
            const SizedBox(height: 16),
            const Divider(),
            
            // Top produits entrés récemment
            _buildTopProduitsEntres(topProduits),
            
            const SizedBox(height: 16),
            
            // Top fournisseurs
            if (fournisseurs.isNotEmpty) _buildTopFournisseurs(fournisseurs),
          ],
        ),
      ),
    );
  }

  Widget _buildViewMoreButton(BuildContext context) {
    return TextButton.icon(
      onPressed: () {
        // Naviguer vers une vue détaillée des entrées en stock
        // À implémenter selon vos besoins
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Vue détaillée des entrées à implémenter')),
        );
      },
      icon: Icon(Icons.visibility, size: 18, color: Color(0xFF4B39EF)),
      label: Text(
        'Voir plus',
        style: TextStyle(
          color: Color(0xFF4B39EF),
          fontWeight: FontWeight.w600,
        ),
      ),
      style: TextButton.styleFrom(
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        minimumSize: Size(0, 0),
      ),
    );
  }

  Widget _buildTotauxSection() {
    final totaux = entreesData['totaux'] ?? {};
    final nombreBons = totaux['nombreBons'] ?? 0;
    final quantiteTotale = totaux['quantiteTotale'] ?? 0;
    final valeurTotale = totaux['valeurTotale'] ?? 0;
    
    // Formater la valeur monétaire
    final formatCurrency = NumberFormat.currency(
      locale: 'fr_FR',
      symbol: '',
      decimalDigits: 0,
    );

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceAround,
      children: [
        _buildStatCard('Bons d\'entrée', '$nombreBons', Icons.receipt_long),
        _buildStatCard('Quantité totale', quantiteTotale.toString(), Icons.inventory),
        _buildStatCard(
          'Valeur totale', 
          '${formatCurrency.format(valeurTotale)} F', 
          Icons.monetization_on
        ),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon) {
    return Expanded(
      child: Card(
        elevation: 1,
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              Icon(icon, color: Color(0xFF4B39EF), size: 28),
              const SizedBox(height: 8),
              Text(
                value,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF333333),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEntreesEvolutionChart(List<dynamic> entreesParJour) {
    // Simplifier les données pour affichage
    final List<_EntreeDonnee> donnees = [];

    for (var entree in entreesParJour) {
      try {
        final date = entree['date'] as String;
        final valeur = entree['valeur'] ?? 0;
        final quantite = entree['quantite'] ?? 0;
        donnees.add(_EntreeDonnee(date, valeur, quantite));
      } catch (e) {
        print('Erreur formatage entrée: $e');
      }
    }

    // Trier par date croissante pour l'affichage
    donnees.sort((a, b) => a.date.compareTo(b.date));

    // Limiter aux 10 dernières entrées pour lisibilité
    final donneesLimitees = donnees.length > 10 
        ? donnees.sublist(donnees.length - 10) 
        : donnees;

    return Container(
      height: 250,
      padding: EdgeInsets.all(8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Évolution des entrées en stock',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF333333),
            ),
          ),
          SizedBox(height: 12),
          Expanded(
            child: _buildBarChart(donneesLimitees),
          ),
        ],
      ),
    );
  }

  Widget _buildBarChart(List<_EntreeDonnee> donnees) {
    if (donnees.isEmpty) {
      return Center(
        child: Text(
          'Aucune donnée disponible',
          style: TextStyle(color: Colors.grey[600]),
        ),
      );
    }

    // Trouver la valeur max pour normaliser
    double maxValeur = 0;
    for (var donnee in donnees) {
      if (donnee.valeur > maxValeur) maxValeur = donnee.valeur;
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Axe Y
        Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              NumberFormat.compact().format(maxValeur),
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
            Text(
              NumberFormat.compact().format(maxValeur / 2),
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
            Text(
              '0',
              style: TextStyle(fontSize: 10, color: Colors.grey[600]),
            ),
          ],
        ),
        SizedBox(width: 8),
        // Graphique
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: donnees.map((donnee) {
              // Normaliser la hauteur
              final hauteur = maxValeur > 0 ? (donnee.valeur / maxValeur) * 180 : 0.0;
              
              return Tooltip(
                message: 'Date: ${_formatDate(donnee.date)}\nValeur: ${NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(donnee.valeur)} F\nQuantité: ${donnee.quantite.toInt()}',
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Container(
                      width: 15,
                      height: hauteur.clamp(2, 180),
                      decoration: BoxDecoration(
                        color: Color(0xFF4B39EF),
                        borderRadius: BorderRadius.vertical(top: Radius.circular(3)),
                      ),
                    ),
                    SizedBox(height: 4),
                    RotatedBox(
                      quarterTurns: 1,
                      child: Text(
                        _formatDateShort(donnee.date),
                        style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildTopProduitsEntres(List<dynamic> produits) {
    if (produits.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            'Aucune entrée en stock pour cette période',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Top produits entrés en stock',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 12),
        ListView.builder(
          shrinkWrap: true,
          physics: NeverScrollableScrollPhysics(),
          itemCount: produits.length > 5 ? 5 : produits.length,
          itemBuilder: (context, index) {
            final produit = produits[index];
            return ListTile(
              title: Text(
                produit['nom'] ?? 'Inconnu',
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                'Catégorie: ${produit['categorie'] ?? 'Non catégorisé'}',
                overflow: TextOverflow.ellipsis,
              ),
              trailing: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${produit['quantiteTotale'] ?? 0} unités',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Text(
                    '${NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0).format(produit['valeurTotale'] ?? 0)} F',
                    style: TextStyle(color: Colors.green),
                  ),
                ],
              ),
              leading: CircleAvatar(
                backgroundColor: Color(0xFF4B39EF).withOpacity(0.2),
                child: Icon(
                  Icons.inventory_2,
                  color: Color(0xFF4B39EF),
                ),
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _buildTopFournisseurs(List<dynamic> fournisseurs) {
    if (fournisseurs.isEmpty) {
      return SizedBox();
    }

    // Limiter à 3 fournisseurs pour l'affichage
    final topFournisseurs = fournisseurs.length > 3 
        ? fournisseurs.sublist(0, 3) 
        : fournisseurs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Top fournisseurs',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF333333),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: topFournisseurs.map((fournisseur) {
            final nom = fournisseur['nom'] ?? 'Inconnu';
            final valeur = fournisseur['valeurTotale'] ?? 0;
            final nombreBons = fournisseur['nombreBons'] ?? 0;
            
            return Expanded(
              child: Card(
                elevation: 1,
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      CircleAvatar(
                        backgroundColor: Color(0xFF4B39EF).withOpacity(0.2),
                        radius: 24,
                        child: Text(
                          nom.isNotEmpty ? nom[0].toUpperCase() : 'F',
                          style: TextStyle(
                            color: Color(0xFF4B39EF),
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        nom,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                        ),
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${NumberFormat.compact().format(valeur)} F',
                        style: TextStyle(
                          color: Colors.green,
                          fontWeight: FontWeight.w500,
                          fontSize: 12,
                        ),
                      ),
                      Text(
                        '$nombreBons bons',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  // Helpers pour formater les dates
  String _formatDate(String dateString) {
    try {
      final parts = dateString.split('-');
      if (parts.length == 3) {
        return '${parts[2]}/${parts[1]}/${parts[0]}';
      }
    } catch (_) {}
    return dateString;
  }

  String _formatDateShort(String dateString) {
    try {
      final parts = dateString.split('-');
      if (parts.length == 3) {
        return '${parts[2]}/${parts[1]}';
      }
    } catch (_) {}
    return dateString;
  }
}

// Classe auxiliaire pour les données d'entrée
class _EntreeDonnee {
  final String date;
  final double valeur;
  final double quantite;

  _EntreeDonnee(this.date, this.valeur, this.quantite);
}