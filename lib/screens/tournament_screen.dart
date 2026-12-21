import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'my_matches_screen.dart';
import 'tournament_details_screen.dart';

class TournamentScreen extends StatefulWidget {
  const TournamentScreen({super.key});

  @override
  State<TournamentScreen> createState() => _TournamentScreenState();
}

class _TournamentScreenState extends State<TournamentScreen> {
  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);

  Timer? _statusTimer;

  String selectedFilter = 'ALL';

  @override
  void initState() {
    super.initState();

    // Recheck scheduled start times so UPCOMING tournaments disappear
    // shortly after their scheduled start, even without a Firestore update.
    _statusTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
    super.dispose();
  }

  final List<String> filters = const [
    'ALL',
    'SOLO',
    'DUO',
    'SQUAD',
    '2v2',
    '4v4',
  ];

  String _stringValue(dynamic value, [String fallback = 'Not set']) {
    if (value == null) return fallback;
    final text = value.toString().trim();
    return text.isEmpty ? fallback : text;
  }

  String _money(dynamic value) {
    if (value == null) return '₹0';
    if (value is num) return '₹${value.toStringAsFixed(0)}';
    return '₹${value.toString()}';
  }

  String _matchDate(dynamic value) {
    if (value is! Timestamp) return 'Time not announced';
    final date = value.toDate().toLocal();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();
    final hour24 = date.hour;
    final hour = (hour24 % 12 == 0 ? 12 : hour24 % 12)
        .toString()
        .padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    final period = hour24 >= 12 ? 'PM' : 'AM';
    return '$day/$month/$year • $hour:$minute $period';
  }

  String _displayStatus(Map<String, dynamic> data) {
    final status = _stringValue(data['status'], 'open').toLowerCase();
    final joined = (data['joinedCount'] as num?)?.toInt() ?? 0;
    final maximum = (data['maxParticipants'] as num?)?.toInt() ?? 0;

    if (status != 'open') return status.toUpperCase();
    if (maximum > 0 && joined >= maximum) return 'FULL';
    return 'OPEN';
  }

  bool _isUpcomingTournament(Map<String, dynamic> data) {
    final matchStatus = _stringValue(
      data['matchStatus'],
      'UPCOMING',
    ).toUpperCase();

    // Admin-selected LIVE or COMPLETED tournaments are never listed here,
    // even for players who have already registered.
    if (matchStatus != 'UPCOMING') return false;

    // Match the automatic start-time behaviour used in My Matches:
    // an UPCOMING match becomes effectively LIVE when its start time passes.
    final matchTime = data['matchTime'];
    DateTime? scheduledTime;

    if (matchTime is Timestamp) {
      scheduledTime = matchTime.toDate();
    } else if (matchTime is DateTime) {
      scheduledTime = matchTime;
    } else if (matchTime is String) {
      scheduledTime = DateTime.tryParse(matchTime);
    }

    if (scheduledTime != null &&
        !DateTime.now().isBefore(scheduledTime)) {
      return false;
    }

    return true;
  }

  bool _matchesFilter(Map<String, dynamic> data) {
    if (selectedFilter == 'ALL') return true;
    return _stringValue(data['mode'], '').toUpperCase() ==
        selectedFilter.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('tournaments')
          .orderBy('matchTime')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'Could not load tournaments. Check your internet connection '
                'and Firestore read permissions.',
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
        final tournaments = documents.where((document) {
          final data = document.data();

          // The Tournament tab shows UPCOMING tournaments only.
          // This applies equally to new users and already-joined players.
          return _isUpcomingTournament(data) && _matchesFilter(data);
        }).toList();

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
                  '${tournaments.length} EVENTS',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 10,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 15),
            if (tournaments.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 35),
                child: Center(
                  child: Text(
                    'No tournaments available in this category yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.white54),
                  ),
                ),
              )
            else
              ...tournaments.map((document) {
                return _tournamentCard(document.id, document.data());
              }),
          ],
        );
      },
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
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _filters() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final selected = selectedFilter == filter;
          return Padding(
            padding: const EdgeInsets.only(right: 9),
            child: GestureDetector(
              onTap: () => setState(() => selectedFilter = filter),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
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

  Widget _tournamentCard(String tournamentId, Map<String, dynamic> data) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _tournamentCardContent(tournamentId, data, alreadyJoined: false);
    }

    final registrationRef = FirebaseFirestore.instance
        .collection('tournament_registrations')
        .doc('${user.uid}_$tournamentId');

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: registrationRef.snapshots(),
      builder: (context, registrationSnapshot) {
        final alreadyJoined = registrationSnapshot.data?.exists ?? false;
        return _tournamentCardContent(
          tournamentId,
          data,
          alreadyJoined: alreadyJoined,
        );
      },
    );
  }

  Widget _tournamentCardContent(
    String tournamentId,
    Map<String, dynamic> data, {
    required bool alreadyJoined,
  }) {
    final name = _stringValue(data['name'], 'Unnamed Tournament');
    final mode = _stringValue(data['mode'], 'Not set');
    final type = _stringValue(data['type'], 'Custom');
    final mapName = _stringValue(data['mapName']);
    final entryFee = _money(data['entryFee']);
    final joined = (data['joinedCount'] as num?)?.toInt() ?? 0;
    final maximum = (data['maxParticipants'] as num?)?.toInt() ?? 0;
    final players = maximum > 0 ? '$joined/$maximum' : '$joined';
    final status = _displayStatus(data);
    final reward = type.toLowerCase() == 'tdm'
        ? 'MVP Reward: ${_money(data['mvpReward'])}'
        : 'Per Kill: ${_money(data['perKillPrize'])}';
    final isOpen = status == 'OPEN';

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
              const Icon(Icons.military_tech, color: red, size: 29),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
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
                  color: isOpen
                      ? Colors.green.withOpacity(0.13)
                      : Colors.red.withOpacity(0.13),
                  borderRadius: BorderRadius.circular(5),
                  ),
                child: Text(
                  status,
                  style: TextStyle(
                    color: isOpen ? Colors.greenAccent : Colors.redAccent,
                    fontSize: 8,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'BGMI • $type • $mode • $mapName',
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
          const SizedBox(height: 12),
          Text(
            'MATCH: ${_matchDate(data['matchTime'])}',
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _value('ENTRY FEE', entryFee),
              _value('PLAYERS', players),
              _value('MAX SLOTS', maximum.toString()),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            reward,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
          if (maximum > 0) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: LinearProgressIndicator(
                value: (joined / maximum).clamp(0.0, 1.0),
                minHeight: 6,
                backgroundColor: Colors.white12,
                valueColor: const AlwaysStoppedAnimation<Color>(red),
              ),
            ),
          ],
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: alreadyJoined ? 76 : 43,
            child: ElevatedButton(
              onPressed: () {
                if (alreadyJoined) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const MyMatchesScreen(),
                    ),
                  );
                  return;
                }

                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => TournamentDetailsScreen(
                      tournamentId: tournamentId,
                      tournamentName: name,
                      type: type,
                      mode: mode,
                      mapName: mapName,
                      entryFee: entryFee,
                      prizePool: _stringValue(data['prizePool'], 'Not specified'),
                      players: players,
                      status: status,
                      matchTime: data['matchTime'],
                      perKillPrize: _money(data['perKillPrize']),
                      mvpSurvivalBonus: _money(data['mvpSurvivalBonus']),
                      mvpReward: _money(data['mvpReward']),
                      joinedCount: joined,
                      maxParticipants: maximum,
                    ),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: alreadyJoined ? const Color(0xFF252525) : red,
                foregroundColor: Colors.white,
                side: alreadyJoined
                    ? const BorderSide(color: Colors.greenAccent)
                    : BorderSide.none,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: alreadyJoined
                  ? const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'ALREADY JOINED  •  GO TO MY MATCHES',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.greenAccent,
                            fontWeight: FontWeight.w900,
                            fontSize: 11,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          'View your registration and room ID & password when announced.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Colors.white70,
                            fontSize: 9,
                          ),
                        ),
                      ],
                    )
                  : const Text(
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
          style: const TextStyle(color: Colors.white54, fontSize: 9),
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
