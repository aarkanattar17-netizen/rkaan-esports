import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:url_launcher/url_launcher.dart';

import 'tournament_screen.dart';
import 'my_matches_screen.dart';
import 'wallet_screen.dart';
import 'profile_screen.dart';
import 'notifications_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);

  int selectedIndex = 0;
  String selectedTournamentCategory = 'ALL';

  List<Widget> get pages => [
        const DashboardPage(),
        TournamentScreen(
          key: ValueKey(selectedTournamentCategory),
          initialCategory: selectedTournamentCategory,
        ),
        const MyMatchesScreen(),
        const WalletScreen(),
        const ProfileScreen(),
      ];

  final List<String> titles = const [
    'RKAAN ESPORTS',
    'TOURNAMENTS',
    'MY MATCHES',
    'MY WALLET',
    'MY PROFILE',
  ];

  void openTab(int index) {
    setState(() => selectedIndex = index);
  }

  void openTournamentCategory(String category) {
    setState(() {
      selectedTournamentCategory = category.toUpperCase();
      selectedIndex = 1;
    });
  }

  void openNotifications() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const NotificationsScreen()),
    );
  }

  Future<void> openWhatsAppSupport() async {
    const phoneNumber = '918788803018';
    const message =
        'Hello RKAAN ESPORTS Support! I need help with my account or tournament. Please assist me.';
    final uri = Uri.parse(
      'https://wa.me/$phoneNumber?text=${Uri.encodeComponent(message)}',
    );

    try {
      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!opened && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp. Please try again.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open WhatsApp. Please try again.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        titleSpacing: 18,
        title: Row(
          children: [
            const Icon(Icons.emoji_events, color: red, size: 25),
            const SizedBox(width: 8),
            Text(
              titles[selectedIndex],
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 15,
                letterSpacing: 1.1,
              ),
            ),
          ],
        ),
        actions: [
          if (selectedIndex == 0)
            IconButton(
              tooltip: 'Wallet',
              onPressed: () => openTab(3),
              icon: const Icon(Icons.account_balance_wallet_outlined,
                  color: Colors.white),
            ),
          IconButton(
            tooltip: 'WhatsApp Support',
            onPressed: openWhatsAppSupport,
            icon: const Icon(Icons.chat, color: Color(0xFF25D366)),
          ),
          IconButton(
            tooltip: 'Notifications',
            onPressed: openNotifications,
            icon: const Icon(Icons.notifications_none, color: Colors.white),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: IndexedStack(index: selectedIndex, children: pages),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF151515),
          border: Border(top: BorderSide(color: Colors.white12)),
        ),
        child: BottomNavigationBar(
          currentIndex: selectedIndex,
          onTap: openTab,
          type: BottomNavigationBarType.fixed,
          backgroundColor: const Color(0xFF151515),
          selectedItemColor: red,
          unselectedItemColor: Colors.white54,
          selectedFontSize: 10,
          unselectedFontSize: 9,
          showUnselectedLabels: true,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.emoji_events_outlined),
              activeIcon: Icon(Icons.emoji_events),
              label: 'Tournaments',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.sports_esports_outlined),
              activeIcon: Icon(Icons.sports_esports),
              label: 'Matches',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.account_balance_wallet_outlined),
              activeIcon: Icon(Icons.account_balance_wallet),
              label: 'Wallet',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {

  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);
  Timer? _refreshTimer;

  @override
  void initState() {
    super.initState();
    _refreshTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    super.dispose();
  }

  void openTab(BuildContext context, int index) {
    context.findAncestorStateOfType<_HomeScreenState>()?.openTab(index);
  }

  void openTournamentCategory(BuildContext context, String category) {
    context.findAncestorStateOfType<_HomeScreenState>()
        ?.openTournamentCategory(category);
  }

  DateTime? _dateValue(dynamic value) {
    if (value is Timestamp) return value.toDate().toLocal();
    if (value is DateTime) return value.toLocal();
    return null;
  }

  bool _isUpcoming(Map<String, dynamic> data) {
    final status = _text(data['matchStatus'], 'UPCOMING').toUpperCase();
    if (status != 'UPCOMING') return false;
    final matchTime = _dateValue(data['matchTime']);
    if (matchTime != null && !DateTime.now().isBefore(matchTime)) return false;
    return true;
  }

  String _text(dynamic value, [String fallback = 'Not set']) {
    if (value == null) return fallback;
    final result = value.toString().trim();
    return result.isEmpty ? fallback : result;
  }

  String _money(dynamic value) {
    if (value == null) return '₹0';
    if (value is num) return '₹${value.toStringAsFixed(0)}';
    final result = value.toString().trim();
    if (result.isEmpty) return '₹0';
    return result.startsWith('₹') ? result : '₹$result';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance.collection('tournaments').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Could not load tournaments. Please check your connection.',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white70),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: red),
          );
        }

        final documents = snapshot.data?.docs ?? [];
        final upcomingDocuments = documents.where((document) {
          return _isUpcoming(document.data());
        }).toList();
        final customTournaments = upcomingDocuments.where((document) {
          return _text(document.data()['type'], '').toLowerCase() == 'custom';
        }).toList();
        final tdmTournaments = upcomingDocuments.where((document) {
          return _text(document.data()['type'], '').toLowerCase() == 'tdm';
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _heroBanner(context),
              const SizedBox(height: 19),
              _quickAccess(context),
              const SizedBox(height: 25),
              _sectionHeading(
                icon: Icons.sports_esports,
                title: 'CUSTOM TOURNAMENTS',
                subtitle: 'Classic matches • Solo / Duo / Squad',
                onViewAll: () => openTournamentCategory(context, 'CUSTOM'),
              ),
              const SizedBox(height: 12),
              if (customTournaments.isEmpty)
                _emptyTournamentMessage('No Custom tournaments available right now.')
              else
                ...customTournaments.map((document) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildTournamentCard(
                      document.id,
                      document.data(),
                      context,
                      isTdm: false,
                    ),
                  );
                }),
              const SizedBox(height: 13),
              _sectionHeading(
                icon: Icons.gps_fixed,
                title: 'TDM TOURNAMENTS',
                subtitle: 'Team Deathmatch • Fast matches',
                onViewAll: () => openTournamentCategory(context, 'TDM'),
              ),
              const SizedBox(height: 12),
              if (tdmTournaments.isEmpty)
                _emptyTournamentMessage('No TDM tournaments available right now.')
              else
                ...tdmTournaments.map((document) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _buildTournamentCard(
                      document.id,
                      document.data(),
                      context,
                      isTdm: true,
                    ),
                  );
                }),
              const SizedBox(height: 22),
              const Center(
                child: Text(
                  'RKAAN ESPORTS • LIVE TOURNAMENTS',
                  style: TextStyle(
                    color: Colors.white30,
                    fontSize: 9,
                    letterSpacing: 1.3,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _emptyTournamentMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white54, fontSize: 11),
      ),
    );
  }

  Widget _buildTournamentCard(
    String tournamentId,
    Map<String, dynamic> data,
    BuildContext context, {
    required bool isTdm,
  }) {
    final title = _text(data['name'], 'Unnamed Tournament');
    final mode = _text(data['mode'], isTdm ? 'TDM' : 'Not set');
    final mapName = _text(data['mapName']);
    final entry = _money(data['entryFee']);
    final prize = _money(data['prizePool']);
    final reward = isTdm
        ? _money(data['mvpReward'])
        : '${_money(data['perKillPrize'])} / Kill';
    final format = mode.toUpperCase().replaceAll(' VS ', ' VS ');
    final tag = isTdm ? '$mode TDM' : mode;

    final user = FirebaseAuth.instance.currentUser;

    Widget buildCard({required bool alreadyJoined}) {
      return _TournamentCard(
        title: title,
        format: format,
        map: mapName,
        entry: entry,
        prize: prize,
        rewardLabel: isTdm ? 'MVP REWARD' : 'KILL REWARD',
        reward: reward,
        tag: tag,
        icon: isTdm
            ? Icons.groups
            : (mode.toUpperCase() == 'SOLO' ? Icons.person : Icons.groups),
        alreadyJoined: alreadyJoined,
        onRegister: () => openTournamentCategory(
          context,
          isTdm ? 'TDM' : 'CUSTOM',
        ),
        onMyMatches: () => openTab(context, 2),
      );
    }

    if (user == null) {
      return buildCard(alreadyJoined: false);
    }

    final registrationId = '${user.uid}_$tournamentId';
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('tournament_registrations')
          .doc(registrationId)
          .snapshots(),
      builder: (context, registrationSnapshot) {
        final alreadyJoined =
            registrationSnapshot.data?.exists == true;
        return buildCard(alreadyJoined: alreadyJoined);
      },
    );
  }

  Widget _heroBanner(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(
          colors: [Color(0xFF8F0B16), Color(0xFF41070D), Color(0xFF171717)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: red.withOpacity(0.65)),
        boxShadow: [
          BoxShadow(
            color: red.withOpacity(0.12),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'RKAAN ESPORTS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'PLAY BGMI\nTOURNAMENTS',
                  style: TextStyle(
                    fontSize: 25,
                    height: 1.05,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 9),
                const Text(
                  'CUSTOM  •  TDM  •  DAILY EVENTS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.7,
                  ),
                  ),
                const SizedBox(height: 15),
                SizedBox(
                  height: 34,
                  child: ElevatedButton(
                    onPressed: () => openTab(context, 1),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(7),
                      ),
                    ),
                    child: const Text(
                      'EXPLORE NOW',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            ),
          const SizedBox(width: 8),
          Container(
            width: 92,
            height: 112,
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.22),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.sports_esports,
              size: 70,
              color: Colors.white,
            ),
          ),
        ],
      ),
        );
  }

  Widget _quickAccess(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _quickTile(
            icon: Icons.calendar_month,
            label: 'ALL',
            onTap: () => openTab(context, 1),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _quickTile(
            icon: Icons.sports_esports,
            label: 'CUSTOM',
            onTap: () => openTournamentCategory(context, 'CUSTOM'),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _quickTile(
            icon: Icons.gps_fixed,
            label: 'TDM',
            onTap: () => openTournamentCategory(context, 'TDM'),
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: _quickTile(
            icon: Icons.assignment_turned_in_outlined,
            label: 'MY MATCHES',
            onTap: () => openTab(context, 2),
          ),
        ),
      ],
    );
  }

  Widget _quickTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        height: 78,
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 9),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: red, size: 24),
            const SizedBox(height: 7),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
   Widget _sectionHeading({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onViewAll,
  }) {
    return Row(
      children: [
        Icon(icon, color: red, size: 27),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                style: const TextStyle(color: Colors.white54, fontSize: 9),
              ),
            ],
          ),
        ),
        TextButton(
          onPressed: onViewAll,
          child: const Text(
            'VIEW ALL',
            style: TextStyle(
              color: red,
              fontSize: 10,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    );
  }
}

