import 'package:flutter/material.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  bool matchNotifications = true;
  bool promotionalNotifications = false;
  bool soundEnabled = true;
  bool vibrationEnabled = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        title: const Text(
          'SETTINGS & SUPPORT',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _heading('NOTIFICATIONS'),
          _switchTile(
            'Match Notifications',
            'Get updates about your tournaments.',
            matchNotifications,
            (value) => setState(() => matchNotifications = value),
          ),
          _switchTile(
            'Promotional Notifications',
            'Receive news and announcements.',
            promotionalNotifications,
            (value) => setState(() => promotionalNotifications = value),
          ),
          const SizedBox(height: 22),

          _heading('APP PREFERENCES'),
          _switchTile(
            'Sound',
            'Enable app sounds.',
            soundEnabled,
            (value) => setState(() => soundEnabled = value),
          ),
          _switchTile(
            'Vibration',
            'Enable vibration feedback.',
            vibrationEnabled,
            (value) => setState(() => vibrationEnabled = value),
          ),
          const SizedBox(height: 22),

          _heading('SUPPORT'),
          _actionTile(
            Icons.help_outline,
            'Help Centre',
            'Find answers to common questions.',
            context,
          ),
          _actionTile(
            Icons.support_agent,
            'Contact Support',
            'Get help from our support team.',
            context,
          ),
          _actionTile(
            Icons.report_problem_outlined,
            'Report a Problem',
            'Tell us about an issue.',
            context,
          ),
          const SizedBox(height: 22),

          _heading('LEGAL'),
          _actionTile(
            Icons.privacy_tip_outlined,
            'Privacy Policy',
            'How your information is handled.',
            context,
          ),
          _actionTile(
            Icons.description_outlined,
            'Terms & Conditions',
            'Read the platform terms.',
            context,
          ),
          _actionTile(
            Icons.gavel,
            'Tournament Rules',
            'Read competition rules.',
            context,
          ),
          const SizedBox(height: 22),

          _heading('ABOUT'),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: Colors.white10),
            ),
            child: const Column(
              children: [
                Icon(
                  Icons.shield,
                  color: red,
                  size: 42,
                ),
                SizedBox(height: 10),
                Text(
                  'RKAAN ESPORTS',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 6),
                Text(
                  'Compete. Conquer. Become a Legend.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                  ),
                ),
                SizedBox(height: 13),
                Text(
                  'Version 1.0.0 • UI Preview',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 25),
        ],
      ),
    );
  }

  Widget _heading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(width: 4, height: 19, color: red),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w900,
              letterSpacing: 1,
            ),
          ),
        ],
      ),
    );
  }

  Widget _switchTile(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: SwitchListTile(
        activeColor: red,
        value: value,
        onChanged: onChanged,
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
      ),
    );
  }

  Widget _actionTile(
    IconData icon,
    String title,
    String subtitle,
    BuildContext context,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: ListTile(
        onTap: () {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('$title will be connected later.'),
            ),
          );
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
      ),
    );
  }
}
