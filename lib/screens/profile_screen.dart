
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();

      if (!context.mounted) return;

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => const LoginScreen(),
        ),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      _showMessage(context, 'Could not logout. Please try again.');
    }
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: card,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(
          child: Text('Please login to view your profile.'),
        ),
      );
    }

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};

        final name = (data['name'] as String?)?.trim().isNotEmpty == true
            ? (data['name'] as String).trim()
            : user.displayName ?? 'Player';

        final email = (data['email'] as String?) ??
            user.email ??
            'Not added';

        final phone = (data['phone'] as String?)?.trim().isNotEmpty == true
            ? (data['phone'] as String).trim()
            : 'Not added';

        final bgmiUsername =
            (data['bgmiUsername'] as String?) ?? 'Not linked';

        final bgmiId = (data['bgmiCharacterId'] as String?) ??
            'Not linked';

        final playerId = 'RKAAN-${user.uid.substring(0, 8).toUpperCase()}';

        if (snapshot.hasError) {
          return const Scaffold(
            backgroundColor: background,
            body: Center(
              child: Text('Could not load your profile.'),
            ),
          );
        }

        return Scaffold(
          backgroundColor: background,
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    onPressed: () {
                      _showMessage(
                        context,
                        'Profile editing will be enabled next.',
                      );
                    },
                    icon: const Icon(
                      Icons.edit_outlined,
                      color: Colors.white,
                    ),
                  ),
                ),

                _profileHeader(name, playerId),

                const SizedBox(height: 25),

                _sectionTitle('PLAYER INFORMATION'),

                const SizedBox(height: 12),

                _infoCard(
                  name: name,
                  phone: phone,
                  bgmiUsername: bgmiUsername,
                  bgmiId: bgmiId,
                  email: email,
                ),

                const SizedBox(height: 25),

                _sectionTitle('ACCOUNT SETTINGS'),

                const SizedBox(height: 12),

                _settingsList(context),

                const SizedBox(height: 25),

                _logoutButton(context),

                const SizedBox(height: 25),

                const Text(
                  'RKAAN ESPORTS • PLAYER PROFILE',
                  style: TextStyle(
                    color: Colors.white30,
                    fontSize: 10,
                    letterSpacing: 1.2,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _profileHeader(String name, String playerId) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF8F0B16),
            Color(0xFF32080C),
            Color(0xFF171717),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: red.withOpacity(0.5)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white70,
                width: 2,
              ),
            ),
            child: const CircleAvatar(
              radius: 43,
              backgroundColor: Color(0xFF222222),
              child: Icon(
                Icons.person,
                size: 48,
                color: Colors.white70,
              ),
            ),
          ),

          const SizedBox(height: 14),

          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 6),

          SelectableText(
            playerId,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 10,
              letterSpacing: 1,
            ),
          ),

          const SizedBox(height: 15),

          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 15,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.black26,
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'ROOKIE PLAYER',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 19,
          color: red,
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 13,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _infoCard({
    required String name,
    required String phone,
    required String bgmiUsername,
    required String bgmiId,
    required String email,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          _ProfileInfoRow(
            icon: Icons.person_outline,
            label: 'Full Name',
            value: name,
          ),
          _ProfileInfoRow(
            icon: Icons.phone_android,
            label: 'Mobile Number',
            value: phone,
          ),
          _ProfileInfoRow(
            icon: Icons.sports_esports,
            label: 'BGMI Username',
            value: bgmiUsername,
          ),
          _ProfileInfoRow(
            icon: Icons.tag,
            label: 'BGMI Character ID',
            value: bgmiId,
          ),
          _ProfileInfoRow(
            icon: Icons.email_outlined,
            label: 'Email Address',
            value: email,
          ),
        ],
      ),
    );
  }

  Widget _settingsList(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(
        children: [
          _settingTile(
            context,
            Icons.edit_outlined,
            'Edit Profile',
            'Update your player information',
          ),
          _settingTile(
            context,
            Icons.lock_outline,
            'Change Password',
            'Manage your account password',
          ),
          _settingTile(
            context,
            Icons.notifications_none,
            'Notifications',
            'Manage match alerts',
          ),
          _settingTile(
            context,
            Icons.help_outline,
            'Help & Support',
            'Get assistance',
          ),
          _settingTile(
            context,
            Icons.privacy_tip_outlined,
            'Privacy Policy',
            'Read our privacy information',
          ),
          _settingTile(
            context,
            Icons.description_outlined,
            'Terms & Conditions',
            'Read platform terms',
          ),
        ],
      ),
    );
  }

  Widget _settingTile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
  ) {
    return ListTile(
      onTap: () {
        _showMessage(
          context,
          '$title will be available later.',
        );
      },
      leading: const Icon(
        Icons.circle,
        color: Colors.transparent,
        size: 0,
      ),
      title: Row(
        children: [
          Icon(icon, color: red, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
      subtitle: Padding(
        padding: const EdgeInsets.only(left: 33),
        child: Text(
          subtitle,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10,
          ),
        ),
      ),
      trailing: const Icon(
        Icons.chevron_right,
        color: Colors.white38,
      ),
    );
  }

  Widget _logoutButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: OutlinedButton.icon(
        onPressed: () {
          showDialog(
            context: context,
            builder: (dialogContext) => AlertDialog(
              backgroundColor: card,
              title: const Text('Logout'),
              content: const Text('Do you want to logout?'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    'CANCEL',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _logout(context);
                  },
                  child: const Text(
                    'LOGOUT',
                    style: TextStyle(color: red),
                  ),
                ),
              ],
            ),
          );
        },
        icon: const Icon(
          Icons.logout,
          color: red,
        ),
        label: const Text(
          'LOGOUT',
          style: TextStyle(
            color: red,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        style: OutlinedButton.styleFrom(
          side: const BorderSide(color: red),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
      ),
    );
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 17),
      child: Row(
        children: [
          const SizedBox(
            width: 19,
            child: Icon(
              Icons.circle,
              color: Colors.transparent,
              size: 0,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
            ),
          ),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
