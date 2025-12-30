import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class KPIWidget extends StatelessWidget {
  final Map<String, dynamic> kpiData;

  const KPIWidget({
    Key? key,
    required this.kpiData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Déterminer si on est sur un téléphone (écran < 600px)
    final bool isPhone = MediaQuery.of(context).size.width < 600;
    
    // Initialiser les formatters
    final formatCurrency = NumberFormat.currency(locale: 'fr_FR', symbol: '', decimalDigits: 0);
    
    // Extraire les données en toute sécurité
    final chiffreAffaires = _extractNestedValue(kpiData, 'chiffreAffaires');
    final nombreVentes = _extractNestedValue(kpiData, 'nombreVentes');
    final panierMoyen = _extractNestedValue(kpiData, 'panierMoyen');
    final valorisationStock = _extractNestedValue(kpiData, 'valorisationStock');
    
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: isPhone 
        ? _buildPhoneLayout(chiffreAffaires, nombreVentes, panierMoyen, valorisationStock, formatCurrency)
        : _buildTabletLayout(chiffreAffaires, nombreVentes, panierMoyen, valorisationStock, formatCurrency),
    );
  }
  
  // Extraction sécurisée des valeurs imbriquées
  Map<String, dynamic> _extractNestedValue(Map<String, dynamic> data, String key) {
    final result = {
      'valeur': 0,
      'tendance': '0%',
      'tendancePositive': false,
      'pourcentageCritique': '0%'
    };
    
    if (data.containsKey(key)) {
      final value = data[key];
      if (value is Map) {
        if (value.containsKey('valeur')) {
          result['valeur'] = value['valeur'] ?? 0;
        }
        if (value.containsKey('tendance')) {
          result['tendance'] = value['tendance'] ?? '0%';
        }
        if (value.containsKey('tendancePositive')) {
          result['tendancePositive'] = value['tendancePositive'] ?? false;
        }
        if (value.containsKey('pourcentageCritique')) {
          result['pourcentageCritique'] = value['pourcentageCritique'] ?? '0%';
        }
      }
    }
    
    return result;
  }
  
  // Layout pour téléphone - disposition 2x2
  Widget _buildPhoneLayout(
    Map<String, dynamic> ca, 
    Map<String, dynamic> ventes, 
    Map<String, dynamic> panier, 
    Map<String, dynamic> stock,
    NumberFormat formatCurrency
  ) {
    return Column(
      children: [
        // Première ligne: CA et Ventes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _buildKpiItem(
                iconData: Icons.attach_money,
                iconColor: Colors.orange,
                label: 'CA',
                value: _formatValue(ca['valeur']),
                evolution: ca['tendance'] ?? '0%',
                isPositive: ca['tendancePositive'] ?? false,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildKpiItem(
                iconData: Icons.shopping_cart_outlined,
                iconColor: Colors.green,
                label: 'Ventes',
                value: _formatNumberValue(ventes['valeur']),
                evolution: ventes['tendance'] ?? '0%',
                isPositive: ventes['tendancePositive'] ?? false,
              ),
            ),
          ],
        ),
        
        const SizedBox(height: 12), // Espacement entre les rangées
        
        // Seconde ligne: Panier et Stock
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: _buildKpiItem(
                iconData: Icons.shopping_bag_outlined,
                iconColor: Colors.amber,
                label: 'Panier',
                value: _formatValue(panier['valeur']),
                evolution: panier['tendance'] ?? '0%',
                isPositive: panier['tendancePositive'] ?? false,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _buildKpiItem(
                iconData: Icons.inventory_2_outlined,
                iconColor: Colors.red,
                label: 'Stock',
                value: _formatStockValue(stock['valeur']),
                evolution: stock['pourcentageCritique'] ?? '0%',
                isPositive: true,
                showColoredEvolution: false,
              ),
            ),
          ],
        ),
      ],
    );
  }
  
  // Layout pour tablette/desktop - tout sur une ligne
  Widget _buildTabletLayout(
    Map<String, dynamic> ca, 
    Map<String, dynamic> ventes, 
    Map<String, dynamic> panier, 
    Map<String, dynamic> stock,
    NumberFormat formatCurrency
  ) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        // CA - Chiffre d'Affaires
        Expanded(
          child: _buildKpiItem(
            iconData: Icons.attach_money,
            iconColor: Colors.orange,
            label: 'CA',
            value: _formatValue(ca['valeur'])+' CFA',
            evolution: ca['tendance'] ?? '0%',
            isPositive: ca['tendancePositive'] ?? false,
          ),
        ),
        
        // Ventes
        Expanded(
          child: _buildKpiItem(
            iconData: Icons.shopping_cart_outlined,
            iconColor: Colors.green,
            label: 'Ventes',
            value: _formatNumberValue(ventes['valeur']),
            evolution: ventes['tendance'] ?? '0%',
            isPositive: ventes['tendancePositive'] ?? false,
          ),
        ),
        
        // Panier moyen
        Expanded(
          child: _buildKpiItem(
            iconData: Icons.shopping_bag_outlined,
            iconColor: Colors.amber,
            label: 'Panier',
            value: _formatValue(panier['valeur'])+' CFA',
            evolution: panier['tendance'] ?? '0%',
            isPositive: panier['tendancePositive'] ?? false,
          ),
        ),
        
        // Stock
        Expanded(
          child: _buildKpiItem(
            iconData: Icons.inventory_2_outlined,
            iconColor: Colors.red,
            label: 'Stock',
            value: _formatStockValue(stock['valeur']),
            evolution: stock['pourcentageCritique'] ?? '0%',
            isPositive: true,
            showColoredEvolution: false,
          ),
        ),
      ],
    );
  }

  // Formatage des valeurs monétaires
  String _formatValue(dynamic value) {
    if (value == null) return '0';
    
    try {
      if (value is String) {
        value = double.tryParse(value) ?? 0;
      }
      
      if (value is num) {
        if (value == 0) return '0';
        // Formatter pour les grands nombres
        return NumberFormat('#,###', 'fr_FR').format(value.toInt());
      }
      
      return '0';
    } catch (e) {
      return '0';
    }
  }
  
  // Formatage nombre simple
  String _formatNumberValue(dynamic value) {
    if (value == null) return '0';
    
    try {
      if (value is String) {
        value = double.tryParse(value) ?? 0;
      }
      
      if (value is num) {
        return value.toInt().toString();
      }
      
      return '0';
    } catch (e) {
      return '0';
    }
  }
  
  // Formatage de la valeur de stock (avec "art.")
  String _formatStockValue(dynamic value) {
    if (value == null) return '0 CFA.';
    
    try {
      if (value is String) {
        value = double.tryParse(value) ?? 0;
      }
      
      if (value is num) {
        if (value == 0) return '0 CFA';
        final formatted = NumberFormat('#,###', 'fr_FR').format(value.toInt());
        return '$formatted CFA.';
      }
      
      return '0 CFA';
    } catch (e) {
      return '0 CFA';
    }
  }

  Widget _buildKpiItem({
    required IconData iconData,
    required Color iconColor,
    required String label,
    required String value,
    required String evolution,
    required bool isPositive,
    bool showColoredEvolution = true,
  }) {
    // Couleur pour l'évolution
    Color evolutionColor = Colors.grey;
    if (showColoredEvolution) {
      evolutionColor = isPositive ? Colors.green : Colors.red;
    }
    
    // Nettoyage de l'évolution
    String cleanEvolution = evolution;
    if (!evolution.endsWith('%')) {
      cleanEvolution = '$evolution%';
    }
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Icône et libellé
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              iconData,
              color: iconColor,
              size: 16,
            ),
            const SizedBox(width: 4),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey,
              ),
            ),
          ],
        ),
        
        // Valeur
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        
        // Évolution
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isPositive && showColoredEvolution)
              Icon(
                Icons.arrow_upward,
                color: evolutionColor,
                size: 10,
              )
            else if (!isPositive && showColoredEvolution)
              Icon(
                Icons.arrow_downward,
                color: evolutionColor,
                size: 10,
              ),
            Text(
              isPositive && showColoredEvolution ? '+$cleanEvolution' : cleanEvolution,
              style: TextStyle(
                fontSize: 12,
                color: evolutionColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}