import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

// ==================== WIDGET SÉLECTION D'ICÔNES YEDIE ====================
class SelectionIconeYedie extends StatefulWidget {
  final IconData iconeSelectionnee;
  final Function(IconData) onIconeSelectionnee;
  final List<Map<String, dynamic>> iconesDisponibles;
  final Color? couleurPrimaire;
  final Color? couleurFond;
  final String? titre;
  final bool afficherTitre;
  final double tailleIcone;
  final bool modeCompact;

  const SelectionIconeYedie({
    Key? key,
    required this.iconeSelectionnee,
    required this.onIconeSelectionnee,
    required this.iconesDisponibles,
    this.couleurPrimaire,
    this.couleurFond,
    this.titre,
    this.afficherTitre = true,
    this.tailleIcone = 32.0,
    this.modeCompact = false,
  }) : super(key: key);

  @override
  State<SelectionIconeYedie> createState() => _SelectionIconeYedieState();
}

class _SelectionIconeYedieState extends State<SelectionIconeYedie>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 200),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _ouvrirSelectorIcones() {
    _animationController.forward().then((_) {
      _animationController.reverse();
    });

    showDialog(
      context: context,
      builder: (context) => _DialogueSelectionIcones(
        iconeSelectionnee: widget.iconeSelectionnee,
        iconesDisponibles: widget.iconesDisponibles,
        onIconeSelectionnee: widget.onIconeSelectionnee,
        couleurPrimaire: widget.couleurPrimaire ?? AppColors.vert,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final couleurPrimaire = widget.couleurPrimaire ?? AppColors.vert;
    final couleurFond = widget.couleurFond ?? Colors.white;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Titre si affiché
        if (widget.afficherTitre) ...[
          Padding(
            padding: const EdgeInsets.only(bottom: 12, left: 4),
            child: Text(
              widget.titre ?? 'SÉLECTIONNER UNE ICÔNE',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ],

        // Zone de sélection
        AnimatedBuilder(
          animation: _scaleAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _scaleAnimation.value,
              child: GestureDetector(
                onTap: _ouvrirSelectorIcones,
                child: Container(
                  height: widget.modeCompact ? 60 : 80,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: couleurFond,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: couleurPrimaire.withOpacity(0.3),
                      width: 2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: couleurPrimaire.withOpacity(0.1),
                        blurRadius: 8,
                        spreadRadius: 1,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      // Conteneur icône sélectionnée
                      Container(
                        margin: const EdgeInsets.all(12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              couleurPrimaire.withOpacity(0.15),
                              couleurPrimaire.withOpacity(0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: couleurPrimaire.withOpacity(0.2),
                          ),
                        ),
                        child: Icon(
                          widget.iconeSelectionnee,
                          color: couleurPrimaire,
                          size: widget.tailleIcone,
                        ),
                      ),

                      // Texte d'instruction
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Icône sélectionnée',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: Colors.black87,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Tapez pour changer',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey.shade600,
                                fontStyle: FontStyle.italic,
                              ),
                            ),
                          ],
                        ),
                      ),

                      // Flèche
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Icon(
                          Icons.keyboard_arrow_right_rounded,
                          color: couleurPrimaire,
                          size: 28,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ],
    );
  }
}

// ==================== DIALOGUE DE SÉLECTION D'ICÔNES ====================
class _DialogueSelectionIcones extends StatefulWidget {
  final IconData iconeSelectionnee;
  final List<Map<String, dynamic>> iconesDisponibles;
  final Function(IconData) onIconeSelectionnee;
  final Color couleurPrimaire;

  const _DialogueSelectionIcones({
    required this.iconeSelectionnee,
    required this.iconesDisponibles,
    required this.onIconeSelectionnee,
    required this.couleurPrimaire,
  });

  @override
  State<_DialogueSelectionIcones> createState() =>
      _DialogueSelectionIconesState();
}

class _DialogueSelectionIconesState extends State<_DialogueSelectionIcones> {
  final TextEditingController _rechercheController = TextEditingController();
  String _rechercheQuery = '';
  String _categorieSelectionnee = 'Toutes';
  late List<String> _categories;

