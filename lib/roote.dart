import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:gestion_apps/admingssa/redirection_admin_gssa.dart';
import 'package:gestion_apps/authentification/auth.dart';
import 'package:gestion_apps/com%20deux/menu_com2/gestion_ecrans_par_redirection_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/redirection_categorie_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/redirection_entree_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/redirection_gestion_sorties_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/redirection_produit_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/redirection_rapport_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/redirection_sorties_com2.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/menu%20com1/gestion_ecrans_par_redirection.dart';
import 'package:gestion_apps/com%20un/responsive/accueil_admin.dart';
import 'package:gestion_apps/com%20un/responsive/rediraction_admin_dashboard.dart';
import 'package:gestion_apps/com%20un/responsive/rediraction_gerant_dashboard.dart';
import 'package:gestion_apps/com%20un/responsive/redirecation_gestion_produit.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_ajustement_stock.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_arbre.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_categorie.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_centre_de_controle_produits.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_client.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_entree_stock.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_entreprise.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_gestion_fournisseurs.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_gestion_magasin.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_gestion_prix.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_gestion_tranferts_en_attente.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_gestion_utilisateurs.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_mes_ventes.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_non_abonnee.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_parametre.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_profil.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_rappel_roles.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_rapport_par_produit.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_statistiques.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_transfert_produit.dart';
import 'package:gestion_apps/com%20un/responsive/redirection_vendre.dart';
import 'package:gestion_apps/ecran_initial.dart';

import 'package:gestion_apps/variable/slides_router.dart';
import 'package:gestion_apps/yedie/menu%20yedie/gestion_ecrans_par_redirection_yedie.dart';
import 'package:gestion_apps/yedie/responsive/redirection_categorie_yedie.dart';
import 'package:gestion_apps/yedie/responsive/redirection_entree_yedie.dart';
import 'package:gestion_apps/yedie/responsive/redirection_entreprise_yedie.dart';
import 'package:gestion_apps/yedie/responsive/redirection_gestion_sorties_yedie.dart';
import 'package:gestion_apps/yedie/responsive/redirection_produit_yedio.dart';
import 'package:gestion_apps/yedie/responsive/redirection_rapport_yedie.dart';
import 'package:gestion_apps/yedie/responsive/redirection_sorties_yedie.dart';

final AuthService _authService = AuthService();

