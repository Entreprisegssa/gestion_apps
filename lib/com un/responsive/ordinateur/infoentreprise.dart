import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class CompanyInfoScreenordi extends StatefulWidget {
  const CompanyInfoScreenordi({super.key});

  @override
  _CompanyInfoScreenordiState createState() => _CompanyInfoScreenordiState();
}

class _CompanyInfoScreenordiState extends State<CompanyInfoScreenordi>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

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
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: const [
            Tab(icon: Icon(Icons.info_outline), text: 'À propos'),
            Tab(icon: Icon(Icons.work_outline), text: 'Services'),
          ],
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
        child: TabBarView(
          controller: _tabController,
          children: [
            const AboutTab(),
            ServicesTab(),
          ],
        ),
      ),
    );
  }
}

class AboutTab extends StatelessWidget {
  const AboutTab({super.key});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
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
          _buildSectionCard(
            context,
            title: 'Siège',
            content:
                'ABIDJAN / PORT BOUET, Zone Industrielle de Vridi, rue pointe aux fumeurs 15 BP 552 Abidjan 15, Côte d\'Ivoire',
            icon: Icons.support_agent,
            color: AppColors.vert,
          ),
          const SizedBox(height: 16),
          _buildStatsContainer(),
        ],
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
                    // ignore: deprecated_member_use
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
}

class ServicesTab extends StatelessWidget {
  final List<Map<String, dynamic>> services = [
    {
      'title': 'LA COMMERCIALISATION',
      'description':
          'Nous mettons un point d’honneur au soutien technique aux exploitants, afin de les aider à optimiser leur rentabilité d’une manière durable.',
      'icon': Icons.business_center,
      'color': Colors.blue,
    },
    {
      'title': 'TRANSPORT ET LOGISTIQUE',
      'description':
          'Les activités dans les plantations et des usines n’auront de sens que si la production arrive sur les marchés et aussi que tous les acteurs arrivent à se procurer des biens.',
      'icon': Icons.train,
      'color': AppColors.vert,
    },
  ];

  ServicesTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: services.length,
      itemBuilder: (context, index) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: _buildServiceCard(services[index], context),
        );
      },
    );
  }

  Widget _buildServiceCard(Map<String, dynamic> service, BuildContext context) {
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
              service['color'].withOpacity(0.1),
              service['color'].withOpacity(0.05),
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
                  color: service['color'].withOpacity(0.2),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  service['icon'],
                  color: service['color'],
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      service['title'],
                      style: Theme.of(context)
                          .textTheme
                          .titleLarge
                          ?.copyWith(color: service['color']),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      service['description'],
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
