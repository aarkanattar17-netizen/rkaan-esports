import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
  Timer? _statusTimer;

  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // Re-evaluate scheduled matches even if Firestore does not change.
    _statusTimer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _statusTimer?.cancel();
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
                _matchesFor('LIVE'),
                _matchesFor('UPCOMING'),
                _matchesFor('COMPLETED'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _matchesFor(String requestedStatus) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return _emptyState(
        Icons.lock_outline,
        'LOGIN REQUIRED',
        'Please log in to view your registrations.',
      );
    }

    final stream = FirebaseFirestore.instance
        .collection('tournament_registrations')
        .where('userId', isEqualTo: user.uid)
        .snapshots();

    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: stream,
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
            'NO $requestedStatus MATCHES',
            requestedStatus == 'UPCOMING'
                ? 'Your upcoming tournament registrations will appear here.'
                : requestedStatus == 'LIVE'
                    ? 'Your ongoing matches will appear here.'
                    : 'Your completed matches and results will appear here.',
          );
        }

        final sorted = [...registrations];
        sorted.sort((a, b) {
          return _dateValue(b.data()['registeredAt'])
              .compareTo(_dateValue(a.data()['registeredAt']));
        });

        return RefreshIndicator(
          color: red,
          backgroundColor: card,
          onRefresh: () async {
            await FirebaseFirestore.instance
                .collection('tournament_registrations')
                .where('userId', isEqualTo: user.uid)
                .get(const GetOptions(source: Source.server));
            if (mounted) setState(() {});
          },
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  'YOUR $requestedStatus MATCHES',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 1,
                  ),
                ),
              ),
              ...sorted.map(
                (registration) => _registrationWithStatus(
                  registration,
                  requestedStatus,
                ),
              ),
              const SizedBox(height: 20),
            ],
          ),
        );
      },
    );
  }

  Widget _registrationWithStatus(
    QueryDocumentSnapshot<Map<String, dynamic>> registrationDocument,
    String requestedStatus,
  ) {
    final registration = registrationDocument.data();
    final tournamentId = registration['tournamentId']?.toString() ?? '';

    if (tournamentId.isEmpty) {
      // Older registration records without a tournamentId are treated as
      // upcoming so that the player's registration is not hidden.
      if (requestedStatus != 'UPCOMING') return const SizedBox.shrink();
      return _registrationCard(registration, 'UPCOMING');
    }

    final tournamentRef = FirebaseFirestore.instance
        .collection('tournaments')
        .doc(tournamentId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: tournamentRef.snapshots(),
      builder: (context, tournamentSnapshot) {
        final tournamentData = tournamentSnapshot.data?.data() ?? {};
        final matchStatus = _effectiveMatchStatus(tournamentData);

        if (matchStatus != requestedStatus) {
          return const SizedBox.shrink();
        }

        return _registrationCard(registration, matchStatus);
      },
    );
  }

  String _effectiveMatchStatus(Map<String, dynamic> tournament) {
    final savedStatus =
        tournament['matchStatus']?.toString().toUpperCase().trim();

    // Admin-selected LIVE or COMPLETED always takes priority.
    if (savedStatus == 'LIVE' || savedStatus == 'COMPLETED') {
      return savedStatus!;
    }

    // If the admin has left the match UPCOMING, move it to LIVE when its
    // scheduled start time arrives. COMPLETED is never auto-overwritten.
    final matchTime = _dateValue(tournament['matchTime']);
    if (matchTime.year != 2000 && !DateTime.now().isBefore(matchTime)) {
      return 'LIVE';
    }

    return 'UPCOMING';
  }

  Widget _registrationCard(
    Map<String, dynamic> registration,
    String matchStatus,
  ) {
    final name =
        registration['tournamentName']?.toString() ?? 'Tournament';
    final mode = registration['mode']?.toString() ?? 'N/A';
    final mapName = registration['mapName']?.toString() ?? 'N/A';
    final username = registration['username']?.toString() ?? 'N/A';
    final characterId =
        registration['characterId']?.toString() ?? 'N/A';
    final registrationStatus =
        registration['status']?.toString() ?? 'Registered';
    final entryFee = registration['entryFee']?.toString() ?? 'N/A';
    final prizePool = registration['prizePool']?.toString() ?? 'N/A';
    final registeredAt = _formatDate(registration['registeredAt']);
    final tournamentId =
        registration['tournamentId']?.toString() ?? '';

    final statusColor = matchStatus == 'LIVE'
        ? Colors.greenAccent
        : matchStatus == 'COMPLETED'
            ? Colors.white70
            : Colors.orangeAccent;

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
              const Icon(Icons.check_circle, color: Colors.green, size: 19),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'MATCH STATUS: $matchStatus',
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w900,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'BGMI • $mode • $mapName',
            style: const TextStyle(color: Colors.white54, fontSize: 11),
          ),
          const SizedBox(height: 16),
          const Divider(color: Colors.white12),
          const SizedBox(height: 10),
          _detailRow(Icons.person, 'BGMI USERNAME', username),
          const SizedBox(height: 12),
          _detailRow(Icons.tag, 'CHARACTER ID', characterId),
          const SizedBox(height: 12),
          _detailRow(Icons.calendar_month, 'REGISTERED ON', registeredAt),
          const SizedBox(height: 12),
          _detailRow(Icons.verified, 'REGISTRATION', registrationStatus),
          const SizedBox(height: 12),
          _detailRow(Icons.payments_outlined, 'ENTRY FEE', entryFee),
          const SizedBox(height: 12),
          _detailRow(Icons.emoji_events_outlined, 'PRIZE POOL', prizePool),
          if (tournamentId.isNotEmpty) ...[
            const SizedBox(height: 16),
            _TournamentDetails(
              tournamentId: tournamentId,
              matchStatus: matchStatus,
            ),
            if (matchStatus == 'COMPLETED') ...[
              const SizedBox(height: 18),
              _TournamentResults(tournamentId: tournamentId),
            ],
          ],
        ],
      ),
    );
  }

  DateTime _dateValue(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime(2000);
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
          style: const TextStyle(color: Colors.white54, fontSize: 10),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
    }

  Widget _emptyState(IconData icon, String title, String description) {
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
              style: const TextStyle(color: Colors.white54, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}



// Displays the admin-selected match survival winner independently of kills.
class _SurvivalWinner extends StatelessWidget {
  final String tournamentId;

  const _SurvivalWinner({required this.tournamentId});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('tournaments')
          .doc(tournamentId)
          .snapshots(),
      builder: (context, snapshot) {
        final data = snapshot.data?.data() ?? {};
        final winnerId = data['survivalWinnerUserId']?.toString() ?? '';
        if (winnerId.isEmpty) return const SizedBox.shrink();

        final username =
            data['survivalWinnerUsername']?.toString().trim() ?? '';
        final characterId =
            data['survivalWinnerCharacterId']?.toString().trim() ?? '';

        return Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFF2B2108),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: Colors.amber.withOpacity(0.55)),
          ),
          child: Row(
            children: [
              const Icon(Icons.emoji_events, color: Colors.amber, size: 30),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'SURVIVAL WINNER • 1ST PLACE',
                      style: TextStyle(
                        color: Colors.amber,
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      username.isEmpty ? 'Winner' : username,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (characterId.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        'ID: $characterId',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Text(
                '#1',
                style: TextStyle(
                  color: Colors.amber,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          );
      },
    );
  }
}

// Live leaderboard for players registered in this tournament.
class _TournamentResults extends StatelessWidget {
  final String tournamentId;

  const _TournamentResults({required this.tournamentId});

  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);

  @override
  Widget build(BuildContext context) {
    final resultsStream = FirebaseFirestore.instance
        .collection('tournaments')
        .doc(tournamentId)
        .collection('results')
        .orderBy('kills', descending: true)
        .snapshots();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SurvivalWinner(tournamentId: tournamentId),
        const Divider(color: Colors.white12),
        const SizedBox(height: 12),
        const Row(
          children: [
            Icon(Icons.leaderboard, color: red, size: 19),
            SizedBox(width: 9),
            Text(
              'MATCH RESULTS',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w900,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: resultsStream,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              debugPrint('Tournament results error: ${snapshot.error}');
              return _message(
                'Could not load results. Please check Firestore permissions.',
              );
            }

            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Padding(
                padding: EdgeInsets.all(16),
                child: Center(
                  child: CircularProgressIndicator(color: red),
                ),
              );
            }

            final results = snapshot.data?.docs ?? [];
            if (results.isEmpty) {
              return _message('Results have not been published by the admin yet.');
            }

            return Container(
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.white10),
              ),
              child: Column(
                children: [
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 34,
                          child: Text(
                            '#',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Expanded(
                          child: Text(
                            'BGMI USERNAME',
                            style: TextStyle(
                              color: Colors.white54,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        Text(
                          'KILLS',
                          style: TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: Colors.white12),
                  ...List.generate(results.length, (index) {
                    final data = results[index].data();
                    final username =
                        data['bgmiUsername']?.toString().trim() ?? '';
                    final kills = (data['kills'] as num?)?.toInt() ?? 0;
                    final characterId =
                        data['characterId']?.toString().trim() ?? '';

                    return Column(
                      children: [
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 12,
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 34,
                                child: Text(
                                  '${index + 1}',
                                  style: TextStyle(
                                    color: index == 0
                                        ? Colors.amber
                                        : Colors.white70,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      username.isEmpty
                                          ? 'Player'
                                          : username,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 12,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    if (characterId.isNotEmpty) ...[
                                      const SizedBox(height: 3),
                                      Text(
                                        'ID: $characterId',
                                        style: const TextStyle(
                                          color: Colors.white38,
                                          fontSize: 9,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                              Text(
                                '$kills',
                                style: const TextStyle(
                                  color: Colors.greenAccent,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (index != results.length - 1)
                          const Divider(height: 1, color: Colors.white10),
                      ],
                    );
                  }),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _message(String text) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 11,
          height: 1.5,
        ),
      ),
    );
  }
}

// Live countdown and private room credentials for a registered player.
class _TournamentDetails extends StatefulWidget {
  final String tournamentId;
  final String matchStatus;

  const _TournamentDetails({
    required this.tournamentId,
    required this.matchStatus,
  });

  @override
  State<_TournamentDetails> createState() => _TournamentDetailsState();
}

class _TournamentDetailsState extends State<_TournamentDetails> {
  static const red = Color(0xFFE50914);
  Timer? _timer;
  DateTime _now = DateTime.now();

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  DateTime _dateValue(dynamic value) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime(2000);
    return DateTime(2000);
  }

  @override
  Widget build(BuildContext context) {
    final firestore = FirebaseFirestore.instance;
    final tournamentRef =
        firestore.collection('tournaments').doc(widget.tournamentId);
    final roomRef =
        firestore.collection('tournament_rooms').doc(widget.tournamentId);

    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: tournamentRef.snapshots(),
      builder: (context, tournamentSnapshot) {
        if (tournamentSnapshot.hasError ||
            !tournamentSnapshot.hasData ||
            !tournamentSnapshot.data!.exists) {
          return const SizedBox.shrink();
        }

        final tournamentData = tournamentSnapshot.data!.data() ?? {};
        final matchTime = _dateValue(tournamentData['matchTime']);
        final hasMatchTime = matchTime.year != 2000;
        final difference =
            hasMatchTime ? matchTime.difference(_now) : Duration.zero;
        final matchStarted =
            hasMatchTime && difference <= Duration.zero;

        return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
          stream: roomRef.snapshots(),
          builder: (context, roomSnapshot) {
            final roomData = roomSnapshot.hasError
                ? <String, dynamic>{}
                : roomSnapshot.data?.data() ?? {};

            final roomId = roomData['roomId']?.toString().trim() ?? '';
            final roomPassword =
                roomData['roomPassword']?.toString().trim() ?? '';
            final roomPublished = roomData['roomPublished'] == true;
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
                if (widget.matchStatus == 'COMPLETED')
                  const Text(
                    'MATCH COMPLETED',
                    style: TextStyle(
                      color: Colors.white70,
                      fontWeight: FontWeight.w900,
                      fontSize: 14,
                    ),
                  )
                else if (!hasMatchTime)
                  const Text(
                    'Match time will be announced by the admin.',
                    style: TextStyle(color: Colors.white54, fontSize: 11),
                  )
                else if (matchStarted)
                  const Text(
                    'MATCH STARTED',
                    style: TextStyle(
                      color: Colors.greenAccent,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                    ),
                  )
                else
                  _countdown(difference),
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
                  _roomRow(Icons.meeting_room, 'ROOM ID', roomId),
                  const SizedBox(height: 12),
                  _roomRow(Icons.lock_outline, 'ROOM PASSWORD', roomPassword),
                ] else
                  _roomMessage(
                    widget.matchStatus == 'COMPLETED'
                        ? 'This match is completed.'
                        : !hasMatchTime
                            ? 'Room ID & Password will appear 10 minutes before the match starts.'
                            : matchStarted
                                ? 'The match has started. Room details are no longer available.'
                                : difference <= const Duration(minutes: 10)
                                    ? 'Waiting for admin to publish Room ID & Password.'
                                    : 'Room ID & Password will appear 10 minutes before the match starts.',
                  ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _countdown(Duration remaining) {
    final days = remaining.inDays;
    final hours = remaining.inHours.remainder(24);
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF26080B),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0x66E50914)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _timeUnit(days.toString(), 'DAYS'),
          _timeUnit(hours.toString().padLeft(2, '0'), 'HOURS'),
          _timeUnit(minutes.toString().padLeft(2, '0'), 'MINUTES'),
          _timeUnit(seconds.toString().padLeft(2, '0'), 'SECONDS'),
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

  Future<void> _copyRoomDetail(String label, String value) async {
    await Clipboard.setData(ClipboardData(text: value));

    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('$label copied!'),
          duration: const Duration(seconds: 2),
          backgroundColor: const Color(0xFF191919),
        ),
      );
  }

  Widget _roomRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, color: red, size: 17),
        const SizedBox(width: 10),
        SizedBox(
          width: 105,
          child: Text(
            label,
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.right,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          tooltip: 'Copy $label',
          visualDensity: VisualDensity.compact,
          constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
          padding: EdgeInsets.zero,
          icon: const Icon(
            Icons.copy_rounded,
            color: Colors.white70,
            size: 17,
          ),
          onPressed: () => _copyRoomDetail(label, value),
        ),
      ],
    );
  }

  Widget _roomMessage(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.04),
        borderRadius: BorderRadius.circular(9),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white60,
          fontSize: 11,
          height: 1.5,
        ),
      ),
    );
  }
}
