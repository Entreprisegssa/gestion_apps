import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/redirection_admin_gssa.dart';
import 'package:gestion_apps/authentification/inscription.dart';
import 'package:gestion_apps/variable/couleur.dart' show AppColors;

class InscriptionappsPhone extends StatefulWidget {
  final String superAdminUid;
  final String superAdminName;
  const InscriptionappsPhone(
      {super.key, required this.superAdminUid, required this.superAdminName});

  @override
  State<InscriptionappsPhone> createState() => _InscriptionappsPhoneState();
}

class _InscriptionappsPhoneState extends State<InscriptionappsPhone> {
  final _nomController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isPasswordVisible = false;
  bool _isLoading = false;

  // Stream pour la liste des utilisateurs
  final Stream<QuerySnapshot> _usersStream =
      FirebaseFirestore.instance.collection('appsusers').snapshots();
  // Fonction pour afficher le dialogue de confirmation de suppression
  void _showDeleteConfirmationDialog(
      BuildContext context, String userId, String userName) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Voulez-vous vraiment supprimer $userName ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              setState(() => _isLoading = true);

              // Créez une instance de UserRegistrationService ici si ce n'est pas déjà fait
              final userService = UserRegistrationService(
                collectionPath: 'appsusers',
              );

              try {
                // Ajoutez la méthode deleteUser à votre service
                // await userService.deleteUser(userId);

                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Utilisateur supprimé avec succès'),
                    backgroundColor: Colors.green,
                  ),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la suppression: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              } finally {
                setState(() => _isLoading = false);
              }
            },
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