Future<String?> _authRedirect(BuildContext context, GoRouterState state) async {
  final userType = await _authService.getCurrentUserType();
  if (userType == AuthService.COLLECTION_apps_USERS) {
    try {

       final ProfilService profilService = ProfilService();
      final profileResult = await profilService.getCurrentUserProfile();

      if (profileResult['success'] == true) {
        final roleFlags = profileResult['data']['roleFlags'];
        print("RoleFlags: $roleFlags");
        print("URL demandée: ${state.uri.toString()}");

        // Afficher chaque flag actif dans les logs
        roleFlags.forEach((key, value) {
          if (value == true) {
            print("Role actif: $key");
          }
        });

        // =========================================================================
        // ROUTES PUBLIQUES (accessibles à tous les utilisateurs connectés)
        // =========================================================================
        List<String> publicRoutes = [
          '/mon_profil',
          '/parametres',
          '/entreprise',
          '/rappel_roles',
          // Routes publiques pour Yedie
          '/parametre_yedie',
          '/profil_yedie',
          '/infos_apps_yedie',
          // Routes publiques pour Com2
          '/parametre_commodities2',
          '/profil_commodities2',
          '/entreprise_commodities2',
          '/infos_apps_commodities2',
        ];

        if (publicRoutes.contains(state.uri.toString())) {
          print("Route publique autorisée: ${state.uri.toString()}");
          return null;
        }

        // =========================================================================
        // DÉFINITION DES RESTRICTIONS D'ACCÈS PAR RÔLE
        // =========================================================================
        Map<String, List<String>> roleRoutes = {
          // =====================================================
          // RÔLES SYSTÈME PRINCIPAL (COM1)
          // =====================================================
          'isAdmin': [
            '/accueil_admin',
            '/admin_dashboard',
            '/gestion_utilisateurs',
            '/gestion_produits',
            '/parametres',
            '/fournisseurs',
            '/categories_produits',
            '/prix_unitaires',
            '/gestion_magasins',
            '/ventes',
            '/vendre',
            '/entree_en_stock',
            '/gestion_transfert',
            '/centre_de_controle_produit',
            '/statistiques',
            '/ajustement_de_stock',
            '/client',
            '/rapport_par_produit',
            '/transferts_en_attente',
            '/arbre',
            '/entreprise_yedie',
            // Routes Yedie

            '/ajustement_yedie',
            '/sorties_yedie',
            '/entrees_yedie',
            '/rapport_yedie',
            '/produits_yedie',
            '/categories_yedie',
            '/gestion_sorties_yedie',
            // Com2
            '/ajustement_commodities2',
            '/sorties_commodities2',
            '/entrees_commodities2',
            '/rapport_commodities2',
            '/produits_commodities2',
            '/categories_commodities2',
            '/gestion_sorties_commodities2',
          ],

          'isGerant': [
            '/gerant_dashboard',
            '/statistiques',
            '/vendre',
            '/ventes',
            '/entree_en_stock',
            '/fournisseurs',
            '/gestion_transfert',
            '/centre_de_controle_produit',
            '/ajustement_de_stock',
            '/client',
            '/rapport_par_produit',
            '/transferts_en_attente',
          ],

          'isVendeur': [
            '/vendre',
            '/ventes',
            '/client',
          ],

          'isInterneSuper': [
            '/gestion_utilisateurs',
            '/gestion_produits',
            '/categories_produits',
            '/prix_unitaires',
            '/gestion_magasins',
            '/ajustement_de_stock',
            '/transferts_en_attente',
          ],

          'isControleur': [
            '/gestion_utilisateurs',
            '/gestion_produits',
            '/parametres',
            '/fournisseurs',
            '/categories_produits',
            '/prix_unitaires',
            '/gestion_magasins',
            '/ventes',
            '/vendre',
            '/ajustement_de_stock',
            '/centre_de_controle_produit',
            '/statistiques',
            '/entree_en_stock',
            '/gestion_transfert',
            '/client',
            '/rapport_par_produit',
            //yedie
            '/ajustement_yedie',
            '/sorties_yedie',
            '/entrees_yedie',
            '/rapport_yedie',
            '/produits_yedie',
            '/categories_yedie',
            '/gestion_sorties_yedie',
            //Com2
            '/ajustement_commodities2',
            '/sorties_commodities2',
            '/entrees_commodities2',
            '/rapport_commodities2',
            '/produits_commodities2',
            '/categories_commodities2',
            '/gestion_sorties_commodities2',
          ],

          // =====================================================
          // NOUVEAUX RÔLES SYSTÈME YEDIE
          // =====================================================
          'isRolesYedie': [
            '/ajustement_yedie',
            '/sorties_yedie',
            '/entrees_yedie',
            '/rapport_yedie',
            '/produits_yedie',
            '/categories_yedie',
            '/entreprise_yedie',
            '/gestion_sorties_yedie',
          ],

          'isGerantMagasinRolesYedie': [
            '/ajustement_yedie',
            '/sorties_yedie',
            '/entrees_yedie',
            '/rapport_yedie',
            '/produits_yedie',
            '/categories_yedie',
            '/entreprise_yedie',
            '/gestion_sorties_yedie',
          ],

          'isVendeurRolesYedie': [
            '/sorties_yedie',
            '/produits_yedie',
            '/entreprise_yedie',
            '/gestion_sorties_yedie',
          ],

          'isResponsableStockRolesYedie': [
            '/ajustement_yedie',
            '/entrees_yedie',
            '/produits_yedie',
            '/entreprise_yedie',
            '/gestion_sorties_yedie',
          ],

          'isComptableRolesYedie': [
            '/rapport_yedie',
            '/sorties_yedie',
            '/entrees_yedie',
            '/entreprise_yedie',
            '/gestion_sorties_yedie',
          ],

          // =====================================================
          // NOUVEAUX RÔLES SYSTÈME COM2/COMMODITIES2
          // =====================================================
          'isRolesUn': [
            '/ajustement_commodities2',
            '/sorties_commodities2',
            '/entrees_commodities2',
            '/rapport_commodities2',
            '/produits_commodities2',
            '/categories_commodities2',
            '/gestion_sorties_commodities2',
          ],

          'isGerantMagasinRolesUn': [
            '/ajustement_commodities2',
            '/sorties_commodities2',
            '/entrees_commodities2',
            '/rapport_commodities2',
            '/produits_commodities2',
            '/categories_commodities2',
            '/gestion_sorties_commodities2',
          ],

          'isVendeurRolesUn': [
            '/sorties_commodities2',
            '/produits_commodities2',
            '/gestion_sorties_commodities2',
          ],

          'isResponsableStockRolesUn': [
            '/ajustement_commodities2',
            '/entrees_commodities2',
            '/produits_commodities2',
            '/gestion_sorties_commodities2',
          ],

          'isComptableRolesUn': [
            '/rapport_commodities2',
            '/sorties_commodities2',
            '/entrees_commodities2',
            '/gestion_sorties_commodities2',
          ],

          // =====================================================
          // PERMISSIONS SPÉCIFIQUES
          // =====================================================
          'canManageStock': ['/entree_en_stock'],
          'canManageTransfers': ['/gestion_transfert'],
          'canManageProducts': ['/gestion_produits', '/categories_produits'],
          'canManagePrices': ['/prix_unitaires'],
          'canManageStores': ['/gestion_magasins'],
          'canManageAccounts': ['/gestion_utilisateurs'],
        }; // Afficher les routes autorisées pour chaque rôle actif
        print("Routes autorisées pour les rôles actifs:");
        for (var role in roleFlags.keys) {
          if (roleFlags[role] == true && roleRoutes.containsKey(role)) {
            print("Rôle $role autorisé pour routes: ${roleRoutes[role]}");
          }
        }

        // =========================================================================
        // VÉRIFICATION DES DROITS D'ACCÈS À LA ROUTE DEMANDÉE
        // =========================================================================
        bool hasAccess = false;
        print("Vérification d'accès à la route: ${state.uri.toString()}");

        // Si l'utilisateur est admin, il a accès à toutes les routes
        if (roleFlags['isAdmin'] == true) {
          hasAccess = true;
          print("Accès autorisé: utilisateur admin");
        } else {
          // Pour les autres rôles, vérifier si la route fait partie des routes autorisées
          for (var role in roleFlags.keys) {
            if (roleFlags[role] == true &&
                roleRoutes.containsKey(role) &&
                roleRoutes[role]!.contains(state.uri.toString())) {
              hasAccess = true;
              print("Accès autorisé via le rôle: $role");
              break;
            }
          }
        }

        // =========================================================================
        // REDIRECTION EN CAS D'ACCÈS NON AUTORISÉ
        // =========================================================================
        if (!hasAccess) {
          print("Accès refusé: redirection vers /non_autorise");
          return '/non_autorise';
        } else {
          print("Accès autorisé à ${state.uri.toString()}");
        }
      }
    } catch (e) {
      print('Erreur lors de la vérification des permissions: $e');
    }
  }

  // Si aucune redirection n'a été déclenchée jusqu'ici, autoriser l'accès
  return null;
}

