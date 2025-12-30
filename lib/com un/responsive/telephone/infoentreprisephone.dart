// ignore_for_file: unused_field, library_private_types_in_public_api

import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class CompanyInfoScreenphone extends StatefulWidget {
  const CompanyInfoScreenphone({super.key});

  @override
  _CompanyInfoScreenphoneState createState() => _CompanyInfoScreenphoneState();
}

class _CompanyInfoScreenphoneState extends State<CompanyInfoScreenphone> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notre Entreprise',
            style: TextStyle(color: Colors.white)),
        centerTitle: true,
        flexibleSpace: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.orange,
                AppColors.orange,
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.white, Color(0xFFE3F2FD)],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // Section À propos
              _buildSectionCard(
                context,
                title: 'Qui sommes-nous ?',
                content:
                    'Dans le secteur de l’agriculture en Côte d’Ivoire et en région Afrique de l’Ouest, apps COMMODITIES importe et fourni des fertilisants (BIO et Chimique) de haute qualité pour tout type d’exploitation.',
                icon: Icons.history,
                color: AppColors.orange,
              ),
              const SizedBox(height: 16),
              _buildSectionCard(
                context,
                title: 'Notre activité',
                content:
                    'Grâce à l’expérience de son personnel et à la pratique du terrain, apps COMMODITIES apporte un panel de solutions dans divers secteurs d’activités.',
                icon: Icons.flag,
                color: AppColors.vert,
              ),
              const SizedBox(height: 16),
              _buildServiceCard(
                context,
                title: 'Siège',
                description:
                    'ABIDJAN / PORT BOUET, Zone Industrielle de Vridi, rue pointe aux fumeurs 15 BP 552 Abidjan 15, Côte d\'Ivoire',
                icon: Icons.support_agent,
                color: AppColors.orange,
              ),
              const SizedBox(height: 16),
              _buildStatsContainer(),

              // Section Services
              const SizedBox(height: 24),
              Text(
                'Nos Services',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.orange,
                ),
              ),
              const SizedBox(height: 16),
              _buildServiceCard(
                context,
                title: 'LA COMMERCIALISATION',
                description:
                    'Nous mettons un point d’honneur au soutien technique aux exploitants, afin de les aider à optimiser leur rentabilité d’une manière durable.',
                icon: Icons.business_center,
                color: Colors.blue,
              ),
              const SizedBox(height: 16),
              _buildServiceCard(
                context,
                title: 'TRANSPORT ET LOGISTIQUE',
                description:
                    'Les activités dans les plantations et des usines n’auront de sens que si la production arrive sur les marchés et aussi que tous les acteurs arrivent à se procurer des biens.',
                icon: Icons.train,
                color: AppColors.vert,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard(BuildContext context,
      {required String title,
      required String content,
      required IconData icon,
      required Color color}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.2),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: color),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: color,
                        fontWeight: FontWeight.bold,
                      ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              content,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 15,
                    height: 1.5,
                  ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsContainer() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(12),
        gradient: const LinearGradient(
          colors: [
            AppColors.vert,
            AppColors.vert,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Column(
        children: [
          const Text(
            'Nos Chiffres',
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatItem('10+', 'Années d\'expérience'),
              _buildStatItem('200+', 'Clients satisfaits'),
              _buildStatItem('50+', 'Projets réalisés'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildServiceCard(BuildContext context,
      {required String title,
      required String description,
      required IconData icon,
      required Color color}) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              color.withOpacity(0.1),
              color.withOpacity(0.05),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: color),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontSize: 14,
                            height: 1.4,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