// Fonction pour afficher le dialogue de mise à jour du mot de passe
  void _showPasswordUpdateDialog(
      BuildContext context, String userId, String userName) {
    final newPasswordController = TextEditingController();
    final confirmPasswordController = TextEditingController();
    bool passwordsMatch = true;

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Modifier le mot de passe de $userName'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Nouveau mot de passe',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: confirmPasswordController,
                obscureText: true,
                decoration: InputDecoration(
                  labelText: 'Confirmer le mot de passe',
                  border: const OutlineInputBorder(),
                  errorText: passwordsMatch
                      ? null
                      : 'Les mots de passe ne correspondent pas',
                ),
                onChanged: (value) {
                  setDialogState(() {
                    passwordsMatch = value == newPasswordController.text;
                  });
                },
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
            TextButton(
              onPressed: () async {
                if (newPasswordController.text.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Veuillez entrer un mot de passe'),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                if (newPasswordController.text !=
                    confirmPasswordController.text) {
                  setDialogState(() {
                    passwordsMatch = false;
                  });
                  return;
                }

                Navigator.pop(context);
                setState(() => _isLoading = true);

                // Créez une instance de UserRegistrationService
                final userService = UserRegistrationService(
                  collectionPath: 'appsusers',
                );

                try {
                  // Utilisez la méthode updateUserPassword que vous avez créée
                  await userService.updateUserPassword(
                    userId: userId,
                    newPassword: newPasswordController.text,
                  );

                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Mot de passe mis à jour avec succès'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la mise à jour: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                } finally {
                  setState(() => _isLoading = false);
                }
              },
              child: const Text('Mettre à jour'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.blanc),
          onPressed: () {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (context) => RedirectionAdminGssa(),
            ));
          },
        ),
        title: const Text(
          'Inscription apps',
          style: TextStyle(color: AppColors.blanc),
        ),
        backgroundColor: AppColors.vert,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              children: [
                // Formulaire d'inscription
                Container(
                  margin: const EdgeInsets.all(10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.grey.withOpacity(0.2),
                        spreadRadius: 2,
                        blurRadius: 5,
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Nouveau compte',
                        style: TextStyle(
                          fontSize: 25,
                          fontWeight: FontWeight.bold,
                          color: AppColors.vert,
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Champ Nom
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.vert,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _nomController,
                                decoration: const InputDecoration(
                                  hintText: 'Nom complet',
                                  hintStyle: TextStyle(
                                    fontSize: 20,
                                    color: Colors.grey,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Champ Téléphone
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 09,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.vert,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Text(
                                '+225',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 17,
                                ),
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                decoration: const InputDecoration(
                                  hintText: 'Numéro de telephone',
                                  hintStyle: TextStyle(
                                    fontSize: 20,
                                    color: Colors.grey,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: EdgeInsets.symmetric(
                                    horizontal: 15,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Champ Mot de passe
                      Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 13,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.vert,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: const Icon(
                                Icons.lock,
                                color: Colors.white,
                                size: 20,
                              ),
                            ),
                            Expanded(
                              child: TextField(
                                controller: _passwordController,
                                obscureText: !_isPasswordVisible,
                                decoration: InputDecoration(
                                  hintText: 'Mot de passe',
                                  hintStyle: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 20,
                                  ),
                                  border: InputBorder.none,
                                  contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 15, vertical: 10),
                                  suffixIcon: IconButton(
                                    icon: Icon(
                                      _isPasswordVisible
                                          ? Icons.visibility
                                          : Icons.visibility_off,
                                      color: AppColors.gris,
                                    ),
                                    onPressed: () {
                                      setState(() {
                                        _isPasswordVisible =
                                            !_isPasswordVisible;
                                      });
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 32),

                      // Bouton d'inscription
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.gris,
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                        onPressed: () async {
                          // Dans votre widget
                          final userRegistrationService = UserRegistrationService(
                              collectionPath:
                                  'appsusers' // ou FirebasePaths.usersCollection si vous utilisez une constante
                              );

                          try {
                            final result =
                                await userRegistrationService.registerUser(
                              phone: _phoneController.text,
                              password: _passwordController.text,
                              name: _nomController.text,
                              role: ['admin'],
                              additionalData: {
                                'createdBy': {
                                  'uid': widget.superAdminUid,
                                  'name': widget.superAdminName,
                                }
                              },
                            );

                            if (result == null) {
                              // Succès
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('Inscription réussie !'),
                                  backgroundColor: Colors.green,
                                ),
                              );
                              // Réinitialiser les champs
                              _nomController.clear();
                              _phoneController.clear();
                              _passwordController.clear();
                            } else {
                              // Erreur
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(result.toString()),
                                  backgroundColor: Colors.red,
                                ),
                              );
                            }
                          } catch (e) {
                            print('Erreur dans onPressed: $e');
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('Erreur inattendue: $e'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          }
                        },
                        child: const Text(
                          'Enregistrer',
                          style: TextStyle(
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Liste des inscrits
                SizedBox(
                  height: 500,
                  child: Container(
                    margin: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.2),
                          spreadRadius: 2,
                          blurRadius: 5,
                        ),
                      ],
                    ),
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _usersStream,
                      builder: (context, snapshot) {
                        if (snapshot.hasError) {
                          return const Center(
                              child: Text('Une erreur est survenue'));
                        }
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }

                        return ListView(
                          children: snapshot.data!.docs.map((doc) {
                            Map<String, dynamic> data =
                                doc.data() as Map<String, dynamic>;
                            String userId = doc.id;

                            return Container(
                              decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border(
                                      bottom: BorderSide(
                                          width: 1,
                                          color:
                                              AppColors.gris.withOpacity(0.3)),
                                      top: BorderSide(
                                          width: 1,
                                          color: AppColors.gris
                                              .withOpacity(0.3)))),
                              child: ListTile(
                                leading: const Icon(Icons.person),
                                title: Text(
                                  data['nom'] ?? '',
                                  style: TextStyle(fontSize: 14),
                                ),
                                subtitle: Text(data['telephone'] ?? '',
                                    style: TextStyle(fontSize: 12)),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    // Icône pour modifier le mot de passe
                                    IconButton(
                                      icon: const Icon(Icons.lock_reset,
                                          color: AppColors.vert),
                                      tooltip: 'Modifier le mot de passe',
                                      onPressed: () {
                                        _showPasswordUpdateDialog(
                                            context,
                                            userId,
                                            data['nom'] ?? 'Utilisateur');
                                      },
                                    ),
                                    // Icône pour supprimer l'utilisateur
                                    IconButton(
                                      icon: Icon(Icons.delete,
                                          color: AppColors.orange),
                                      tooltip: 'Supprimer l\'utilisateur',
                                      onPressed: () {
                                        _showDeleteConfirmationDialog(
                                            context,
                                            userId,
                                            data['nom'] ?? 'Utilisateur');
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        );
                      },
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

  @override
  void dispose() {
    _nomController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
