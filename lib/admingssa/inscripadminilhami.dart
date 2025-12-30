import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class SignAdminUpPage extends StatefulWidget {
  final String superAdminUid;
  final String superAdminName;

  const SignAdminUpPage({
    super.key,
    required this.superAdminUid,
    required this.superAdminName,
  });

  @override
  State<SignAdminUpPage> createState() => _SignAdminUpPageState();
}

class _SignAdminUpPageState extends State<SignAdminUpPage> {
  bool _isPasswordVisible = false;
  bool _isLoading = false;
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();

  static const String _phonePrefix = '+225';

  String _getEmailFromPhone(String phone) {
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    return '$cleanPhone@gestion-apps.com';
  }

  bool _isValidPhone(String phone) {
    final phoneRegex = RegExp(r'^\d{10}$');
    final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');
    return phoneRegex.hasMatch(cleanPhone);
  }

  Future<void> _handleSignUp() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);

    try {
      final email = _getEmailFromPhone(_phoneController.text);
      final userCredential =
          await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email,
        password: _passwordController.text,
      );

      final user = userCredential.user;
      if (user == null) throw Exception('User creation failed');

      await user.updateDisplayName(_nameController.text);

      await FirebaseFirestore.instance
          .collection('adminapps')
          .doc(user.uid)
          .set({
        'name': _nameController.text,
        'phone': '$_phonePrefix${_phoneController.text}',
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'role': 'admin',
        'status': 'active',
        'createdBy': {
          'uid': widget.superAdminUid,
          'name': widget.superAdminName,
        }
      });

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Compte administrateur créé avec succès!'),
          backgroundColor: Colors.green,
        ),
      );

      Navigator.of(context).pushReplacementNamed('/home');
    } on FirebaseAuthException catch (e) {
      final message = _getAuthErrorMessage(e.code);
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor: Colors.red,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Une erreur est survenue: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  String _getAuthErrorMessage(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Ce numéro est déjà utilisé';
      case 'weak-password':
        return 'Le mot de passe est trop faible';
      default:
        return 'Une erreur est survenue. Veuillez réessayer.';
    }
  }

  Widget _buildInputField({
    required Widget prefix,
    required String hintText,
    required TextEditingController controller,
    TextInputType? keyboardType,
    bool isPassword = false,
    String? Function(String?)? validator,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.blanc,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 13,
            ),
            decoration: BoxDecoration(
              color: AppColors.orange,
              borderRadius: BorderRadius.circular(8),
            ),
            child: prefix,
          ),
          Expanded(
            child: TextFormField(
              controller: controller,
              keyboardType: keyboardType,
              obscureText: isPassword && !_isPasswordVisible,
              validator: validator,
              decoration: InputDecoration(
                hintText: hintText,
                hintStyle: const TextStyle(color: Colors.grey),
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(horizontal: 15),
                suffixIcon: isPassword
                    ? IconButton(
                        icon: Icon(
                          _isPasswordVisible
                              ? Icons.visibility
                              : Icons.visibility_off,
                          color: AppColors.gris,
                        ),
                        onPressed: () {
                          setState(() {
                            _isPasswordVisible = !_isPasswordVisible;
                          });
                        },
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('adminapps').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(child: Text('Erreur: ${snapshot.error}'));
        }

        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Center(child: Text('Aucun administrateur trouvé.'));
        }

        final admins = snapshot.data!.docs;

        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columns: const [
              DataColumn(label: Text('Nom')),
              DataColumn(label: Text('Téléphone')),
              DataColumn(label: Text('Email')),
              DataColumn(label: Text('Statut')),
              DataColumn(label: Text('Créé par')),
              DataColumn(label: Text('Modifier')),
              DataColumn(label: Text('Supprimer')),
              DataColumn(label: Text('Désactiver')),
            ],
            rows: admins.map((admin) {
              final data = admin.data() as Map<String, dynamic>;
              final isActive = data['status'] == 'active';

              return DataRow(cells: [
                DataCell(Text(data['name'] ?? 'N/A')),
                DataCell(Text(data['phone'] ?? 'N/A')),
                DataCell(Text(data['email'] ?? 'N/A')),
                DataCell(Text(data['status'] ?? 'N/A')),
                DataCell(Text(data['createdBy']?['name'] ?? 'N/A')),
                DataCell(IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () {
                    // Afficher une boîte de dialogue de modification
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Modifier l\'administrateur'),
                        content: const Text('Fonctionnalité à implémenter'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Fermer'),
                          ),
                        ],
                      ),
                    );
                  },
                )),
                DataCell(IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    // Afficher une confirmation de suppression
                    showDialog(
                      context: context,
                      builder: (context) => AlertDialog(
                        title: const Text('Confirmer la suppression'),
                        content: const Text(
                            'Voulez-vous vraiment supprimer cet administrateur ?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Annuler'),
                          ),
                          TextButton(
                            onPressed: () {
                              // Supprimer l'administrateur
                              FirebaseFirestore.instance
                                  .collection('adminapps')
                                  .doc(admin.id)
                                  .delete()
                                  .then((_) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                        'Administrateur supprimé avec succès'),
                                    backgroundColor: Colors.green,
                                  ),
                                );
                              }).catchError((error) {
                                Navigator.pop(context);
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                        'Erreur lors de la suppression: $error'),
                                    backgroundColor: Colors.red,
                                  ),
                                );
                              });
                            },
                            child: const Text('Supprimer',
                                style: TextStyle(color: Colors.red)),
                          ),
                        ],
                      ),
                    );
                  },
                )),
                DataCell(IconButton(
                  icon: Icon(
                    isActive ? Icons.toggle_on : Icons.toggle_off,
                    color: isActive ? Colors.green : Colors.grey,
                  ),
                  onPressed: () {
                    // Mettre à jour le statut de l'administrateur
                    FirebaseFirestore.instance
                        .collection('adminapps')
                        .doc(admin.id)
                        .update({
                      'status': isActive ? 'inactive' : 'active',
                    }).then((_) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            isActive
                                ? 'Administrateur désactivé'
                                : 'Administrateur activé',
                          ),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }).catchError((error) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content:
                              Text('Erreur lors de la mise à jour: $error'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    });
                  },
                )),
              ]);
            }).toList(),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back, color: AppColors.orange),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              image: DecorationImage(
                image: AssetImage("assets/images/back.png"),
                fit: BoxFit.cover,
              ),
            ),
          ),
          SingleChildScrollView(
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SizedBox(height: 20),
                      Image.asset(
                        'assets/images/ilhami.png',
                        height: 80,
                        fit: BoxFit.contain,
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'CRÉER UN COMPTE ADMINISTRATEUR',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.green[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.green),
                        ),
                        child: Column(
                          children: [
                            _buildInputField(
                              prefix: const Icon(
                                Icons.person,
                                color: Colors.white,
                                size: 20,
                              ),
                              hintText: 'Nom complet',
                              controller: _nameController,
                              validator: (value) {
                                if (value?.isEmpty ?? true) {
                                  return 'Veuillez entrer un nom';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            _buildInputField(
                              prefix: const Text(
                                '+225',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              hintText: 'Numéro de téléphone',
                              controller: _phoneController,
                              keyboardType: TextInputType.phone,
                              validator: (value) {
                                if (!_isValidPhone(value ?? '')) {
                                  return 'Numéro de téléphone invalide';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 20),
                            _buildInputField(
                              prefix: const Icon(
                                Icons.lock,
                                color: Colors.white,
                                size: 20,
                              ),
                              hintText: 'Mot de passe',
                              controller: _passwordController,
                              isPassword: true,
                              validator: (value) {
                                if ((value?.length ?? 0) < 6) {
                                  return 'Le mot de passe doit contenir au moins 6 caractères';
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 30),
                            ElevatedButton(
                              onPressed: _isLoading ? null : _handleSignUp,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppColors.orange,
                                padding: const EdgeInsets.symmetric(
                                  vertical: 16,
                                  horizontal: 80,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              child: _isLoading
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text(
                                      'S\'INSCRIRE',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.blanc,
                                      ),
                                    ),
                            ),
                            const SizedBox(height: 20),
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: RichText(
                                text: TextSpan(
                                  text: 'Vous avez déjà un compte ? ',
                                  style: const TextStyle(
                                    color: Colors.grey,
                                    fontSize: 14,
                                  ),
                                  children: [
                                    TextSpan(
                                      text: 'Se connecter',
                                      style: TextStyle(
                                        color: AppColors.orange,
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
                      const SizedBox(height: 40),
                      const Text(
                        'Liste des Administrateurs',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: Colors.black,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 20),
                      _buildAdminList(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}