class _TournamentCard extends StatelessWidget {
  final String title;
  final String format;
  final String map;
  final String entry;
  final String prize;
  final String rewardLabel;
  final String reward;
  final String tag;
  final IconData icon;
  final VoidCallback onRegister;
  final VoidCallback onMyMatches;
  final bool alreadyJoined;

  const _TournamentCard({
    required this.title,
    required this.format,
    required this.map,
    required this.entry,
    required this.prize,
    required this.rewardLabel,
    required this.reward,
    required this.tag,
    required this.icon,
    required this.onRegister,
    required this.onMyMatches,
    required this.alreadyJoined,
  });

  static const red = Color(0xFFE50914);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFF191919),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: red.withOpacity(0.65)),
        boxShadow: [
          BoxShadow(
            color: red.withOpacity(0.07),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.fromLTRB(13, 12, 13, 13),
            decoration: BoxDecoration(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(13),
              ),
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF651018),
                  const Color(0xFF292020),
                  Colors.black.withOpacity(0.8),
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.45),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(icon, color: red, size: 15),
                          const SizedBox(width: 5),
                          Text(
                            tag,
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: red,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$entry ENTRY',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 15,
                  runSpacing: 7,
                  children: [
                    _info(Icons.map_outlined, map),
                    _info(Icons.groups_outlined, format),
                    _info(Icons.people_alt_outlined, 'Open slots'),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 11, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: _value(
                    Icons.emoji_events,
                    prize,
                    'PRIZE POOL',
                    Colors.amber,
                  ),
                ),
                Container(width: 1, height: 35, color: Colors.white12),
                const SizedBox(width: 11),
                Expanded(
                  child: _value(
                    Icons.military_tech,
                    reward,
                    rewardLabel,
                    red,
                  ),
                ),
                const SizedBox(width: 8),
                SizedBox(
                  height: 40,
                  child: ElevatedButton(
                    onPressed: alreadyJoined ? onMyMatches : onRegister,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: alreadyJoined
                          ? const Color(0xFF247A45)
                          : red,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      alreadyJoined ? 'GO TO MY MATCHES' : 'REGISTER',
                      style: const TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (alreadyJoined)
            const Padding(
              padding: EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'ALREADY JOINED • View your registration and room ID & password when announced in My Matches.',
                  style: TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 10,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _info(IconData icon, String text) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: Colors.white70),
        const SizedBox(width: 4),
        Text(
          text,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
        ),
      ],
    );
  }

  Widget _value(IconData icon, String value, String label, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 8,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
