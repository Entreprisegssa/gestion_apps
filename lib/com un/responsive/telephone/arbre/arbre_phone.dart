import 'package:flutter/material.dart';
import 'package:graphview/GraphView.dart' as gv;
import 'dart:math' as math;

import 'package:gestion_apps/com%20un/firebasedata/arbre_service.dart';


class ArbrePhone extends StatefulWidget {
  const ArbrePhone({super.key});

  @override
  State<ArbrePhone> createState() => _ArbrePhoneState();
}

class _ArbrePhoneState extends State<ArbrePhone> with TickerProviderStateMixin {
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
  
  // Contrôleur de zoom/pan manuel
  double _currentScale = 0.8; // Échelle plus petite par défaut pour téléphone
  final double _minScale = 0.2;
  final double _maxScale = 2.0;
  final TransformationController _transformationController = TransformationController();
  
  // Couleurs par type de magasin
  final Map<String, Color> _typeColors = {
    'principal': Colors.orange,
    'général': Colors.green,
    'secondaire': Colors.blue,
    'sous magasin': Colors.purple,
    'inactif': Colors.grey,
  };

  // Légende visible
  bool _showLegend = false;

  @override
  void initState() {
    super.initState();
    
    // Initialiser l'animation
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    // Configuration optimisée pour téléphone (espacement plus petit)
    builder
      ..siblingSeparation = (70) // Réduit pour téléphone
      ..levelSeparation = (40) // Réduit pour téléphone
      ..subtreeSeparation = (70) // Réduit pour téléphone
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
      _transformationController.value = Matrix4.identity()..scale(_currentScale);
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
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          // Bouton pour afficher/masquer la légende
          IconButton(
            icon: Icon(_showLegend ? Icons.info_outlined : Icons.info),
            onPressed: () {
              setState(() {
                _showLegend = !_showLegend;
              });
            },
            tooltip: 'Légende',
          ),
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadData,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Column(
        children: [
          // Sélecteur de ville compact
          _buildCitySelector(),
          
          // Légende (visible uniquement si activée)
          if (_showLegend && _selectedVille != null)
            _buildLegendBar(),
          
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
      // FAB pour les contrôles de zoom
      floatingActionButton: _selectedVille != null 
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                FloatingActionButton.small(
                  heroTag: 'zoom_in',
                  onPressed: () => _zoom(0.1),
                  backgroundColor: Colors.green,
                  child: Icon(Icons.zoom_in, color: Colors.white),
                ),
                SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_reset',
                  onPressed: () {
                    setState(() {
                      _currentScale = 0.8;
                      _transformationController.value = Matrix4.identity()..scale(0.8);
                    });
                  },
                  backgroundColor: Colors.orange,
                  child: Icon(Icons.home, color: Colors.white),
                ),
                SizedBox(height: 8),
                FloatingActionButton.small(
                  heroTag: 'zoom_out',
                  onPressed: () => _zoom(-0.1),
                  backgroundColor: Colors.green,
                  child: Icon(Icons.zoom_out, color: Colors.white),
                ),
              ],
            )
          : null,
    );
  }
  
  // Sélecteur de ville compact pour téléphone
  Widget _buildCitySelector() {
    return Container(
      height: 56,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 2,
            offset: Offset(0, 1),
          ),
        ],
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(4),
          border: Border.all(color: Colors.grey.shade300),
        ),
        padding: EdgeInsets.symmetric(horizontal: 12),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            isExpanded: true,
            hint: Text('Choisir une ville'),
            value: _selectedVille,
            items: _villes.map((ville) => 
              DropdownMenuItem<String>(
                value: ville,
                child: Text(
                  ville,
                  style: TextStyle(fontSize: 14),
                ),
              )
            ).toList(),
            onChanged: (value) {
              if (value != null) {
                _selectVille(value);
              }
            },
          ),
        ),
      ),
    );
  }
  
  // Barre de légende compacte pour téléphone
  Widget _buildLegendBar() {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      color: Colors.grey.shade100,
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _buildCompactLegendItem('P', _typeColors['principal']!),
          SizedBox(width: 8),
          _buildCompactLegendItem('G', _typeColors['général']!),
          SizedBox(width: 8),
          _buildCompactLegendItem('S', _typeColors['secondaire']!),
          SizedBox(width: 8),
          _buildCompactLegendItem('SM', _typeColors['sous magasin']!),
          SizedBox(width: 8),
          _buildCompactLegendItem('I', _typeColors['inactif']!),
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
        Text(label, style: TextStyle(fontSize: 12)),
      ],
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
          SizedBox(height: 16),
          Text('Chargement de la hiérarchie...'),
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
            size: 64,
            color: Colors.grey.shade300,
          ),
          SizedBox(height: 16),
          Text(
            'Sélectionnez une ville pour\nafficher sa hiérarchie',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey.shade600,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
  
  // Vue de l'arbre
  Widget _buildTreeView() {
    if (_selectedVille == null || !_hierarchie.containsKey(_selectedVille)) {
      return Center(
        child: Text('Aucune donnée disponible pour cette ville'),
      );
    }
    
    List<MagasinNode> rootNodes = _hierarchie[_selectedVille!] ?? [];
    
    if (rootNodes.isEmpty) {
      return Center(
        child: Text('Aucun magasin trouvé pour $_selectedVille'),
      );
    }
    
    return InteractiveViewer(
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
          algorithm: gv.BuchheimWalkerAlgorithm(builder, gv.TreeEdgeRenderer(builder)),
          paint: Paint()
            ..color = Colors.green
            ..strokeWidth = 1.5
            ..style = PaintingStyle.stroke,
          builder: (gv.Node node) {
            // Nœud racine (ville)
            if (node.key!.value.toString().startsWith('ville_')) {
              return _buildVilleNode();
            }
            
            // Nœud de magasin
            final nodeId = node.key!.value.toString().substring(8); // Supprimer 'magasin_'
            final magasin = _findMagasinById(nodeId);
            
            if (magasin != null) {
              return _buildMagasinNode(magasin);
            }
            
            // Nœud par défaut
            return Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.grey,
              ),
            );
          },
        ),
      ),
    );
  }
  
  // Nœud de la ville
  Widget _buildVilleNode() {
    return Container(
      padding: EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.orange,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.orange.withOpacity(0.3),
            blurRadius: 4,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        _selectedVille!,
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.bold,
          fontSize: 14,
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
        width: 80, // Plus petit pour mobile
        height: 40, // Plus petit pour mobile
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(4),
          boxShadow: [
            BoxShadow(
              color: nodeColor.withOpacity(0.3),
              blurRadius: 2,
              offset: Offset(0, 1),
            ),
          ],
          border: Border.all(
            color: nodeColor,
            width: 1.5,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Type de magasin (barre en haut)
            Container(
              height: 3, // Plus fin pour mobile
              color: nodeColor,
              margin: EdgeInsets.only(bottom: 2),
            ),
            
            // Nom
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                magasin.nom,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 10, // Texte plus petit pour mobile
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            
            SizedBox(height: 1),
            
            // Employés
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.person,
                  size: 8, // Icône plus petite pour mobile
                  color: Colors.grey,
                ),
                SizedBox(width: 2),
                Text(
                  '${magasin.employesIds.length}',
                  style: TextStyle(
                    fontSize: 8, // Texte plus petit pour mobile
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
    
    // Version mobile du dialogue (plus compacte)
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(16),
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
                  child: Icon(Icons.store, color: nodeColor, size: 24),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        magasin.nom,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        magasin.type,
                        style: TextStyle(
                          color: nodeColor,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            
            Divider(height: 24),
            
            // Informations
            _buildInfoItem(Icons.location_city, 'Ville', magasin.ville),
            SizedBox(height: 8),
            _buildInfoItem(
              Icons.circle, 
              'Statut', 
              magasin.isActive ? 'Actif' : 'Inactif',
              iconColor: magasin.isActive ? Colors.green : Colors.grey
            ),
            SizedBox(height: 8),
            _buildInfoItem(Icons.people, 'Employés', '${magasin.employesIds.length}'),
            
            if (magasin.children.isNotEmpty) ...[
              SizedBox(height: 8),
              _buildInfoItem(
                Icons.account_tree, 
                'Sous-magasins', 
                '${magasin.children.length}'
              ),
            ],
            
            if (magasin.parentId != null) ...[
              SizedBox(height: 8),
              _buildInfoItem(
                Icons.arrow_upward, 
                'Magasin parent', 
                magasin.parentId!
              ),
            ],
            
            SizedBox(height: 16),
            
            // Bouton de fermeture
            Center(
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  minimumSize: Size(120, 40),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text('Fermer'),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // Item d'information avec icône
  Widget _buildInfoItem(IconData icon, String label, String value, {Color? iconColor}) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 18,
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
                  fontSize: 12,
                ),
              ),
              Text(
                value,
                style: TextStyle(
                  fontSize: 14,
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