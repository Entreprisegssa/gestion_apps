// widgets/tablet_users_list_widget.dart
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnee_gestion_users.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_filtre_simple.dart';
import 'package:gestion_apps/com%20un/models/model_utilisateur.dart';
import 'package:gestion_apps/variable/couleur.dart';

class TabletUsersListWidget extends StatelessWidget {
  // États de base
  final bool isLoading;
  final TextEditingController searchController;
  final List<User> localUsers;
  final String selectedFilter;
  final String searchQuery;
  final Map<String, bool> userActiveStatus;

  // Callbacks
  final Function(String) onSearchChanged;
  final Function(String) onFilterChanged;
  final VoidCallback onRefresh;
  final List<User> Function() getFilteredUsers;
  final Function(User) onUserTap;
  final Function(String, User) onMenuAction;
  final VoidCallback onAddUser;

  // Données
  final DonneeUsers dbUsers;

  const TabletUsersListWidget({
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
    required this.onAddUser,
    required this.dbUsers,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        _buildTabletHeader(),
        const SizedBox(height: 16),
        _buildTabletFilters(),
        const SizedBox(height: 8),
        Expanded(child: _buildTabletUsersList(context)),
      ],
    );
  }

  // En-tête tablet optimisé
  Widget _buildTabletHeader() {
    return Column(
      children: [
        Row(
          children: [
            const Text(
              'UTILISATEURS',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.gris,
              ),
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.vert, AppColors.vert.withOpacity(0.8)],
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.vert.withOpacity(0.3),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people, color: Colors.white, size: 16),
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
            Container(
              decoration: BoxDecoration(
                color: AppColors.vert.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.refresh, color: AppColors.vert),
                tooltip: 'Actualiser',
                onPressed: onRefresh,
                iconSize: 20,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: ModelChampsDeRecherche(
                controller: searchController,
                hintText: 'Rechercher par nom, téléphone ou ville...',
                onChanged: onSearchChanged,
              ),
            ),
            const SizedBox(width: 12),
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
      ],
    );
  }

  // Filtres spécialisés tablet
  Widget _buildTabletFilters() {
    final filteredUsers = getFilteredUsers();

    return Column(
      children: [
        if (filteredUsers.length != localUsers.length) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.blue.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.filter_list, color: Colors.blue[700], size: 18),
                const SizedBox(width: 8),
                Text(
                  '${filteredUsers.length} résultat(s) pour "${selectedFilter}"',
                  style: TextStyle(
                    color: Colors.blue[700],
                    fontWeight: FontWeight.w600,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(width: 12),
                if (selectedFilter != 'Tous')
                  GestureDetector(
                    onTap: () => onFilterChanged('Tous'),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.blue[700],
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.clear, color: Colors.white, size: 12),
                          SizedBox(width: 4),
                          Text(
                            'Effacer',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // Liste utilisateurs tablet
  Widget _buildTabletUsersList(BuildContext context) {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: AppColors.vert.withOpacity(0.1),
                borderRadius: BorderRadius.circular(30),
              ),
              child: const Padding(
                padding: EdgeInsets.all(15),
                child: CircularProgressIndicator(
                  color: AppColors.vert,
                  strokeWidth: 3,
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Chargement des utilisateurs...',
              style: TextStyle(
                color: AppColors.gris,
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    final filteredUsers = getFilteredUsers();

    if (filteredUsers.isEmpty) {
      return _buildTabletEmptyState(context);
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: filteredUsers.length,
      itemBuilder: (context, index) {
        final user = filteredUsers[index];
        final isActive = userActiveStatus[user.idUtilisateur] ?? false;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: ModelUtilisateur(
            nom: user.nomUtilisateur,
            photoUrl: user.photoUrl,
            ville: user.ville,
            telephone: user.telephone,
            onTap: () => onUserTap(user),
            estEnLigne: user.estEnLigne,
            estInterne: user.estInterne,
            indicateurStatut: isActive
                ? const Icon(Icons.check_circle, color: Colors.green, size: 16)
                : const Icon(Icons.block, color: Colors.red, size: 16),
            estActif: isActive,
            onMenuTap: (action) => onMenuAction(action, user),
            tooltip: 'Options utilisateur',
            height: 110.0,
            borderRadius: 12.0,
          ),
        );
      },
    );
  }

  // État vide tablet
  Widget _buildTabletEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Colors.grey[100]!, Colors.grey[50]!],
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Icon(
                searchQuery.isNotEmpty || selectedFilter != 'Tous'
                    ? Icons.search_off
                    : Icons.people_outline,
                size: 70,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 32),
            Text(
              searchQuery.isNotEmpty || selectedFilter != 'Tous'
                  ? 'Aucun résultat trouvé'
                  : 'Aucun utilisateur',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _getEmptyStateMessage(),
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[500],
                  height: 1.4,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 32),
            _buildEmptyStateActions(context),
          ],
        ),
      ),
    );
  }

  // Message état vide
  String _getEmptyStateMessage() {
    if (searchQuery.isNotEmpty) {
      return 'Aucun utilisateur ne correspond à votre recherche "$searchQuery".\nEssayez avec d\'autres termes.';
    }

    if (selectedFilter != 'Tous') {
      return 'Aucun utilisateur ne correspond au filtre "$selectedFilter".\nModifiez vos critères de recherche.';
    }

    return 'Commencez par ajouter des utilisateurs\npour construire votre équipe.';
  }

  // Actions état vide
  Widget _buildEmptyStateActions(BuildContext context) {
    if (searchQuery.isNotEmpty || selectedFilter != 'Tous') {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ElevatedButton.icon(
            onPressed: () {
              onFilterChanged('Tous');
              searchController.clear();
              onSearchChanged('');
            },
            icon: const Icon(Icons.clear_all, color: Colors.white, size: 18),
            label: const Text(
              'Effacer les filtres',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.vert,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
          ),
        ],
      );
    }

    return ElevatedButton.icon(
      onPressed: onAddUser,
      icon: const Icon(Icons.person_add, color: Colors.white, size: 20),
      label: const Text(
        'Ajouter un utilisateur',
        style: TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w600,
          fontSize: 16,
        ),
      ),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.orange,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 4,
        shadowColor: AppColors.orange.withOpacity(0.3),
      ),
    );
  }
}
