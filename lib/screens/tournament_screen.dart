
import 'package:flutter/material.dart';
import 'tournament_details_screen.dart';

class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen> {
  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);

  String selectedFilter = 'ALL';

  final List<Map<String, String>> tournaments = [
    {
      'name': 'SOLO BATTLE',
      'mode': 'SOLO',
      'map': 'ERANGEL',
      'entry': '₹30',
      'prize': '₹1,000',
      'players': '42/100',
      'status': 'UPCOMING',
    },
    {
      'name': 'DUO CHAMPIONSHIP',
      'mode': 'DUO',
      'map': 'ERANGEL',
      'entry': 'Demo',
      'prize': 'Demo',
      'players': '0/50',
      'status': 'UPCOMING',
    },
    {
      'name': 'SQUAD SHOWDOWN',
      'mode': 'SQUAD',
      'map': 'MIRAMAR',
      'entry': 'Demo',
      'prize': 'Demo',
      'players': '0/100',
      'status': 'UPCOMING',
    },
  ];

  List<Map<String, String>> get filteredTournaments {
    if (selectedFilter == 'ALL') return tournaments;

    return tournaments
        .where((item) => item['mode'] == selectedFilter)
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _intro(),
        const SizedBox(height: 22),
        _filters(),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'AVAILABLE TOURNAMENTS',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
            Text(
              '${filteredTournaments.length} EVENTS',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10,
              ),
            ),
          ],
        ),
        const SizedBox(height: 15),
        ...filteredTournaments.map(_tournamentCard),
      ],
    );
  }

  Widget _intro() {
    return Container(
      padding: const EdgeInsets.all(19),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF8F0B16),
            Color(0xFF35070C),
            Color(0xFF191919),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: red.withOpacity(0.5)),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FIND YOUR BATTLE',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Choose your mode. Enter the battlefield.',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    final filters = ['ALL', 'SOLO', 'DUO', 'SQUAD'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = selectedFilter == filter;

          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: GestureDetector(
              onTap: () {
                setState(() {
                  selectedFilter = filter;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: selected ? red : card,
                  borderRadius: BorderRadius.circular(9),
                  border: Border.all(
                    color: selected ? red : Colors.white12,
                  ),
                ),
                child: Text(
                  filter,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 11,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _tournamentCard(Map<String, String> tournament) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.military_tech,
                color: red,
                size: 29,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  tournament['name']!,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(5),
                ),
                child: Text(
                  tournament['status']!,
                  style: const TextStyle(
                    color: Colors.greenAccent,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'BGMI • ${tournament['mode']} • ${tournament['map']}',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 10,
            ),
          ),
          const SizedBox(height: 17),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _value('ENTRY FEE', tournament['entry']!),
              _value('PRIZE POOL', tournament['prize']!),
              _value('PLAYERS', tournament['players']!),
            ],
          ),
          const SizedBox(height: 17),
          SizedBox(
            width: double.infinity,
            height: 43,
            child: ElevatedButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TournamentDetailsScreen(
                      tournamentName: tournament['name']!,
                      mode: tournament['mode']!,
                      mapName: tournament['map']!,
                      entryFee: tournament['entry']!,
                      prizePool: tournament['prize']!,
                      players: tournament['players']!,
                      status: tournament['status']!,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'VIEW DETAILS',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _value(String label, String value) {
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
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
