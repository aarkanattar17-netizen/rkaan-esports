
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

        final items = registrations
            .map((document) => document.data())
            .toList();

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
              const Icon(
                Icons.sports_esports,
                color: red,
                size: 25,
              ),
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
          _detailRow(Icons.calendar_month, 'REGISTERED ON', registeredAt),
          const SizedBox(height: 12),
          _detailRow(Icons.verified, 'STATUS', status),
          const SizedBox(height: 12),
          _detailRow(Icons.payments_outlined, 'ENTRY FEE', entryFee),
          const SizedBox(height: 12),
          _detailRow(Icons.emoji_events_outlined, 'PRIZE POOL', prizePool),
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
