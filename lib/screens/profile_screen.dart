import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  static void showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: card,
        content: Text(message),
      ),
    );
  }

  Future<void> editProfile(
    BuildContext context,
    User user,
    Map<String, dynamic> data,
  ) async {
    final nameController = TextEditingController(
      text: data['name'] ?? user.displayName ?? '',
    );
    final phoneController = TextEditingController(
      text: data['phone'] ?? '',
    );
    final bgmiController = TextEditingController(
      text: data['bgmiUsername'] ?? '',
    );
    final bgmiIdController = TextEditingController(
      text: data['bgmiCharacterId'] ?? '',
    );

    final formKey = GlobalKey<FormState>();

    await showDialog(
      context: context,
      builder: (dialogContext) {
        bool saving = false;

        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: card,
              title: const Text(
                'EDIT PROFILE',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 17,
                ),
              ),
              content: SingleChildScrollView(
                child: Form(
                  key: formKey,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _editField(
                        nameController,
                        'Full Name',
                        Icons.person_outline,
                        (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter your name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _editField(
                        phoneController,
                        'Mobile Number',
                        Icons.phone_android,
                        (value) {
                          if (value == null ||
                              !RegExp(r'^[6-9][0-9]{9}$')
                                  .hasMatch(value.trim())) {
                            return 'Enter a valid 10-digit number';
                          }
                          return null;
                        },
                        keyboardType: TextInputType.phone,
                      ),
                      const SizedBox(height: 14),
                      _editField(
                        bgmiController,
                        'BGMI Username',
                        Icons.sports_esports,
                        (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Enter your BGMI username';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      _editField(
                        bgmiIdController,
                        'BGMI Character ID',
                        Icons.tag,
                        (value) {
                          if (value == null ||
                              !RegExp(r'^\d{5,20}$')
                                  .hasMatch(value.trim())) {
                            return 'Enter a valid Character ID';
                          }
                          return null;
                        },
                        keyboardType: TextInputType.number,
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving
                      ? null
                      : () => Navigator.pop(dialogContext),
                  child: const Text(
                    'CANCEL',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                ElevatedButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!formKey.currentState!.validate()) {
                            return;
                          }

                          setDialogState(() => saving = true);

                          try {
                            final newName = nameController.text.trim();

                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(user.uid)
                                .set({
                              'name': newName,
                              'fullName': newName,
                              'email': user.email ?? '',
                              'phone': phoneController.text.trim(),
                              'bgmiUsername': bgmiController.text.trim(),
                              'bgmiCharacterId':
                                  bgmiIdController.text.trim(),
                              'updatedAt': FieldValue.serverTimestamp(),
                            }, SetOptions(merge: true));

                            await user.updateDisplayName(newName);

                            if (dialogContext.mounted) {
                              Navigator.pop(dialogContext);
                            }

                            if (context.mounted) {
                              showMessage(
                                context,
                                'Profile updated successfully!',
                              );
                            }
                          } catch (e) {
                            setDialogState(() => saving = false);

                            if (dialogContext.mounted) {
                              showMessage(
                                dialogContext,
                                'Could not save profile: $e',
                              );
                            }
                          }
                        },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: red,
                    foregroundColor: Colors.white,
                  ),
                  child: saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text('SAVE CHANGES'),
                ),
              ],
            );
          },
        );
      },
    );

    nameController.dispose();
    phoneController.dispose();
    bgmiController.dispose();
    bgmiIdController.dispose();
  }

  static Widget _editField(
    TextEditingController controller,
    String label,
    IconData icon,
    String? Function(String?) validator, {
    TextInputType keyboardType = TextInputType.text,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white70),
        prefixIcon: Icon(icon, color: red, size: 20),
        filled: true,
        fillColor: const Color(0xFF101014),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(11),
          borderSide: const BorderSide(color: red),
        ),
      ),
    );
  }

  Future<void> logout(BuildContext context) async {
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
    } catch (_) {
      if (context.mounted) {
        showMessage(context, 'Could not logout. Please try again.');
      }
    }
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

        final email = data['email'] ?? user.email ?? 'Not added';
        final phone = data['phone'] ?? 'Not added';
        final bgmiUsername = data['bgmiUsername'] ?? 'Not linked';
        final bgmiId = data['bgmiCharacterId'] ?? 'Not linked';

        final playerId =
            'RKAAN-${user.uid.substring(0, 8).toUpperCase()}';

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
                    onPressed: () => editProfile(context, user, data),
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
              border: Border.all(color: Colors.white70, width: 2),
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
        Container(width: 4, height: 19, color: red),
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
        if (title == 'Edit Profile') {
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            FirebaseFirestore.instance
                .collection('users')
                .doc(user.uid)
                .get()
                .then((document) {
              if (context.mounted) {
                editProfile(context, user, document.data() ?? {});
              }
            });
          }
        } else {
          showMessage(context, '$title will be available later.');
        }
      },
      leading: Icon(icon, color: red),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 10,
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
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'CANCEL',
                    style: TextStyle(color: Colors.white70),
                  ),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    logout(context);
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
        icon: const Icon(Icons.logout, color: red),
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
          Icon(icon, color: const Color(0xFFE50914), size: 19),
          const SizedBox(width: 12),
          Expanded(          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value.isEmpty ? 'Not added' : value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
  }
}
