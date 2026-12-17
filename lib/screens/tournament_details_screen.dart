
import 'package:flutter/material.dart';

class TournamentDetailsScreen extends StatelessWidget {
  final String tournamentName;
  final String mode;
  final String mapName;
  final String entryFee;
  final String prizePool;
  final String players;
  final String status;

  const TournamentDetailsScreen({
    super.key,
    this.tournamentName = 'SOLO BATTLE',
    this.mode = 'SOLO',
    this.mapName = 'ERANGEL',
    this.entryFee = '₹30',
    this.prizePool = '₹1,000',
    this.players = '42/100',
    this.status = 'UPCOMING',
  });

  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090909),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090909),
        title: const Text(
          'TOURNAMENT DETAILS',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.2,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _banner(),
            const SizedBox(height: 22),
            Text(
              tournamentName,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              'BGMI • $mode • $mapName',
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 20),
            _stats(),
            const SizedBox(height: 25),
            _section('TOURNAMENT STATUS'),
            const SizedBox(height: 12),
            _infoBox([
              _InfoRow(
                icon: Icons.flag,
                title: 'STATUS',
                value: status,
              ),
              _InfoRow(
                icon: Icons.calendar_month,
                title: 'MATCH DATE',
                value: 'To be announced',
              ),
              _InfoRow(
                icon: Icons.access_time,
                title: 'MATCH TIME',
                value: 'To be announced',
              ),
              _InfoRow(
                icon: Icons.map,
                title: 'MAP',
                value: mapName,
              ),
              _InfoRow(
                icon: Icons.groups,
                title: 'MODE',
                value: mode,
              ),
            ]),
            const SizedBox(height: 25),
            _section('PRIZE INFORMATION'),
            const SizedBox(height: 12),
            _infoBox([
              _InfoRow(
                icon: Icons.emoji_events,
                title: 'DISPLAYED PRIZE POOL',
                value: prizePool,
              ),
              _InfoRow(
                icon: Icons.confirmation_number,
                title: 'DISPLAYED ENTRY FEE',
                value: entryFee,
              ),
              _InfoRow(
                icon: Icons.people,
                title: 'PLAYER SLOTS',
                value: players,
              ),
            ]),
            const SizedBox(height: 25),
            _section('TOURNAMENT RULES'),
            const SizedBox(height: 12),
            _rules(),
            const SizedBox(height: 28),
            _joinButton(context),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  Widget _banner() {
    return Container(
      height: 170,
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF850D17),
            Color(0xFF31070B),
            Color(0xFF111111),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: red.withOpacity(0.5)),
      ),
      child: const Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: Icon(
              Icons.military_tech,
              size: 115,
              color: Colors.white12,
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'RKAAN\nESPORTS',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stats() {
    return Row(
      children: [
        _statCard('ENTRY FEE', entryFee, Icons.confirmation_number),
        const SizedBox(width: 9),
        _statCard('PRIZE POOL', prizePool, Icons.emoji_events),
        const SizedBox(width: 9),
        _statCard('PLAYERS', players, Icons.people),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 15,
          horizontal: 5,
        ),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Icon(icon, color: red, size: 21),
            const SizedBox(height: 9),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 8,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(String title) {
    return Row(
      children: [
        Container(width: 4, height: 20, color: red),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _infoBox(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white10),
      ),
      child: Column(children: children),
    );
  }

  Widget _rules() {
    final rules = [
      'Use your registered BGMI player ID.',
      'Unauthorised tools and cheating are prohibited.',
      'Follow the organiser instructions.',
      'Room details will be shared with eligible players.',
      'Tournament disputes will be reviewed by the organiser.',
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
      ),
      child: Column(
        children: rules.map((rule) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.check_circle,
                  color: red,
                  size: 17,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    rule,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _joinButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 53,
      child: ElevatedButton(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              backgroundColor: card,
              title: const Text('Registration Preview'),
              content: const Text(
                'Registration and payments are not active in this demo. '
                'They will be considered after legal and payment approvals.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'OK',
                    style: TextStyle(color: red),
                  ),
                ),
              ],
            ),
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: red,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: const Text(
          'JOIN TOURNAMENT',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.3,
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 15),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFE50914), size: 19),
          const SizedBox(width: 11),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 9,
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
