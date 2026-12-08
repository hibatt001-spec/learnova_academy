
import 'package:flutter/material.dart';

class AboutView extends StatelessWidget {
  const AboutView({super.key});

  static const Color primaryBlue = Color(0xFF2586C8);
  static const Color turquoise = Color(0xFF36C6C0);
  static const Color cream = Color(0xFFFFFDF7);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        title: const Text(
          'À propos',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: cream,
        foregroundColor: const Color(0xFF26364A),
        elevation: 0,
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Logo et nom
           // Logo et nom
            const SizedBox(height: 15),

            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: Image.asset(
                  'assets/images/my_logo.png',
                  width: 100,
                  height: 100,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Learnova Academy',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF33B5B5),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Learn Smarter, Achieve More.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: Colors.blueGrey,
              ),
            ),
            const SizedBox(height: 15),

            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: turquoise.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Version 1.0.0',
                  style: TextStyle(
                    color: primaryBlue,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            // À propos
            _sectionCard(
              icon: Icons.info_outline_rounded,
              title: 'À propos de nous',
              description:
                  'Learnova Academy est une plateforme éducative '
                  'intelligente qui rend l’apprentissage plus simple, '
                  'interactif et accessible grâce à l’intelligence artificielle.',
            ),

            // Mission
            _sectionCard(
              icon: Icons.flag_outlined,
              title: 'Notre mission',
              description:
                  'Accompagner chaque apprenant avec des cours '
                  'personnalisés, des professeurs virtuels intelligents '
                  'et des outils pédagogiques interactifs.',
            ),

            // Fonctionnalités
            _sectionCard(
              icon: Icons.auto_awesome_rounded,
              title: 'Nos fonctionnalités',
              description:
                  '• Cours et leçons interactifs\n'
                  '• Professeurs virtuels IA\n'
                  '• Vidéos pédagogiques\n'
                  '• Exercices et corrections intelligentes\n'
                  '• Apprentissage personnalisé',
            ),

            
            const SizedBox(height: 15),

            // Contact & Support
            Card(
              margin: const EdgeInsets.only(bottom: 15),
              elevation: 0,
              color: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: Colors.grey.shade100),
              ),
              child: Column(
                children: [
                  const ListTile(
                    dense: true,
                    visualDensity: VisualDensity(vertical: -2),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 2,
                    ),
                    leading: Icon(
                      Icons.email_outlined,
                      color: Colors.grey,
                      size: 19,
                    ),
                    title: Text(
                      'Email',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    subtitle: Text(
                      'your-email@example.com',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),

                  Divider(
                    height: 1,
                    indent: 45,
                    endIndent: 13,
                    color: Colors.grey.shade200,
                  ),

                  const ListTile(
                    dense: true,
                    visualDensity: VisualDensity(vertical: -2),
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 2,
                    ),
                    leading: Icon(
                      Icons.phone_outlined,
                      color: Colors.grey,
                      size: 19,
                    ),
                    title: Text(
                      'Téléphone',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey,
                      ),
                    ),
                    subtitle: Text(
                      '+216 XX XXX XXX',
                      style: TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              'Made with ♥ for better learning.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.blueGrey,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              '© 2026 Learnova Academy',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  static Widget _sectionCard({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: primaryBlue, size: 24),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF26364A),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              description,
              style: const TextStyle(
                fontSize: 14,
                height: 1.6,
                color: Colors.blueGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
