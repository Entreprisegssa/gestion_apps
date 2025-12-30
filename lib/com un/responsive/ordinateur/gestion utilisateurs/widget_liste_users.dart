// widgets/users_list_widget.dart
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/com%20un/models/model_utilisateur.dart';
import 'package:gestion_apps/variable/couleur.dart';

class UsersListWidget extends StatelessWidget {
  final bool isLoading;
  final TextEditingController searchController;
  final List<User> localUsers;
  final String selectedFilter;
  final String searchQuery;
  final Map<String, bool> userActiveStatus;
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final VoidCallback onRefresh;
  final List<User> Function() getFilteredUsers;
  final Function(User) onUserTap;
  final Function(String, User) onMenuAction;
  final DonneeUsers dbUsers;

  const UsersListWidget({
    super.key,
    required this.isLoading,
    required this.searchController,
    required this.localUsers,
    required this.selectedFilter,
    required this.searchQuery,
    required this.userActiveStatus,
    required this.onSearchChanged,
    required this.onFilterChanged,
    required this.onRefresh,
    required this.getFilteredUsers,
    required this.onUserTap,
    required this.onMenuAction,
    required this.dbUsers,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.vert.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const CircularProgressIndicator(
                color: AppColors.vert,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Chargement des utilisateurs...',
              style: TextStyle(
                color: AppColors.gris,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Veuillez patienter',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: 14,
              ),
            ),
          ],
        ),
      );
    }

    final filteredUsers = getFilteredUsers();

    return Column(
      children: [
        // En-tête avec titre et statistiques
        _buildHeader(),

        // Barre de recherche et filtre
        _buildSearchAndFilter(),

        // Compteur de résultats filtrés
        if (filteredUsers.length != localUsers.length)
          _buildFilteredResultsCounter(filteredUsers.length),

        // Liste des utilisateurs
        Expanded(
          child: filteredUsers.isEmpty
              ? _buildEmptyState()
              : _buildUsersList(filteredUsers),
        ),
      ],
    );
  }

  // En-tête avec titre et badge compteur
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(
            color: Colors.grey[200]!,
            width: 1,
          ),
        ),
      ),
      child: Row(
        children: [
          // Icône et titre
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.vert.withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Icon(
              Icons.people_outline,
              color: AppColors.vert,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Gestion des Utilisateurs',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gris,
                  letterSpacing: 0.3,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Gérez vos comptes utilisateurs',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const Spacer(),
          
          // Badge compteur
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.vert,
                  AppColors.vert.withOpacity(0.8),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: AppColors.vert.withOpacity(0.3),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.person,
                  color: Colors.white,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Text(
                  '${localUsers.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(width: 8),
          
          // Bouton rafraîchir
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            color: AppColors.vert,
            tooltip: 'Rafraîchir la liste',
            onPressed: onRefresh,
            iconSize: 24,
          ),
        ],
      ),
    );
  }

  // Barre de recherche et filtre
  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Row(
        children: [
          // Champ de recherche étendu
          Expanded(
            child: ModelChampsDeRecherche(
              controller: searchController,
              hintText: 'Rechercher par nom, téléphone ou ville...',
              onChanged: onSearchChanged,
            ),
          ),

          const SizedBox(width: 12),

          // Filtre simple
          FiltreSimple(
            options: const [
              'Tous',
              'En ligne',
              'Hors ligne',
              'Interne',
              'Externe',
              'Actif',
              'Inactif',
            ],
            selectedOption: selectedFilter,
            onOptionSelected: onFilterChanged,
            iconColor: AppColors.vert,
            selectedColor: AppColors.vert,
            iconSize: 24.0,
          ),
        ],
      ),
    );
  }

  // Compteur de résultats filtrés
  Widget _buildFilteredResultsCounter(int filteredCount) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: Colors.blue[50],
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.blue[200]!,
            width: 1,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.filter_list_rounded,
              color: Colors.blue[700],
              size: 18,
            ),
            const SizedBox(width: 8),
            Text(
              '$filteredCount résultat${filteredCount > 1 ? 's' : ''} trouvé${filteredCount > 1 ? 's' : ''}',
              style: TextStyle(
                color: Colors.blue[700],
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
            const Spacer(),
            if (selectedFilter != 'Tous' || searchQuery.isNotEmpty)
              TextButton.icon(
                onPressed: () {
                  onFilterChanged('Tous');
                  searchController.clear();
                  onSearchChanged('');
                },
                icon: const Icon(Icons.clear_rounded, size: 16),
                label: const Text('Réinitialiser'),
                style: TextButton.styleFrom(
                  foregroundColor: Colors.blue[700],
                  textStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
              ),
          ],
        ),
      ),
    );
  }

  // Liste des utilisateurs
  Widget _buildUsersList(List<User> filteredUsers) {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      itemCount: filteredUsers.length,
      itemBuilder: (context, index) {
        final user = filteredUsers[index];
        final isActive = userActiveStatus[user.idUtilisateur] ?? false;

        return ModelUtilisateur(
          nom: user.nomUtilisateur,
          photoUrl: user.photoUrl,
          ville: user.ville,
          telephone: user.telephone,
          onTap: () => onUserTap(user),
          estEnLigne: user.estEnLigne,
          estInterne: user.estInterne,
          estActif: isActive,
          onMenuTap: (action) => onMenuAction(action, user),
          tooltip: 'Options',
          showMenu: true,
        );
      },
    );
  }

  // État vide (aucun utilisateur trouvé)
  Widget _buildEmptyState() {
    // Déterminer le type d'état vide
    final bool hasActiveFilters = selectedFilter != 'Tous' || searchQuery.isNotEmpty;
    final bool isSearching = searchQuery.isNotEmpty;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Icône animée
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 800),
              tween: Tween(begin: 0.0, end: 1.0),
              curve: Curves.elasticOut,
              builder: (context, value, child) {
                return Transform.scale(
                  scale: value,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      hasActiveFilters
                          ? (isSearching ? Icons.search_off_rounded : Icons.filter_list_off_rounded)
                          : Icons.person_off_outlined,
                      size: 64,
                      color: Colors.grey[400],
                    ),
                  ),
                );
              },
            ),
            
            const SizedBox(height: 24),
            
            // Titre
            Text(
              hasActiveFilters
                  ? 'Aucun résultat trouvé'
                  : 'Aucun utilisateur',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Colors.grey[700],
              ),
            ),
            
            const SizedBox(height: 12),
            
            // Description
            Text(
              _getEmptyStateDescription(),
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[600],
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            
            const SizedBox(height: 24),
            
            // Bouton d'action
            if (hasActiveFilters)
              ElevatedButton.icon(
                onPressed: () {
                  onFilterChanged('Tous');
                  searchController.clear();
                  onSearchChanged('');
                },
                icon: const Icon(Icons.clear_all_rounded, size: 20),
                label: const Text('Réinitialiser les filtres'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.vert,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  elevation: 2,
                ),
              )
            else
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.blue[200]!,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Colors.blue[700],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Ajoutez des utilisateurs via le formulaire',
                      style: TextStyle(
                        color: Colors.blue[700],
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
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

  String _getEmptyStateDescription() {
    if (searchQuery.isNotEmpty && selectedFilter != 'Tous') {
      return 'Aucun utilisateur ne correspond à la recherche "$searchQuery"\navec le filtre "$selectedFilter"';
    } else if (searchQuery.isNotEmpty) {
      return 'Aucun utilisateur ne correspond à votre recherche "$searchQuery"\nEssayez avec d\'autres termes';
    } else if (selectedFilter != 'Tous') {
      return 'Aucun utilisateur ne correspond au filtre "$selectedFilter"\nEssayez un autre filtre';
    } else {
      return 'Commencez par ajouter des utilisateurs\nvia le formulaire d\'ajout';
    }
  }
}