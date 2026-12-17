import 'package:flutter/material.dart';

class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen> {
  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);

  String selectedMode = 'ALL';
  String selectedStatus = 'UPCOMING';

  final List<Map<String, dynamic>> tournaments = [
    {
      'name': 'SOLO BATTLE',
      'mode': 'SOLO',
      'map': 'ERANGEL',
      'entry': '₹30',
      'prize': '₹1,000',
      'slots': '42/100',
      'time': '06:30 PM',
      'status': 'UPCOMING',
    },
    {
      'name': 'SQUAD WAR',
      'mode': 'SQUAD',
      'map': 'ERANGEL',
      'entry': '₹100',
      'prize': '₹5,000',
      'slots': '18/25',
      'time': '07:00 PM',
      'status': 'UPCOMING',
    },
    {
      'name': 'DUO CLASH',
      'mode': 'DUO',
      'map': 'LIVIK',
      'entry': '₹50',
      'prize': '₹2,000',
      'slots': '30/50',
      'time': '08:00 PM',
      'status': 'UPCOMING',
    },
    {
      'name': 'ELITE SOLO',
      'mode': 'SOLO',
      'map': 'MIRAMAR',
      'entry': '₹0',
      'prize': '₹500',
      'slots': '75/100',
      'time': '09:00 PM',
      'status': 'LIVE',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = tournaments.where((tournament) {
      final modeMatch = selectedMode == 'ALL' ||
          tournament['mode'] == selectedMode;

      final statusMatch =
          tournament['status'] == selectedStatus;

      return modeMatch && statusMatch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFF090909),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090909),
        title: const Text(
          'TOURNAMENTS',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 2,
          ),
        ),
        leading: const Icon(Icons.shield, color: red),
        actions: [
          IconButton(
            onPressed: () {},
            icon: const Icon(Icons.filter_list),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _headerBanner(),
            const SizedBox(height: 20),
            _statusTabs(),
            const SizedBox(height: 16),
            _modeFilters(),
            const SizedBox(height: 15),
            Expanded(
              child: filtered.isEmpty
                  ? _emptyState()
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                      ),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        return _tournamentCard(filtered[index]);
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerBanner() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(18),
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFF700810),
            Color(0xFF220609),
            Color(0xFF151515),
          ],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: red.withOpacity(0.4)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FIND YOUR BATTLE',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 6),
          Text(
            'Choose your mode. Build your legacy.',
            style: TextStyle(color: Colors.white70),
          ),
          SizedBox(height: 12),
          Text(
            'RKAAN ESPORTS  •  BGMI',
            style: TextStyle(
              color: red,
              fontWeight: FontWeight.bold,
              letterSpacing: 1.5,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusTabs() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          _statusButton('UPCOMING'),
          const SizedBox(width: 10),
          _statusButton('LIVE'),
        ],
      ),
    );
  }

  Widget _statusButton(String status) {
    final selected = selectedStatus == status;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            selectedStatus = status;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 13),
          decoration: BoxDecoration(
            color: selected ? red : card,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? red : Colors.white12,
            ),
          ),
          child: Text(
            status,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeFilters() {
    final modes = ['ALL', 'SOLO', 'DUO', 'SQUAD'];

    return SizedBox(
      height: 42,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: modes.length,
        separatorBuilder: (_, __) => const SizedBox(width: 9),
        itemBuilder: (context, index) {
          final mode = modes[index];
          final selected = selectedMode == mode;

          return GestureDetector(
            onTap: () {
              setState(() {
                selectedMode = mode;
              });
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 22),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? red : card,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(
                  color: selected ? red : Colors.white12,
                ),
              ),
              child: Text(
                mode,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _tournamentCard(Map<String, dynamic> tournament) {
    final isLive = tournament['status'] == 'LIVE';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              color: Color(0xFF251014),
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(15),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.military_tech,
                  color: red,
                  size: 32,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        tournament['name'],
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        '${tournament['mode']} • ${tournament['map']}',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isLive ? Colors.red : Colors.green.shade900,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    tournament['status'],
                    style: const TextStyle(
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _info('ENTRY FEE', tournament['entry']),
                    _info('PRIZE POOL', tournament['prize']),
                    _info('PLAYERS', tournament['slots']),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: red,
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'MATCH TIME: ${tournament['time']}',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Tournament details will be available soon.',
                            ),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: red,
                        foregroundColor: Colors.white,
                      ),
                      child: const Text('VIEW DETAILS'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(String title, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 9,
            color: Colors.white54,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _emptyState() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.emoji_events_outlined,
            color: red,
            size: 55,
          ),
          SizedBox(height: 15),
          Text(
            'NO TOURNAMENTS FOUND',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.white70,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Try another tournament category.',
            style: TextStyle(color: Colors.white38),
          ),
        ],
      ),
    );
  }
}
