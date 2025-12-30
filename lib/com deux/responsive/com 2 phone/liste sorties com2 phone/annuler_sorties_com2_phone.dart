import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_sorties.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class AnnulerSortiesCom2Phone {
  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    required SortieStockcom2 sortie,
    required String nomUtilisateur,
  }) {
    return showDialog<Map<String, dynamic>>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => _AnnulerSortiesCom2PhoneWidget(
        sortie: sortie,
        nomUtilisateur: nomUtilisateur,
      ),
    );
  }
}

class _AnnulerSortiesCom2PhoneWidget extends StatefulWidget {
  final SortieStockcom2 sortie;
  final String nomUtilisateur;

  const _AnnulerSortiesCom2PhoneWidget({
    required this.sortie,
    required this.nomUtilisateur,
  });

  @override
  State<_AnnulerSortiesCom2PhoneWidget> createState() => 
      _AnnulerSortiesCom2PhoneWidgetState();
}

class _AnnulerSortiesCom2PhoneWidgetState 
    extends State<_AnnulerSortiesCom2PhoneWidget> {
  
  final TextEditingController _motifController = TextEditingController();
  final FocusNode _motifFocusNode = FocusNode();
  String _errorMessage = '';
  bool _isValid = false;

  @override
  void initState() {
    super.initState();
    _motifController.addListener(_validateInput);
  }

  @override
  void dispose() {
    _motifController.dispose();
    _motifFocusNode.dispose();
    super.dispose();
  }

  void _validateInput() {
    final text = _motifController.text.trim();
    setState(() {
      if (text.isEmpty) {
        _errorMessage = 'Le motif est obligatoire';
        _isValid = false;
      } else if (text.length < 10) {
        _errorMessage = 'Minimum 10 caractères';
        _isValid = false;
      } else {  
        _errorMessage = '';
        _isValid = true;
      }
    });
  }

  void _confirmerAnnulation() {
    if (!_isValid) {
      _motifFocusNode.requestFocus();
      return;
    }

    Navigator.of(context).pop({
      'confirmed': true,
      'motifAnnulation': _motifController.text.trim(),
      'annulePar': widget.nomUtilisateur,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(16),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.8,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // En-tête compact
            _buildMobileHeader(),
            
            // Contenu principal
            Flexible(
              child: SingleChildScrollView(
                child: _buildMobileContent(),
              ),
            ),
            
            // Boutons d'action
            _buildMobileActions(),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.red, Colors.red.withOpacity(0.8)],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Column(
        children: [
          // Icône
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.cancel_outlined,
              size: 30,
              color: Colors.white,
            ),
          ),
          
          const SizedBox(height: 12),
          
          // Titre
          const Text(
            'ANNULER LA SORTIE',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 4),
          
          // Sous-titre
          const Text(
            'Les quantités seront restaurées',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileContent() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Informations de la sortie - Compact
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: AppColors.orange.withOpacity(0.3),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Code et date
                Row(
                  children: [
                    Icon(
                      Icons.outbox_outlined,
                      color: AppColors.orange,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.sortie.codeSortie,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppColors.orange,
                            ),
                          ),
                          Text(
                            DateFormat('dd/MM/yyyy HH:mm')
                                .format(widget.sortie.dateSortie.toDate()),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey[600],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Magasin (au lieu d'entreprise pour Com2)
                Text(
                  'Magasin: ${widget.sortie.nomMagasin}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                
                if (widget.sortie.destinataire != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Contact: ${widget.sortie.destinataire}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
                
                // Numéro de commande si disponible
                if (widget.sortie.numeroCommande != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'N° Commande: ${widget.sortie.numeroCommande}',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Statistiques compactes
          Row(
            children: [
              // Produits
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.blue.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.inventory_2_outlined, color: Colors.blue, size: 20),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.sortie.nombreProduits}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      Text(
                        'Types',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.blue.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(width: 12),
              
              // Quantité
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: Colors.green.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(Icons.straighten, color: Colors.green, size: 20),
                      const SizedBox(height: 4),
                      Text(
                        '${widget.sortie.quantiteTotale}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      Text(
                        'Items',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.green.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Champ motif - Simplifié
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Motif d\'annulation *',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _errorMessage.isNotEmpty 
                        ? Colors.red 
                        : Colors.grey.shade300,
                    width: _errorMessage.isNotEmpty ? 2 : 1,
                  ),
                ),
                child: TextField(
                  controller: _motifController,
                  focusNode: _motifFocusNode,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: 'Pourquoi annuler cette sortie?\n\nEx: Erreur de saisie, commande annulée...',
                    hintStyle: TextStyle(
                      color: Colors.grey[500],
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(12),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Icon(
                        Icons.edit_note,
                        color: Colors.grey[600],
                        size: 20,
                      ),
                    ),
                  ),
                  style: const TextStyle(fontSize: 13),
                ),
              ),
              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(Icons.error_outline, color: Colors.red, size: 14),
                    const SizedBox(width: 4),
                    Text(
                      _errorMessage,
                      style: const TextStyle(color: Colors.red, fontSize: 11),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Minimum 10 caractères requis',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Avertissement compact
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.red.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.red.withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.warning_amber_outlined, color: Colors.red, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Les quantités seront restaurées en stock. Action irréversible.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.red.withOpacity(0.8),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(color: Colors.grey.shade200),
        ),
      ),
      child: Column(
        children: [
          // Bouton Confirmer
          SizedBox(
            width: double.infinity,
            height: 45,
            child: ElevatedButton.icon(
              onPressed: _isValid ? _confirmerAnnulation : null,
              icon: const Icon(Icons.cancel_outlined, size: 18),
              label: const Text(
                'CONFIRMER L\'ANNULATION',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isValid ? Colors.red : Colors.grey[400],
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: _isValid ? 2 : 0,
              ),
            ),
          ),
          
          const SizedBox(height: 8),
          
          // Bouton Annuler
          SizedBox(
            width: double.infinity,
            height: 40,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).pop(),
              icon: const Icon(Icons.close, size: 16),
              label: const Text(
                'ANNULER',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              style: TextButton.styleFrom(
                foregroundColor: Colors.grey[600],
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                  side: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}