  @override
  void initState() {
    super.initState();
    // Extraire les catégories uniques
    _categories = ['Toutes'];
    final Set<String> categoriesSet = {};
    for (final icone in widget.iconesDisponibles) {
      if (icone['categorie'] != null) {
        categoriesSet.add(icone['categorie']);
      }
    }
    _categories.addAll(categoriesSet.toList()..sort());
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  List<Map<String, dynamic>> _getIconesFiltrees() {
    return widget.iconesDisponibles.where((icone) {
      // Filtre par catégorie
      bool matchCategorie = _categorieSelectionnee == 'Toutes' ||
          icone['categorie'] == _categorieSelectionnee;

      // Filtre par recherche
      bool matchRecherche = _rechercheQuery.isEmpty ||
          (icone['nom'] as String)
              .toLowerCase()
              .contains(_rechercheQuery.toLowerCase());

      return matchCategorie && matchRecherche;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final iconesFiltrees = _getIconesFiltrees();
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 768;
    final isDesktop = screenWidth > 1024;

    // Adapter le nombre de colonnes selon la taille d'écran
    int crossAxisCount;
    if (isDesktop) {
      crossAxisCount = 8;
    } else if (isTablet) {
      crossAxisCount = 6;
    } else {
      crossAxisCount = 4;
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 200 : (isTablet ? 100 : 20),
        vertical: isDesktop ? 100 : (isTablet ? 80 : 60),
      ),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.2),
              blurRadius: 20,
              spreadRadius: 5,
            ),
          ],
        ),
        child: Column(
          children: [
            // En-tête avec titre et fermeture
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    widget.couleurPrimaire,
                    widget.couleurPrimaire.withOpacity(0.8),
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(20),
                  topRight: Radius.circular(20),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.palette_outlined,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Text(
                      'CHOISIR UNE ICÔNE',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(
                      Icons.close_rounded,
                      color: Colors.white,
                      size: 28,
                    ),
                  ),
                ],
              ),
            ),

            // Barre de recherche et filtres
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Column(
                children: [
                  // Champ de recherche
                  TextField(
                    controller: _rechercheController,
                    onChanged: (value) {
                      setState(() {
                        _rechercheQuery = value;
                      });
                    },
                    decoration: InputDecoration(
                      hintText: 'Rechercher une icône...',
                      prefixIcon: Icon(
                        Icons.search,
                        color: widget.couleurPrimaire,
                      ),
                      suffixIcon: _rechercheQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _rechercheController.clear();
                                setState(() {
                                  _rechercheQuery = '';
                                });
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide:
                            BorderSide(color: widget.couleurPrimaire, width: 2),
                      ),
                      filled: true,
                      fillColor: Colors.white,
                    ),
                  ),

                  const SizedBox(height: 12),

                  // Filtres par catégorie
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _categories.map((categorie) {
                      final isSelected = _categorieSelectionnee == categorie;
                      return FilterChip(
                        label: Text(categorie),
                        selected: isSelected,
                        onSelected: (selected) {
                          setState(() {
                            _categorieSelectionnee = categorie;
                          });
                        },
                        selectedColor: widget.couleurPrimaire.withOpacity(0.2),
                        checkmarkColor: widget.couleurPrimaire,
                        labelStyle: TextStyle(
                          color: isSelected
                              ? widget.couleurPrimaire
                              : Colors.grey.shade700,
                          fontWeight:
                              isSelected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),

            // Grille d'icônes
            Expanded(
              child: iconesFiltrees.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.search_off,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Aucune icône trouvée',
                            style: TextStyle(
                              fontSize: 18,
                              color: Colors.grey.shade600,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Essayez d\'autres termes de recherche',
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade500,
                            ),
                          ),
                        ],
                      ),
                    )
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: crossAxisCount,
                        childAspectRatio: 1,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: iconesFiltrees.length,
                      itemBuilder: (context, index) {
                        final iconeData = iconesFiltrees[index];
                        final IconData icone = iconeData['icone'];
                        final bool isSelected =
                            icone == widget.iconeSelectionnee;

                        return GestureDetector(
                          onTap: () {
                            widget.onIconeSelectionnee(icone);
                            Navigator.pop(context);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? widget.couleurPrimaire.withOpacity(0.15)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: isSelected
                                    ? widget.couleurPrimaire
                                    : Colors.grey.shade300,
                                width: isSelected ? 2 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: widget.couleurPrimaire
                                            .withOpacity(0.3),
                                        blurRadius: 8,
                                        spreadRadius: 1,
                                      ),
                                    ]
                                  : [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.05),
                                        blurRadius: 4,
                                        offset: const Offset(0, 2),
                                      ),
                                    ],
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  icone,
                                  size: isDesktop ? 32 : (isTablet ? 28 : 24),
                                  color: isSelected
                                      ? widget.couleurPrimaire
                                      : Colors.grey.shade700,
                                ),
                                if (isDesktop || isTablet) ...[
                                  const SizedBox(height: 4),
                                  Text(
                                    iconeData['nom'] ?? '',
                                    style: TextStyle(
                                      fontSize: 10,
                                      color: isSelected
                                          ? widget.couleurPrimaire
                                          : Colors.grey.shade600,
                                      fontWeight: isSelected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                    ),
                                    textAlign: TextAlign.center,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),

            // Footer avec informations
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(20),
                  bottomRight: Radius.circular(20),
                ),
                border: Border(
                  top: BorderSide(color: Colors.grey.shade200),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 16,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '${iconesFiltrees.length} icône(s) disponible(s)',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const Spacer(),
                  if (widget.iconeSelectionnee != Icons.help_outline)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: widget.couleurPrimaire.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            widget.iconeSelectionnee,
                            size: 14,
                            color: widget.couleurPrimaire,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            'Sélectionnée',
                            style: TextStyle(
                              fontSize: 11,
                              color: widget.couleurPrimaire,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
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

// ==================== WIDGET AFFICHAGE CATÉGORIE YEDIE ====================
class AffichageCategorieYedie extends StatelessWidget {
  final String titre;
  final String? sousTitre;
  final IconData icone;
  final Color? couleurPrimaire;
  final Color? couleurFond;
  final Color? couleurTexte;
  final VoidCallback? onTap;
  final Function(String)? onMenuTap;
  final bool showMenu;
  final bool isActif;
  final int? nombreElements;
  final double? largeur;
  final double? hauteur;
  final bool modeCompact;
  final String? badge;
  final Color? couleurBadge;

  const AffichageCategorieYedie({
    Key? key,
    required this.titre,
    this.sousTitre,
    required this.icone,
    this.couleurPrimaire,
    this.couleurFond,
    this.couleurTexte,
    this.onTap,
    this.onMenuTap,
    this.showMenu = true,
    this.isActif = true,
    this.nombreElements,
    this.largeur,
    this.hauteur,
    this.modeCompact = false,
    this.badge,
    this.couleurBadge,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final couleurPrimaire = this.couleurPrimaire ?? AppColors.vert;
    final couleurFond = this.couleurFond ?? Colors.white;
    final couleurTexte = this.couleurTexte ?? Colors.black87;
    final screenWidth = MediaQuery.of(context).size.width;

    // Adapter les tailles selon l'écran
    final bool isTablet = screenWidth > 768;
    final bool isDesktop = screenWidth > 1024;

    final double tailleIcone =
        modeCompact ? 24 : (isDesktop ? 40 : (isTablet ? 36 : 32));
    final double hauteurEffective = hauteur ??
        (modeCompact ? 80 : (isDesktop ? 140 : (isTablet ? 120 : 110)));
    final double largeurEffective =
        largeur ?? (isDesktop ? 180 : (isTablet ? 160 : 140));

    return GestureDetector(
      onTap: isActif ? onTap : null,
      child: Container(
        width: largeurEffective,
        height: hauteurEffective,
        decoration: BoxDecoration(
          color: couleurFond,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isActif
                ? couleurPrimaire.withOpacity(0.2)
                : Colors.grey.shade300,
            width: 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isActif
                  ? couleurPrimaire.withOpacity(0.1)
                  : Colors.black.withOpacity(0.06),
              blurRadius: 12,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // Motifs décoratifs
            if (!modeCompact) ...[
              Positioned(
                top: -15,
                right: -15,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: couleurPrimaire.withOpacity(0.05),
                  ),
                ),
              ),
              Positioned(
                bottom: -10,
                left: -10,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: couleurPrimaire.withOpacity(0.03),
                  ),
                ),
              ),
            ],

            // Overlay d'inactivité
            if (!isActif)
              Container(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.4),
                  borderRadius: BorderRadius.circular(16),
                ),
              ),

            // Contenu principal
            Padding(
              padding: EdgeInsets.all(modeCompact ? 12 : 16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Header avec menu et badge
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Badge de statut ou personnalisé
                      if (!isActif)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.red.shade600,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'INACTIF',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: couleurBadge ?? couleurPrimaire,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            badge!,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      else
                        const SizedBox.shrink(),

                      // Menu contextuel
                      if (showMenu)
                        PopupMenuButton<String>(
                          icon: Container(
                            width: 24,
                            height: 24,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.9),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 4,
                                  offset: const Offset(0, 2),
                                ),
                              ],
                            ),
                            child: Icon(
                              Icons.more_vert_rounded,
                              size: 16,
                              color: couleurPrimaire,
                            ),
                          ),
                          onSelected: onMenuTap,
                          itemBuilder: (context) => [
                            PopupMenuItem(
                              value: 'edit',
                              child: Row(
                                children: [
                                  Icon(Icons.edit_outlined,
                                      size: 16, color: couleurPrimaire),
                                  const SizedBox(width: 8),
                                  const Text('Modifier'),
                                ],
                              ),
                            ),
                            PopupMenuItem(
                              value: 'toggle_status',
                              child: Row(
                                children: [
                                  Icon(
                                    isActif
                                        ? Icons.visibility_off_outlined
                                        : Icons.visibility_outlined,
                                    size: 16,
                                    color:
                                        isActif ? Colors.orange : Colors.green,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(isActif ? 'Désactiver' : 'Activer'),
                                ],
                              ),
                            ),
                          ],
                        ),
                    ],
                  ),

                  // Centre avec icône et titre
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Conteneur icône
                        Container(
                          padding: EdgeInsets.all(modeCompact ? 8 : 12),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                couleurPrimaire.withOpacity(0.15),
                                couleurPrimaire.withOpacity(0.1),
                              ],
                            ),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: couleurPrimaire.withOpacity(0.2),
                            ),
                          ),
                          child: Icon(
                            icone,
                            size: tailleIcone,
                            color: couleurPrimaire,
                          ),
                        ),

                        SizedBox(height: modeCompact ? 6 : 10),

                        // Titre
                        Text(
                          titre.toUpperCase(),
                          style: TextStyle(
                            fontSize: modeCompact ? 12 : (isDesktop ? 14 : 13),
                            fontWeight: FontWeight.w700,
                            color: couleurTexte,
                            letterSpacing: 0.5,
                            height: 1.2,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),

                        // Sous-titre si présent
                        if (sousTitre != null && !modeCompact) ...[
                          const SizedBox(height: 4),
                          Text(
                            sousTitre!,
                            style: TextStyle(
                              fontSize: 11,
                              color: couleurTexte.withOpacity(0.7),
                              fontWeight: FontWeight.w400,
                            ),
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ],
                    ),
                  ),

                  // Footer avec nombre d'éléments
                  if (nombreElements != null && nombreElements! > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: couleurPrimaire.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: couleurPrimaire.withOpacity(0.2),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.inventory_2_outlined,
                            size: 12,
                            color: couleurPrimaire,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            '$nombreElements',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: couleurPrimaire,
                            ),
                          ),
                        ],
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

