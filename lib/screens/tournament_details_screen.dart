import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'tournament_registration_screen.dart';

class TournamentDetailsScreen extends StatelessWidget {
  final String tournamentId;
  final String tournamentName;
  final String type;
  final String mode;
  final String mapName;
  final String entryFee;
  final String prizePool;
  final String players;
  final String status;
  final dynamic matchTime;
  final String perKillPrize;
  final String mvpSurvivalBonus;
  final String mvpReward;
  final int joinedCount;
  final int maxParticipants;

  const TournamentDetailsScreen({
    super.key,
    required this.tournamentId,
    required this.tournamentName,
    this.type = 'Custom',
    this.mode = 'SOLO',
    this.mapName = 'ERANGEL',
    this.entryFee = '₹0',
    this.prizePool = 'Not specified',
    this.players = '0/0',
    this.status = 'CLOSED',
    this.matchTime,
    this.perKillPrize = '₹0',
    this.mvpSurvivalBonus = '₹0',
    this.mvpReward = '₹0',
    this.joinedCount = 0,
    this.maxParticipants = 0,
  });

  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);

  bool get isTdm => type.toLowerCase() == 'tdm';

  String get currentStatus {
    if (maxParticipants > 0 && joinedCount >= maxParticipants) {
      return 'FULL';
    }
    if (status.toLowerCase() != 'open') {
      return 'CLOSED';
    }
    return 'OPEN';
  }

  String get matchDate {
    final date = _dateTime;
    if (date == null) return 'Not announced';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String get matchClock {
    final date = _dateTime;
    if (date == null) return 'Not announced';
    final hour24 = date.hour;
    final hour = hour24 % 12 == 0 ? 12 : hour24 % 12;
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '${hour.toString().padLeft(2, '0')}:$minute $period';
  }

  DateTime? get _dateTime {
    if (matchTime is Timestamp) {
      return (matchTime as Timestamp).toDate().toLocal();
    }
    if (matchTime is DateTime) {
      return (matchTime as DateTime).toLocal();
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final full = currentStatus == 'FULL';
    final open = currentStatus == 'OPEN';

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
              'BGMI • ${type.toUpperCase()} • $mode • $mapName',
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
                value: currentStatus,
                valueColor: open
                    ? Colors.greenAccent
                    : (full ? Colors.orangeAccent : Colors.redAccent),
              ),
              _InfoRow(
                icon: Icons.calendar_month,
                title: 'MATCH DATE',
                value: matchDate,
              ),
              _InfoRow(
                icon: Icons.access_time,
                title: 'MATCH TIME',
                value: matchClock,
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
                icon: Icons.confirmation_number,
                title: 'ENTRY FEE',
                value: entryFee,
              ),
              if (isTdm)
                _InfoRow(
                  icon: Icons.emoji_events,
                  title: 'MVP REWARD',
                  value: mvpReward,
                )
              else ...[
                _InfoRow(
                  icon: Icons.bolt,
                  title: 'PER KILL PRIZE',
                  value: perKillPrize,
                ),
                _InfoRow(
                  icon: Icons.military_tech,
                  title: 'MVP SURVIVAL BONUS',
                  value: mvpSurvivalBonus,
                ),
              ],
              _InfoRow(
                icon: Icons.people,
                title: 'PLAYER SLOTS',
                value: '$joinedCount/$maxParticipants',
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
        _statCard(
          isTdm ? 'MVP REWARD' : 'PER KILL',
          isTdm ? mvpReward : perKillPrize,
          Icons.emoji_events,
        ),
        const SizedBox(width: 9),
        _statCard(
          'PLAYERS',
          '$joinedCount/$maxParticipants',
          Icons.people,
        ),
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
    final full = currentStatus == 'FULL';
    final open = currentStatus == 'OPEN';

    final label = full
        ? 'TOURNAMENT FULL — JOIN NEXT'
        : (open ? 'JOIN TOURNAMENT' : 'REGISTRATION CLOSED');

    return SizedBox(
      width: double.infinity,
      height: 53,
      child: ElevatedButton(
        onPressed: open
            ? () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TournamentRegistrationScreen(
                      tournamentId: tournamentId,
                      tournamentName: tournamentName,
                      mode: mode,
                      mapName: mapName,
                      entryFee: entryFee,
                      prizePool: prizePool,
                    ),
                  ),
                );
              }
            : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: Colors.white12,
          disabledForegroundColor: Colors.white54,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            letterSpacing: 1.1,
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
  final Color? valueColor;

  const _InfoRow({
    required this.icon,
    required this.title,
    required this.value,
    this.valueColor,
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
              style: TextStyle(
                color: valueColor ?? Colors.white,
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
