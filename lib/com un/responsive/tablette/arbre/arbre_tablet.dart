import 'package:flutter/material.dart';
import 'package:graphview/GraphView.dart' as gv;
import 'dart:math' as math;

import 'package:gestion_apps/com%20un/firebasedata/arbre_service.dart';

class ArbreTablet extends StatefulWidget {
  const ArbreTablet({super.key});

  @override
  State<ArbreTablet> createState() => _ArbreTabletState();
}

class _ArbreTabletState extends State<ArbreTablet>
    with TickerProviderStateMixin {
  // Service
  final MagasinArbreService _arbreService = MagasinArbreService();

  // État
  bool _isLoading = true;
  String? _selectedVille;
  List<String> _villes = [];
  Map<String, List<MagasinNode>> _hierarchie = {};

  // Contrôleur graphview

  final gv.Graph graph = gv.Graph()..isTree = true;
  gv.BuchheimWalkerConfiguration builder = gv.BuchheimWalkerConfiguration();

  // Animation
  late AnimationController _animController;

  // Contrôleur de zoom/pan manuel (pour les boutons)
  double _currentScale = 1.0;
  final double _minScale = 0.2;
  final double _maxScale = 3.0; // Augmenté pour tablette
  final TransformationController _transformationController =
      TransformationController();

  // Couleurs par type de magasin
  final Map<String, Color> _typeColors = {
    'principal': Colors.orange,
    'général': Colors.green,
    'secondaire': Colors.blue,
    'sous magasin': Colors.purple,
    'inactif': Colors.grey,
  };

  // Panel expanded
  bool _isPanelExpanded = false;

  @override
  void initState() {
    super.initState();

    // Initialiser l'animation
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    // Configuration de l'algorithme de positionnement de l'arbre
    // Espacement plus grand pour tablette
    builder
      ..siblingSeparation = (150) // Augmenté pour tablette
      ..levelSeparation = (80) // Augmenté pour tablette
      ..subtreeSeparation = (150) // Augmenté pour tablette
      ..orientation = gv.BuchheimWalkerConfiguration.ORIENTATION_TOP_BOTTOM;

    _loadData();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Récupérer la hiérarchie des magasins
      final hierarchie = await _arbreService.getMagasinsHierarchieParVille();

      setState(() {
        _hierarchie = hierarchie;
        _villes = hierarchie.keys.toList()..sort();
        _isLoading = false;

        // Sélectionner la première ville par défaut
        if (_villes.isNotEmpty && _selectedVille == null) {
          _selectedVille = _villes.first;
          _buildGraphFromHierarchy();
        }
      });

      // Démarrer l'animation
      _animController.forward(from: 0.0);
    } catch (e) {
      setState(() {
        _isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement des données: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Sélectionner une ville
  void _selectVille(String ville) {
    setState(() {
      _selectedVille = ville;
      // Réinitialiser le zoom
      _transformationController.value = Matrix4.identity();
      _currentScale = 1.0;
    });

    // Reconstruire le graphe
    _buildGraphFromHierarchy();

    // Redémarrer l'animation
    _animController.forward(from: 0.0);
  }

  // Construire le graphe à partir de la hiérarchie
  void _buildGraphFromHierarchy() {
    // Réinitialiser le graphe
    graph.nodes.clear();
    graph.edges.clear();

    if (_selectedVille == null || !_hierarchie.containsKey(_selectedVille)) {
      return;
    }

    List<MagasinNode> rootNodes = _hierarchie[_selectedVille!] ?? [];
    if (rootNodes.isEmpty) {
      return;
    }

    // Créer un nœud pour la ville (racine principale)
    final villeNodeId = 'ville_${_selectedVille}';
    final villeNode = gv.Node.Id(villeNodeId);
    graph.addNode(villeNode);

    // Ajouter tous les nœuds racines
    for (var rootNode in rootNodes) {
      final nodeId = 'magasin_${rootNode.id}';
      final graphNode = gv.Node.Id(nodeId);
      graph.addNode(graphNode);

      // Connecter à la ville
      graph.addEdge(villeNode, graphNode);

      // Ajouter récursivement les enfants
      _addChildrenToGraph(rootNode, nodeId);
    }
  }

  // Ajouter les enfants au graphe
  void _addChildrenToGraph(MagasinNode magasinNode, String parentNodeId) {
    for (var childNode in magasinNode.children) {
      final nodeId = 'magasin_${childNode.id}';
      final graphNode = gv.Node.Id(nodeId);
      graph.addNode(graphNode);

      // Connecter au parent
      graph.addEdge(gv.Node.Id(parentNodeId), graphNode);

      // Récursion pour les sous-enfants
      _addChildrenToGraph(childNode, nodeId);
    }
  }

  // Obtenir la couleur pour un type de magasin
  Color _getTypeColor(String type, bool isActive) {
    if (!isActive) return _typeColors['inactif']!;

    final key = type.toLowerCase();
    return _typeColors[key] ?? Colors.grey;
  }

  // Changer l'échelle (zoom)
  void _zoom(double delta) {
    final newScale = _currentScale + delta;
    if (newScale >= _minScale && newScale <= _maxScale) {
      setState(() {
        _currentScale = newScale;
        final Matrix4 matrix = Matrix4.identity()..scale(_currentScale);
        _transformationController.value = matrix;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Hiérarchie des Magasins',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 2,
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Column(
        children: [
          // Menu supérieur (toujours en haut)
          _buildTopMenu(),

          // Séparateur
          Divider(height: 1, thickness: 1, color: Colors.grey.shade300),

          // Contenu principal
          Expanded(
            child: _isLoading
                ? _buildLoadingIndicator()
                : _selectedVille == null
                    ? _buildSelectVillePrompt()
                    : _buildTreeView(),
          ),
        ],
      ),
      // FAB pour les contrôles rapides
      floatingActionButton: _selectedVille != null
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'zoom_in',
                  onPressed: () => _zoom(0.2),
                  backgroundColor: Colors.green,
                  child: Icon(Icons.zoom_in, color: Colors.white),
                ),
                SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_reset',
                  onPressed: () {
                    setState(() {
                      _currentScale = 1.0;
                      _transformationController.value = Matrix4.identity();
                    });
                  },
                  backgroundColor: Colors.orange,
                  child: Icon(Icons.home, color: Colors.white),
                ),
                SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_out',
                  onPressed: () => _zoom(-0.2),
                  backgroundColor: Colors.green,
                  child: Icon(Icons.zoom_out, color: Colors.white),
                ),
              ],
            )
          : null,
    );
  }

  // Menu supérieur (toujours en haut)
  Widget _buildTopMenu() {
    return AnimatedContainer(
      duration: Duration(milliseconds: 300),
      height: _isPanelExpanded ? 200 : 80,
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Barre principale toujours visible
          Container(
            height: 80,
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                // Sélecteur de ville
                Expanded(
                  flex: 2,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Colors.grey.shade300),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        isExpanded: true,
                        hint: Text('Choisir une ville'),
                        value: _selectedVille,
                        items: _villes
                            .map((ville) => DropdownMenuItem<String>(
                                  value: ville,
                                  child: Text(
                                    ville,
                                    style: TextStyle(fontSize: 16),
                                  ),
                                ))
                            .toList(),
                        onChanged: (value) {
                          if (value != null) {
                            _selectVille(value);
                          }
                        },
                      ),
                    ),
                  ),
                ),

                SizedBox(width: 16),

                // Légende compacte
                if (_selectedVille != null)
                  Expanded(
                    flex: 3,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildCompactLegendItem('P', _typeColors['principal']!),
                        _buildCompactLegendItem('G', _typeColors['général']!),
                        _buildCompactLegendItem(
                            'S', _typeColors['secondaire']!),
                        _buildCompactLegendItem(
                            'SM', _typeColors['sous magasin']!),
                        _buildCompactLegendItem('I', _typeColors['inactif']!),
                      ],
                    ),
                  ),

                SizedBox(width: 16),

                // Contrôles de zoom
                if (_selectedVille != null)
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.zoom_out),
                        onPressed: () => _zoom(-0.2),
                        tooltip: 'Zoom arrière',
                        color: Colors.green,
                        iconSize: 24,
                      ),
                      IconButton(
                        icon: Icon(Icons.home),
                        onPressed: () {
                          setState(() {
                            _currentScale = 1.0;
                            _transformationController.value =
                                Matrix4.identity();
                          });
                        },
                        tooltip: 'Réinitialiser la vue',
                        color: Colors.orange,
                        iconSize: 24,
                      ),
                      IconButton(
                        icon: Icon(Icons.zoom_in),
                        onPressed: () => _zoom(0.2),
                        tooltip: 'Zoom avant',
                        color: Colors.green,
                        iconSize: 24,
                      ),
                    ],
                  ),

                // Bouton pour étendre/réduire le panneau
                IconButton(
                  icon: Icon(
                      _isPanelExpanded ? Icons.expand_less : Icons.expand_more),
                  onPressed: () {
                    setState(() {
                      _isPanelExpanded = !_isPanelExpanded;
                    });
                  },
                  tooltip: _isPanelExpanded ? 'Réduire' : 'Plus d\'options',
                  color: Colors.grey.shade700,
                ),
              ],
            ),
          ),

          // Panneau étendu (visible uniquement si déplié)
          if (_isPanelExpanded)
            Expanded(
              child: SingleChildScrollView(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Légende détaillée
                      if (_selectedVille != null)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Légende des types de magasins',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            SizedBox(height: 8),
                            Wrap(
                              spacing: 16,
                              runSpacing: 8,
                              children: [
                                _buildLegendItemHorizontal(
                                    'Principal', _typeColors['principal']!),
                                _buildLegendItemHorizontal(
                                    'Général', _typeColors['général']!),
                                _buildLegendItemHorizontal(
                                    'Secondaire', _typeColors['secondaire']!),
                                _buildLegendItemHorizontal('Sous Magasin',
                                    _typeColors['sous magasin']!),
                                _buildLegendItemHorizontal(
                                    'Inactif', _typeColors['inactif']!),
                              ],
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Item de légende compact
  Widget _buildCompactLegendItem(String label, Color color) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        SizedBox(width: 4),
        Text(label, style: TextStyle(fontSize: 14)),
      ],
    );
  }

  // Item de légende horizontal
  Widget _buildLegendItemHorizontal(String label, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color, width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          SizedBox(width: 8),
          Text(
            label,
            style: TextStyle(fontSize: 14),
          ),
        ],
      ),
    );
  }

  // Indicateur de chargement
  Widget _buildLoadingIndicator() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Colors.orange),
            strokeWidth: 3,
          ),
          SizedBox(height: 24),
          Text(
            'Chargement de la hiérarchie...',
            style: TextStyle(fontSize: 18),
          ),
        ],
      ),
    );
  }

  // Invite à sélectionner une ville
  Widget _buildSelectVillePrompt() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.location_city,
            size: 96,
            color: Colors.grey.shade300,
          ),
          SizedBox(height: 24),
          Text(
            'Sélectionnez une ville pour afficher sa hiérarchie',
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 20,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Vue de l'arbre
  Widget _buildTreeView() {
    if (_selectedVille == null || !_hierarchie.containsKey(_selectedVille)) {
      return Center(
        child: Text(
          'Aucune donnée disponible pour cette ville',
          style: TextStyle(fontSize: 18),
        ),
      );
    }

    List<MagasinNode> rootNodes = _hierarchie[_selectedVille!] ?? [];

    if (rootNodes.isEmpty) {
      return Center(
        child: Text(
          'Aucun magasin trouvé pour $_selectedVille',
          style: TextStyle(fontSize: 18),
        ),
      );
    }

    return Column(
      children: [
        // Titre de la hiérarchie
        Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'Hiérarchie des magasins - $_selectedVille',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.green,
            ),
          ),
        ),

        // Vue de l'arbre avec zoom
        Expanded(
          child: InteractiveViewer(
            transformationController: _transformationController,
            constrained: false,
            minScale: _minScale,
            maxScale: _maxScale,
            boundaryMargin: EdgeInsets.all(double.infinity),
            child: AnimatedBuilder(
              animation: _animController,
              builder: (context, child) {
                return FadeTransition(
                  opacity: _animController,
                  child: child,
                );
              },
              child: gv.GraphView(
                graph: graph,
                algorithm: gv.BuchheimWalkerAlgorithm(
                    builder, gv.TreeEdgeRenderer(builder)),
                paint: Paint()
                  ..color = Colors.green
                  ..strokeWidth = 2
                  ..style = PaintingStyle.stroke,
                builder: (gv.Node node) {
                  // Nœud racine (ville)
                  if (node.key!.value.toString().startsWith('ville_')) {
                    return _buildVilleNode();
                  }

                  // Nœud de magasin
                  final nodeId = node.key!.value
                      .toString()
                      .substring(8); // Supprimer 'magasin_'
                  final magasin = _findMagasinById(nodeId);

                  if (magasin != null) {
                    return _buildMagasinNode(magasin);
                  }

                  // Nœud par défaut
                  return Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.grey,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  // Nœud de la ville
  Widget _buildVilleNode() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.orange,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.3),
            blurRadius: 8,
            offset: Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        _selectedVille!,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  // Nœud de magasin
  Widget _buildMagasinNode(MagasinNode magasin) {
    final Color nodeColor = _getTypeColor(magasin.type, magasin.isActive);

    return GestureDetector(
      onTap: () => _showMagasinDetails(magasin),
      child: Container(
        width: 140,
        height: 70,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: nodeColor.withOpacity(0.3),
              blurRadius: 5,
              offset: Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: nodeColor,
            width: 2.0,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Type de magasin (barre en haut)
            Container(
              height: 6,
              color: nodeColor,
              margin: EdgeInsets.only(bottom: 6),
            ),

            // Nom
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text(
                magasin.nom,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            SizedBox(height: 4),

            // Employés
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.person,
                  size: 14,
                  color: Colors.grey,
                ),
                SizedBox(width: 4),
                Text(
                  '${magasin.employesIds.length}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Trouver un magasin par son ID
  MagasinNode? _findMagasinById(String magasinId) {
    if (_selectedVille == null) return null;

    List<MagasinNode> rootNodes = _hierarchie[_selectedVille!] ?? [];
    return _searchNodeById(rootNodes, magasinId);
  }

  // Recherche récursive de nœud par ID
  MagasinNode? _searchNodeById(List<MagasinNode> nodes, String magasinId) {
    for (var node in nodes) {
      if (node.id == magasinId) {
        return node;
      }

      final childResult = _searchNodeById(node.children, magasinId);
      if (childResult != null) {
        return childResult;
      }
    }

    return null;
  }

  // Afficher les détails d'un magasin
  void _showMagasinDetails(MagasinNode magasin) {
    final Color nodeColor = _getTypeColor(magasin.type, magasin.isActive);

    // Dialog plus grand pour tablette
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        child: Container(
          width: MediaQuery.of(context).size.width * 0.6,
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: nodeColor.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(Icons.store, color: nodeColor, size: 28),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          magasin.nom,
                          style: TextStyle(
                            color: Colors.black,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          magasin.type,
                          style: TextStyle(
                            color: nodeColor,
                            fontSize: 16,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: 24),

              // Informations
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Colonne gauche
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoItem(
                            Icons.location_city, 'Ville', magasin.ville),
                        SizedBox(height: 8),
                        _buildInfoItem(Icons.circle, 'Statut',
                            magasin.isActive ? 'Actif' : 'Inactif',
                            iconColor:
                                magasin.isActive ? Colors.green : Colors.grey),
                      ],
                    ),
                  ),

                  // Colonne droite
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildInfoItem(Icons.people, 'Employés',
                            '${magasin.employesIds.length}'),
                        SizedBox(height: 8),
                        if (magasin.children.isNotEmpty)
                          _buildInfoItem(Icons.account_tree, 'Sous-magasins',
                              '${magasin.children.length}'),
                        if (magasin.parentId != null)
                          _buildInfoItem(Icons.arrow_upward, 'Magasin parent',
                              magasin.parentId!),
                      ],
                    ),
                  ),
                ],
              ),

              SizedBox(height: 24),

              // Bouton de fermeture
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close),
                  label: Text('Fermer'),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.orange,
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Item d'information avec icône
  Widget _buildInfoItem(IconData icon, String label, String value,
      {Color? iconColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 20,
          color: iconColor ?? Colors.grey.shade700,
        ),
        SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  color: Colors.grey.shade600,
                  fontSize: 14,
                ),
              ),
              SizedBox(height: 2),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