final GoRouter router = GoRouter(
  initialLocation: '/login',
  redirect: _authRedirect,
  routes: [
    // =========================================================================
    // ROUTES DE BASE
    // =========================================================================
    GoRoute(
      path: '/login',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: const EcranInitial(),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/admin_gssa',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: const RedirectionAdminGssa(),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/non_autorise',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: const RedirectionNonAbonnee(),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 400),
      ),
    ),

    GoRoute(
      path: '/rappel_roles',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: const RedirectionRappelRoles(),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 400),
      ),
    ),

    // =========================================================================
    // ROUTES SYSTÈME PRINCIPAL (COM1)
    // =========================================================================
    GoRoute(
      path: '/accueil_admin',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'TABLEAU DE BORD',
          child: const AccueilAdmin(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/admin_dashboard',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'TABLEAU DE BORD ADMIN',
          child: const RediractionAdminDashboard(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/gerant_dashboard',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'TABLEAU DE BORD GERANT',
          child: const RedirectionGerantDashboard(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/gestion_utilisateurs',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES UTILISATEURS',
          child: const RedirectionGestionUtilisateurs(),
        ),
        type: appsTransitionType.slideLeft,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/fournisseurs',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES FOURNISSEURS',
          child: const RedirectionGestionFournisseurs(),
        ),
        type: appsTransitionType.slideLeft,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/mon_profil',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'MON PROFIL',
          child: const RedirectionGestionProfile(),
        ),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/gestion_produits',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES PRODUITS',
          child: const RedirecationGestionProduit(),
        ),
        type: appsTransitionType.slideLeft,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/parametres',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'PARAMETRES',
          child: const RedirectionParametre(),
        ),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/categories_produits',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'CATEGORIES DES PRODUITS',
          child: const RedirectionCategorie(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/prix_unitaires',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES PRIX',
          child: const RedirectionGestionPrix(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/client',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION CLIENT',
          child: const RedirectionClient(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/gestion_magasins',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES MAGASINS',
          child: const RedirectionGestionMagasin(),
        ),
        type: appsTransitionType.slideLeft,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/ventes',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES VENTES',
          child: const RedirectionMesVentes(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/vendre',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'ECRAN DE VENTE',
          child: const RedirectionVendre(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/entree_en_stock',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES STOCKS',
          child: const RedirectionEntreeStock(),
        ),
        type: appsTransitionType.slideLeft,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/gestion_transfert',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'GESTION DES TRANSFERTS',
          child: const RedirectionTransfertProduit(),
        ),
        type: appsTransitionType.slideLeft,
        duration: const Duration(milliseconds: 600),
      ),
    ),
  GoRoute(
      path: '/transferts_en_attente',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'TRANSFERTS EN ATTENTE',
          child: const  RedirectionGestionTranfertsEnAttente(),
        ),
        type: appsTransitionType.zoomOut,
        duration: const Duration(milliseconds: 600),
      ),
    ),



   

    GoRoute(
      path: '/entreprise',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'INFORMATIONS ENTREPRISE',
          child: const RedirectionEntreprise(),
        ),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/centre_de_controle_produit',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'CENTRE DE CONTROLE DE PRODUITS',
          child: const RedirectionCentreDeControleProduits(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/statistiques',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'STATISTIQUES DE LA BOUTIQUE',
          child: const RedirectionStatistiques(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/ajustement_de_stock',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'AJUSTEMENT DE STOCK',
          child: const RedirectionAjustementStock(),
        ),
        type: appsTransitionType.slideLeft,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/arbre',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'ARBRE DES MAGASINS',
          child: const RedirectionArbre(),
        ),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/rapport_par_produit',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirection(
          title: 'RAPPORT PAR PRODUIT',
          child: const RedirectionRapportParProduit(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ), // =========================================================================
    // ROUTES SYSTÈME YEDIE
    // =========================================================================

    GoRoute(
      path: '/sorties_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'SORTIES YEDIE',
          child: RedirectionSortiesYedie(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/gestion_sorties_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'GESTION SORTIES',
          child: RedirectionGestionSortiesYedie(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/entrees_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'ENTREES YEDIE',
          child: RedirectionEntreeYedie(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/rapport_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'RAPPORT YEDIE',
          child: const RedirectionRapportYedie(),
        ),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/produits_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'PRODUITS YEDIE',
          child: const RedirectionProduitYedio(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/categories_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'CATEGORIES YEDIE',
          child: const RedirectionCategorieYedie(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/entreprise_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'ENTREPRISE YEDIE',
          child: const RedirectionEntrepriseYedie(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/parametre_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'PARAMETRE YEDIE',
          child: const RedirectionParametre(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/profil_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'PROFIL YEDIE',
          child: const RedirectionGestionProfile(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/infos_apps_yedie',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionYedie(
          title: 'INFOS ENTREPRISE YEDIE',
          child: const RedirectionEntreprise(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    // =========================================================================
    // ROUTES SYSTÈME COMMODITIES2 (COM2)
    // =========================================================================
  

    GoRoute(
      path: '/sorties_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'SORTIES COM2',
          child: const RedirectionSortiesCom2(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

     GoRoute(
      path: '/gestion_sorties_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'GESTION SORTIES COM 2',
          child: const  RedirectionGestionSortiesCom2(),
        ),
        type: appsTransitionType.slideUp,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/entrees_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'ENTREES COM2',
          child: const RedirectionEntreeCom2(),
        ),
        type: appsTransitionType.slideRight,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/rapport_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'RAPPORT COM2',
          child: const RedirectionRapportCom2(),
        ),
        type: appsTransitionType.fade,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/produits_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'PRODUITS COM2',
          child: const RedirectionProduitCom2(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/categories_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'CATEGORIES COM2',
          child: const RedirectionCategorieCom2(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/entreprise_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'ENTREPRISE COM2',
          child: const RedirectionEntreprise(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/parametre_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'PARAMETRE COM2',
          child: const RedirectionParametre(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/profil_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'PROFIL COM2',
          child: const RedirectionGestionProfile(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),

    GoRoute(
      path: '/infos_apps_commodities2',
      pageBuilder: (context, state) => appsPageTransitions.buildTransition(
        key: state.pageKey,
        child: GestionEcransParRedirectionCommodie2(
          title: 'INFOS ENTREPRISE COM2',
          child: const RedirectionEntreprise(),
        ),
        type: appsTransitionType.slideDown,
        duration: const Duration(milliseconds: 600),
      ),
    ),
  ],
);

// =========================================================================
// FONCTION DE REDIRECTION PAR RÔLE - MISE À JOUR COMPLÈTE
// =========================================================================
Future<String> getRedirectionRouteByRole(BuildContext context) async {
  final AuthService authService = AuthService();
  final ProfilService profilService = ProfilService();

  final userType = await authService.getCurrentUserType();
  print("Type d'utilisateur détecté: $userType");

  // Si c'est un admin GSSA, rediriger vers son écran dédié
  if (userType == AuthService.COLLECTION_ADMIN_GSSA) {
    return '/admin_gssa';
  }

  // Si c'est un utilisateur apps, vérifier son profil et ses rôles
  if (userType == AuthService.COLLECTION_apps_USERS) {
    final profileResult = await profilService.getCurrentUserProfile();

    if (profileResult['success'] == true && profileResult['data'] != null) {
      final userData = profileResult['data'];
      final roleFlags = userData['roleFlags'];

      print("Décision de redirection par rôle:");
      print("RoleFlags disponibles: $roleFlags");

      // =====================================================
      // REDIRECTION PAR ORDRE DE PRIORITÉ
      // =====================================================

      // 1. ADMIN - Accès total
      if (roleFlags['isAdmin'] == true) {
        print("Redirection admin vers /admin_dashboard");
        return '/rapport_par_produit';
      }

      // 2. GÉRANT SYSTÈME PRINCIPAL
      if (roleFlags['isGerant'] == true) {
        print("Redirection gérant vers /gerant_dashboard");
        return '/rapport_par_produit';
      }

      // 3. GÉRANT YEDIE
      if (roleFlags['isGerantMagasinRolesYedie'] == true) {
        print("Redirection gérant Yedie vers /ajustement_yedie");
        return '/categories_yedie';
      }

      // 4. GÉRANT COM2
      if (roleFlags['isGerantMagasinRolesUn'] == true) {
        print("Redirection gérant Com2 vers /ajustement_commodities2");
        return '/ajustement_commodities2';
      }

      // 5. CONTRÔLEUR
      if (roleFlags['isControleur'] == true) {
        print("Redirection contrôleur vers /centre_de_controle_produit");
        return '/centre_de_controle_produit';
      }

      // 6. RÔLES YEDIE SPÉCIALISÉS
      if (roleFlags['isRolesYedie'] == true) {
        print("Redirection utilisateur Yedie vers /produits_yedie");
        return '/categories_yedie';
      }

      if (roleFlags['isResponsableStockRolesYedie'] == true) {
        print("Redirection responsable stock Yedie vers /entrees_yedie");
        return '/categories_yedie';
      }

      if (roleFlags['isVendeurRolesYedie'] == true) {
        print("Redirection vendeur Yedie vers /sorties_yedie");
        return '/sorties_yedie';
      }

      if (roleFlags['isComptableRolesYedie'] == true) {
        print("Redirection comptable Yedie vers /rapport_yedie");
        return '/categories_yedie';
      }

      // 7. RÔLES COM2 SPÉCIALISÉS
      if (roleFlags['isRolesUn'] == true) {
        print("Redirection utilisateur Com2 vers /produits_commodities2");
        return '/produits_commodities2';
      }

      if (roleFlags['isResponsableStockRolesUn'] == true) {
        print("Redirection responsable stock Com2 vers /entrees_commodities2");
        return '/entrees_commodities2';
      }

      if (roleFlags['isVendeurRolesUn'] == true) {
        print("Redirection vendeur Com2 vers /sorties_commodities2");
        return '/sorties_commodities2';
      }

      if (roleFlags['isComptableRolesUn'] == true) {
        print("Redirection comptable Com2 vers /rapport_commodities2");
        return '/rapport_commodities2';
      }

      // 8. RÔLES SYSTÈME PRINCIPAL CLASSIQUES
      if (roleFlags['isVendeur'] == true || roleFlags['canSell'] == true) {
        print("Redirection vendeur vers /vendre");
        return '/vendre';
      }

      if (roleFlags['canManageStock'] == true) {
        print("Redirection gestionnaire stock vers /entree_en_stock");
        return '/entree_en_stock';
      }

      if (roleFlags['canManageTransfers'] == true) {
        print("Redirection gestionnaire transferts vers /gestion_transfert");
        return '/gestion_transfert';
      }

      if (roleFlags['canManageProducts'] == true) {
        print("Redirection gestionnaire produits vers /gestion_produits");
        return '/gestion_produits';
      }

      if (roleFlags['canManagePrices'] == true) {
        print("Redirection gestionnaire prix vers /prix_unitaires");
        return '/prix_unitaires';
      }

      if (roleFlags['canManageStores'] == true) {
        print("Redirection gestionnaire magasins vers /gestion_magasins");
        return '/gestion_magasins';
      }

      if (roleFlags['canManageAccounts'] == true) {
        print("Redirection gestionnaire comptes vers /gestion_utilisateurs");
        return '/gestion_utilisateurs';
      }

      // Par défaut, redirection vers l'accueil admin
      print(
          "Aucun rôle spécifique trouvé, redirection par défaut vers /accueil_admin");
      return '/accueil_admin';
    } else {
      print("Erreur lors de la récupération du profil ou profil vide");
    }
  }

  print("Type d'utilisateur non reconnu ou erreur, redirection vers /login");
  return '/login';
}


// =========================================================================
// MÉTHODE D'ASSISTANCE POUR REDIRIGER L'UTILISATEUR
// =========================================================================
void redirectUserByRole(BuildContext context) async {
  await Future.delayed(Duration(milliseconds: 100));
  final String redirectRoute = await getRedirectionRouteByRole(context);
  print("Route de redirection: $redirectRoute");
  if (context.mounted) {
    GoRouter.of(context).go(redirectRoute);
  }
}