// ==================== WIDGET RESPONSIVE GRID YEDIE ====================
class GridResponsiveYedie extends StatelessWidget {
  final List<Widget> children;
  final double? espacement;
  final double? aspectRatio;
  final EdgeInsetsGeometry? padding;

  const GridResponsiveYedie({
    Key? key,
    required this.children,
    this.espacement = 12.0,
    this.aspectRatio = 1.2,
    this.padding = const EdgeInsets.all(16),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    // Déterminer le nombre de colonnes selon la taille d'écran
    int crossAxisCount;
    if (screenWidth > 1200) {
      crossAxisCount = 5; // Desktop large
    } else if (screenWidth > 900) {
      crossAxisCount = 4; // Desktop
    } else if (screenWidth > 600) {
      crossAxisCount = 3; // Tablet
    } else {
      crossAxisCount = 1; // Mobile
    }

    return Padding(
      padding: padding!,
      child: GridView.count(
        crossAxisCount: crossAxisCount,
        childAspectRatio: aspectRatio!,
        crossAxisSpacing: espacement!,
        mainAxisSpacing: espacement!,
        children: children,
      ),
    );
  }
}

// ==================== WIDGET LISTE RESPONSIVE YEDIE ====================
class ListeResponsiveYedie extends StatelessWidget {
  final List<Widget> children;
  final bool modeGrille;
  final VoidCallback? onToggleMode;
  final String? titre;
  final int? nombreTotal;
  final Widget? boutonAction;
  final EdgeInsetsGeometry? padding;

