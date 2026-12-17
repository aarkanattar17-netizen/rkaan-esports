import 'package:flutter/material.dart';

class TournamentDetailsScreen extends StatelessWidget {
  const TournamentDetailsScreen({super.key});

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
            fontSize: 16,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
        leading: const BackButton(),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _banner(),
            const SizedBox(height: 22),
            _title(),
            const SizedBox(height: 18),
            _stats(),
            const SizedBox(height: 25),
            _section('PRIZE DISTRIBUTION'),
            const SizedBox(height: 12),
            _prizes(),
            const SizedBox(height: 25),
            _section('MATCH INFORMATION'),
            const SizedBox(height: 12),
            _matchInfo(),
            const SizedBox(height: 25),
            _section('TOURNAMENT RULES'),
            const SizedBox(height: 12),
            _rules(),
            const SizedBox(height: 30),
            _joinButton(context),
            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  Widget _banner() {
    return Container(
      height: 185,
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
      child: Stack(
        children: [
          Positioned(
            right: 0,
            bottom: 0,
            child: Icon(
              Icons.military_tech,
              size: 120,
              color: Colors.white.withOpacity(0.12),
            ),
          ),
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'RKAAN ESPORTS',
                style: TextStyle(
                  color: Colors.white70,
                  letterSpacing: 2,
                  fontSize: 11,
                ),
              ),
              SizedBox(height: 10),
              Text(
                'SOLO BATTLE',
                style: TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 8),
              Text(
                'BGMI • ERANGEL',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _title() {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'COMPETE FOR GLORY',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        SizedBox(height: 7),
        Text(
          'Join the battlefield and prove your skills.',
          style: TextStyle(
            color: Colors.white54,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _stats() {
    return Row(
      children: [
        _statCard('ENTRY FEE', '₹30', Icons.confirmation_number),
        const SizedBox(width: 10),
        _statCard('PRIZE POOL', '₹1,000', Icons.emoji_events),
        const SizedBox(width: 10),
        _statCard('PLAYERS', '42/100', Icons.people),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          vertical: 16,
          horizontal: 7,
        ),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            Icon(icon, color: red, size: 23),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 8,
              ),
            ),
            const SizedBox(height: 7),
            Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13,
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

  Widget _prizes() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Column(
        children: [
          _PrizeRow(position: '1ST PLACE', amount: '₹500'),
          Divider(color: Colors.white12),
          _PrizeRow(position: '2ND PLACE', amount: '₹300'),
          Divider(color: Colors.white12),
          _PrizeRow(position: '3RD PLACE', amount: '₹200'),
        ],
      ),
    );
  }

  Widget _matchInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
      ),
      child: const Column(
        children: [
          _InfoRow(
            icon: Icons.calendar_month,
            title: 'MATCH DATE',
            value: 'To be announced',
          ),
          _InfoRow(
            icon: Icons.access_time,
            title: 'MATCH TIME',
            value: '06:30 PM',
          ),
          _InfoRow(
            icon: Icons.map,
            title: 'MAP',
            value: 'Erangel',
          ),
          _InfoRow(
            icon: Icons.groups,
            title: 'MODE',
            value: 'Solo',
          ),
          _InfoRow(
            icon: Icons.gamepad,
            title: 'GAME',
            value: 'BGMI',
          ),
        ],
      ),
    );
  }

  Widget _rules() {
    final rules = [
      'Players must use their registered BGMI ID.',
      'Emulators and unauthorised tools are not allowed.',
      'Room ID and password will be shared with eligible registered players.',
      'Players must follow tournament organiser instructions.',
      'Disputes will be reviewed by the tournament admin.',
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
      height: 54,
      child: ElevatedButton(
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) {
              return AlertDialog(
                backgroundColor: card,
                title: const Text('Registration Preview'),
                content: const Text(
                  'This is a demonstration. Registration and payments '
                  'will be enabled after the required legal and payment '
                  'approvals.',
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
              );
            },
          );
        },
        style: ElevatedButton.styleFrom(
          backgroundColor: red,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: const Text(
          'JOIN TOURNAMENT',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),
      ),
    );
  }
}

class _PrizeRow extends StatelessWidget {
  final String position;
  final String amount;

  const _PrizeRow({
    required this.position,
    required this.amount,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          const Icon(Icons.emoji_events, color: Colors.amber),
          const SizedBox(width: 12),
          Expanded(child: Text(position)),
          Text(
            amount,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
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
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFFE50914), size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 10,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
