
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MyMatchesScreen extends StatefulWidget {
  const MyMatchesScreen({super.key});

  @override
  State<MyMatchesScreen> createState() => _MyMatchesScreenState();
}

class _MyMatchesScreenState extends State<MyMatchesScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Column(
        children: [
          Material(
            color: background,
            child: TabBar(
              controller: _tabController,
              indicatorColor: red,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              tabs: const [
                Tab(text: 'LIVE'),
                Tab(text: 'UPCOMING'),
                Tab(text: 'COMPLETED'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _emptyState(
                  Icons.sensors,
                  'NO LIVE MATCHES',
                  'Your ongoing matches will appear here.',
                ),
                _upcomingMatches(),
                _emptyState(
                  Icons.emoji_events_outlined,
                  'NO COMPLETED MATCHES',
                  'Your match history and results will appear here.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _upcomingMatches() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _emptyState(
        Icons.lock_outline,
        'LOGIN REQUIRED',
        'Please log in to view your registrations.',
      );
    }

    final registrationsStream = FirebaseFirestore.instance
        .collection('tournament_registrations')
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: registrationsStream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('My Matches Firebase error: ${snapshot.error}');
          return _emptyState(
            Icons.error_outline,
            'COULD NOT LOAD MATCHES',
            'Please check your connection and try again.',
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: red),
          );
        }

        final registrations = snapshot.data?.docs ?? [];

        if (registrations.isEmpty) {
          return _emptyState(
            Icons.event_note,
            'NO UPCOMING REGISTRATIONS',
            'Your saved tournament registrations will appear here.',
          );
        }

        final items =
            registrations.map((document) => document.data()).toList();

        items.sort((a, b) {
          final aDate = _dateValue(a['registeredAt']);
          final bDate = _dateValue(b['registeredAt']);
          return bDate.compareTo(aDate);
        });

        return RefreshIndicator(
          color: red,
          backgroundColor: card,
          onRefresh: () async {
            await FirebaseFirestore.instance
                .collection('tournament_registrations')
                .where('userId', isEqualTo: user.uid)
                .get(const GetOptions(source: Source.server));
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 14),
                child: Text(
                  'YOUR FIREBASE REGISTRATIONS',
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              ...items.map(_registrationCard),
              const SizedBox(height: 20),
              const Center(
                child: Text(
                  'REGISTRATION SAVED • MATCH SLOT NOT YET CONFIRMED',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _registrationCard(Map<String, dynamic> registration) {
    final name =
        registration['tournamentName']?.toString() ?? 'Tournament';
    final mode = registration['mode']?.toString() ?? 'N/A';
    final mapName = registration['mapName']?.toString() ?? 'N/A';
    final username = registration['username']?.toString() ?? 'N/A';
    final characterId =
        registration['characterId']?.toString() ?? 'N/A';
    final status =
        registration['status']?.toString() ?? 'Registered';
    final entryFee = registration['entryFee']?.toString() ?? 'N/A';
    final prizePool = registration['prizePool']?.toString() ?? 'N/A';
    final registeredAt = _formatDate(registration['registeredAt']);
    final tournamentId =
        registration['tournamentId']?.toString() ?? '';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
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
              const Icon(Icons.sports_esports, color: red, size: 25),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 14,
                  ),
                ),
              ),
              const Icon(
                Icons.check_circle,
                color: Colors.green,
                size: 19,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            'BGMI • $mode • $mapName',
            style: const TextStyle(
              color: Colors.white54,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 10),
          _detailRow(Icons.person, 'BGMI USERNAME', username),
          const SizedBox(height: 12),
          _detailRow(Icons.tag, 'CHARACTER ID', characterId),
          const SizedBox(height: 12),
          _detailRow(
            Icons.calendar_month,
            'REGISTERED ON',
            registeredAt,
          ),
          const SizedBox(height: 12),
          _detailRow(Icons.verified, 'STATUS', status),
          const SizedBox(height: 12),
          _detailRow(Icons.payments_outlined, 'ENTRY FEE', entryFee),
          const SizedBox(height: 12),
          _detailRow(
            Icons.emoji_events_outlined,
            'PRIZE POOL',
            prizePool,
          ),
          if (tournamentId.isNotEmpty) ...[
            const SizedBox(height: 16),
            _tournamentDetails(tournamentId),
          ],
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: Colors.white10),
            ),
            child: const Text(
              'Your registration is saved. The official match slot '
              'will be confirmed separately.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white60,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Match time comes from tournaments.
  // Room credentials come from tournament_rooms/{tournamentId}.
  Widget _tournamentDetails(String tournamentId) {
    final firestore = FirebaseFirestore.instance;

    final tournamentRef =
        firestore.collection('tournaments').doc(tournamentId);

    final roomRef =
        firestore.collection('tournament_rooms').doc(tournamentId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: tournamentRef.snapshots(),
      builder: (context, tournamentSnapshot) {
        if (tournamentSnapshot.hasError) {
          debugPrint(
            'Tournament details Firebase error: '
            '${tournamentSnapshot.error}',
          );
          return const Text(
            'Could not load match details.',
            style: TextStyle(color: Colors.redAccent),
          );
        }

        if (!tournamentSnapshot.hasData ||
            !tournamentSnapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final tournamentData =
            tournamentSnapshot.data!.data() ?? {};

        final matchTime = _dateValue(tournamentData['matchTime']);

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: roomRef.snapshots(),
          builder: (context, roomSnapshot) {
            if (roomSnapshot.hasError) {
              debugPrint(
                'Tournament room Firebase error: '
                '${roomSnapshot.error}',
              );

              return const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ROOM DETAILS',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'Room details could not be loaded. '
                    'Please check Firestore permissions.',
                    style: TextStyle(
                      color: Colors.redAccent,
                      fontSize: 11,
                    ),
                  ),
                ],
              );
            }

            final roomData = roomSnapshot.data?.data() ?? {};

            final roomId =
                roomData['roomId']?.toString().trim() ?? '';

            final roomPassword =
                roomData['roomPassword']?.toString().trim() ?? '';

            final roomPublished =
                roomData['roomPublished'] == true;

            final showRoomDetails = roomPublished &&
                roomId.isNotEmpty &&
                roomPassword.isNotEmpty;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(color: Colors.white12),
                const SizedBox(height: 12),
                const Text(
                  'MATCH COUNTDOWN',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                if (matchTime.year == 2000)
                  const Text(
                    'Match time will be announced by the admin.',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  )
                else
                  _MatchCountdown(matchTime: matchTime),
                const SizedBox(height: 16),
                const Text(
                  'ROOM DETAILS',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 10),
                if (showRoomDetails) ...[
                  _detailRow(
                    Icons.meeting_room,
                    'ROOM ID',
                    roomId,
                  ),
                  const SizedBox(height: 12),
                  _detailRow(
                    Icons.lock_outline,
                    'ROOM PASSWORD',
                    roomPassword,
                  ),
                ] else
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: const Text(
                      'Room ID and password will appear here when '
                      'the admin publishes them.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white60,
                        fontSize: 10,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }

  DateTime _dateValue(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime(2000);
    }
    return DateTime(2000);
  }

  String _formatDate(dynamic value) {
    final date = _dateValue(value);
    if (date.year == 2000) return 'Not available';

    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: red, size: 17),
        const SizedBox(width: 10),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white54,
            fontSize: 10,
          ),
        ),
        const Spacer(),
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
    );
  }

  Widget _emptyState(
    IconData icon,
    String title,
    String description,
  ) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 65, color: Colors.white24),
            const SizedBox(height: 20),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              description,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MatchCountdown extends StatefulWidget {
  final DateTime matchTime;

  const _MatchCountdown({required this.matchTime});

  @override
  State<_MatchCountdown> createState() => _MatchCountdownState();
}

class _MatchCountdownState extends State<_MatchCountdown> {
  Timer? _timer;
  late Duration _remaining;

  @override
  void initState() {
    super.initState();
    _remaining = _calculateRemaining();

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (_) {
        if (mounted) {
          setState(() {
            _remaining = _calculateRemaining();
          });
        }
      },
    );
  }

  @override
  void didUpdateWidget(covariant _MatchCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.matchTime != widget.matchTime) {
      _remaining = _calculateRemaining();
    }
  }

  Duration _calculateRemaining() {
    final difference = widget.matchTime.difference(DateTime.now());

    return difference.isNegative ? Duration.zero : difference;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _twoDigits(int value) {
    return value.toString().padLeft(2, '0');
  }

  @override
  Widget build(BuildContext context) {
    if (_remaining == Duration.zero) {
      return const Text(
        'MATCH STARTED',
        style: TextStyle(
          color: Colors.greenAccent,
          fontWeight: FontWeight.w900,
          fontSize: 15,
        ),
      );
    }

    final days = _remaining.inDays;
    final hours = _remaining.inHours.remainder(24);
    final minutes = _remaining.inMinutes.remainder(60);
    final seconds = _remaining.inSeconds.remainder(60);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        vertical: 14,
        horizontal: 10,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFF26080B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: const Color(0x66E50914),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _timeUnit(days.toString(), 'DAYS'),
          _timeUnit(_twoDigits(hours), 'HOURS'),
          _timeUnit(_twoDigits(minutes), 'MINUTES'),
          _timeUnit(_twoDigits(seconds), 'SECONDS'),
        ],
      ),
    );
  }

  Widget _timeUnit(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 19,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 8,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
