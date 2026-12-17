
import 'package:flutter/material.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int selectedIndex = 0;

  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  final List<Map<String, String>> tournaments = [
    {
      'name': 'SOLO BATTLE',
      'type': 'SOLO • ERANGEL',
      'entry': '₹30',
      'prize': '₹1,000',
      'slots': '42/100 PLAYERS',
      'time': 'STARTS IN 30 MIN'
    },
    {
      'name': 'SQUAD WAR',
      'type': 'SQUAD • ERANGEL',
      'entry': '₹100',
      'prize': '₹5,000',
      'slots': '18/25 TEAMS',
      'time': 'STARTS IN 1 HOUR'
    },
    {
      'name': 'DUO CLASH',
      'type': 'DUO • LIVIK',
      'entry': '₹50',
      'prize': '₹2,000',
      'slots': '30/50 TEAMS',
      'time': 'STARTS IN 2 HOURS'
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: IndexedStack(
          index: selectedIndex,
          children: [
            _buildHome(),
            _buildPlaceholder('TOURNAMENTS'),
            _buildPlaceholder('MY MATCHES'),
            _buildPlaceholder('WALLET'),
            _buildPlaceholder('PROFILE'),
          ],
        ),
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: selectedIndex,
        onTap: (index) {
          setState(() {
            selectedIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        backgroundColor: const Color(0xFF151515),
        selectedItemColor: red,
        unselectedItemColor: Colors.white54,
        selectedFontSize: 10,
        unselectedFontSize: 10,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_rounded),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Tournaments',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.sports_esports),
            label: 'My Matches',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.account_balance_wallet),
            label: 'Wallet',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _buildHome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _header(),
          const SizedBox(height: 22),
          _walletCard(),
          const SizedBox(height: 22),
          _heroBanner(),
          const SizedBox(height: 25),
          _sectionTitle('QUICK ACTIONS'),
          const SizedBox(height: 14),
          _quickActions(),
          const SizedBox(height: 25),
          _sectionTitle('UPCOMING TOURNAMENTS'),
          const SizedBox(height: 14),
          ...tournaments.map(_tournamentCard),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'DREAM BIG. PLAY BIGGER.',
              style: TextStyle(
                color: Colors.white38,
                letterSpacing: 2,
                fontSize: 11,
              ),
            ),
          ),
          const SizedBox(height: 15),
        ],
      ),
    );
  }

  Widget _header() {
    return Row(
      children: [
        const Icon(
          Icons.shield_moon,
          color: red,
          size: 38,
        ),
        const SizedBox(width: 10),
        const Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'RKAAN',
                style: TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 3,
                ),
              ),
              Text(
                'ESPORTS',
                style: TextStyle(
                  color: red,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () {},
          icon: const Icon(
            Icons.notifications_none,
            color: Colors.white,
            size: 27,
          ),
        ),
      ],
    );
  }

  Widget _walletCard() {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF5D090F),
            Color(0xFF220609),
            Color(0xFF171717),
          ],
        ),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: red.withOpacity(0.5)),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'WALLET BALANCE',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 1.5,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  '₹0.00',
                  style: TextStyle(
                    fontSize: 29,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Demo balance',
                  style: TextStyle(
                    fontSize: 10,
                    color: Colors.white54,
                  ),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () {},
            icon: const Icon(Icons.add, size: 18),
            label: const Text('ADD'),
            style: ElevatedButton.styleFrom(
              backgroundColor: red,
              foregroundColor: Colors.white,
            ),
          ),
        ],
      ),
    );
  }

  Widget _heroBanner() {
    return Container(
      height: 175,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(17),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF790D16),
            Color(0xFF26070B),
            Color(0xFF111111),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: red.withOpacity(0.5)),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -8,
            bottom: -20,
            child: Icon(
              Icons.military_tech,
              size: 140,
              color: Colors.white.withOpacity(0.07),
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'ENTER THE BATTLEFIELD',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Compete. Conquer. Rise.',
                style: TextStyle(color: Colors.white70),
              ),
              const SizedBox(height: 17),
              ElevatedButton(
                onPressed: () {
                  setState(() => selectedIndex = 1);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: red,
                  foregroundColor: Colors.white,
                ),
                child: const Text('EXPLORE TOURNAMENTS'),
              ),
            ],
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
          height: 20,
          color: red,
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ],
    );
  }

  Widget _quickActions() {
    final actions = [
      ['Tournaments', Icons.emoji_events],
      ['My Matches', Icons.sports_esports],
      ['Wallet', Icons.account_balance_wallet],
      ['Leaderboard', Icons.leaderboard],
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: actions.length,
      gridDelegate:
          const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 8,
        childAspectRatio: 0.85,
      ),
      itemBuilder: (context, index) {
        return GestureDetector(
          onTap: () {
            setState(() {
              selectedIndex = index == 0
                  ? 1
                  : index == 1
                      ? 2
                      : 3;
            });
          },
          child: Container(
            decoration: BoxDecoration(
              color: card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white10),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  actions[index][1] as IconData,
                  color: red,
                  size: 26,
                ),
                const SizedBox(height: 9),
                Text(
                  actions[index][0] as String,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 9),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _tournamentCard(Map<String, String> tournament) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.sports_esports,
                color: red,
                size: 28,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tournament['name']!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      tournament['type']!,
                      style: const TextStyle(
                        color: Colors.white54,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right, color: Colors.white54),
            ],
          ),
          const Divider(color: Colors.white12, height: 25),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _info('ENTRY FEE', tournament['entry']!),
              _info('PRIZE POOL', tournament['prize']!),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tournament['slots']!,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 10,
                ),
              ),
              Text(
                tournament['time']!,
                style: const TextStyle(
                  color: red,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Tournament registration will be available later.',
                    ),
                  ),
                );
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: red),
              ),
              child: const Text('VIEW TOURNAMENT'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildPlaceholder(String title) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(
            Icons.construction,
            color: red,
            size: 55,
          ),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'This screen is under development.',
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }
}