  const ListeResponsiveYedie({
    Key? key,
    required this.children,
    this.modeGrille = true,
    this.onToggleMode,
    this.titre,
    this.nombreTotal,
    this.boutonAction,
    this.padding = const EdgeInsets.all(16),
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth > 1024;
    final isTablet = screenWidth > 768;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête avec titre et contrôles
        if (titre != null || onToggleMode != null || boutonAction != null)
          Container(
            padding: EdgeInsets.symmetric(
              horizontal: padding!.horizontal / 2,
              vertical: 12,
            ),
            child: Row(
              children: [
                // Titre et compteur
                if (titre != null) ...[
                  Text(
                    titre!.toUpperCase(),
                    style: TextStyle(
                      fontSize: isDesktop ? 18 : (isTablet ? 16 : 14),
                      fontWeight: FontWeight.bold,
                      color: AppColors.gris,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(width: 12),
                  if (nombreTotal != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.vert.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        '$nombreTotal élément${nombreTotal! > 1 ? 's' : ''}',
                        style: const TextStyle(
                          color: AppColors.vert,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ),
                ],

                const Spacer(),

                // Toggle mode vue (desktop/tablet seulement)
                if (onToggleMode != null && (isDesktop || isTablet)) ...[
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          onPressed: modeGrille ? null : onToggleMode,
                          icon: Icon(
                            Icons.grid_view_rounded,
                            color: modeGrille
                                ? AppColors.vert
                                : Colors.grey.shade600,
                          ),
                          tooltip: 'Vue grille',
                        ),
                        IconButton(
                          onPressed: modeGrille ? onToggleMode : null,
                          icon: Icon(
                            Icons.view_list_rounded,
                            color: !modeGrille
                                ? AppColors.vert
                                : Colors.grey.shade600,
                          ),
                          tooltip: 'Vue liste',
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],

                // Bouton d'action
                if (boutonAction != null) boutonAction!,
              ],
            ),
          ),

        // Contenu
        Expanded(
          child: children.isEmpty
              ? _buildEmptyState(context)
              : modeGrille
                  ? GridResponsiveYedie(
                      padding: padding,
                      children: children,
                    )
                  : ListView.separated(
                      padding: padding,
                      itemCount: children.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 12),
                      itemBuilder: (context, index) => children[index],
                    ),
        ),
      ],
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: AppColors.gris.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.inventory_2_outlined,
              size: 64,
              color: AppColors.gris.withOpacity(0.5),
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'Aucun élément disponible',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: AppColors.gris.withOpacity(0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez des éléments pour les voir apparaître ici',
            style: TextStyle(
              fontSize: 14,
              color: AppColors.gris.withOpacity(0.5),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
