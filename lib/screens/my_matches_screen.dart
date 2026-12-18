
import 'package:flutter/material.dart';
import '../services/registration_storage.dart';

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

  List<Map<String, dynamic>> registrations = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadRegistrations();
  }

  Future<void> _loadRegistrations() async {
    try {
      final saved = await RegistrationStorage.getRegistrations();

      if (!mounted) return;

      setState(() {
        registrations = saved;
        isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Future<void> _cancelRegistration(String tournamentName) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: card,
        title: const Text(
          'Cancel Registration?',
          style: TextStyle(color: Colors.white),
        ),
        content: Text(
          'Are you sure you want to remove your registration for '
          '$tournamentName from this device?',
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text(
              'KEEP',
              style: TextStyle(color: Colors.white70),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'CANCEL REGISTRATION',
              style: TextStyle(color: red),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    try {
      final removed =
          await RegistrationStorage.removeRegistration(tournamentName);

      if (!mounted) return;

      if (removed) {
        await _loadRegistrations();

        if (!mounted) return;

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration removed from this device.'),
          ),
        );
      }
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Could not remove registration. Please try again.'),
        ),
      );
    }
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
    if (isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: red),
      );
    }

    if (registrations.isEmpty) {
      return _emptyState(
        Icons.event_note,
        'NO UPCOMING REGISTRATIONS',
        'Your saved tournament registrations will appear here.',
      );
    }

    return RefreshIndicator(
      color: red,
      backgroundColor: card,
      onRefresh: _loadRegistrations,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          const Padding(
            padding: EdgeInsets.only(bottom: 14),
            child: Text(
              'YOUR REGISTRATIONS',
              style: TextStyle(
                color: Colors.white54,
                fontSize: 11,
                fontWeight: FontWeight.bold,
                letterSpacing: 1,
              ),
            ),
          ),
          ...registrations.map(_registrationCard),
          const SizedBox(height: 20),
          const Center(
            child: Text(
              'LOCAL REGISTRATION PREVIEW • NO MATCH SLOT CONFIRMED',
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
  }

  Widget _registrationCard(Map<String, dynamic> registration) {
    final name = registration['tournamentName']?.toString() ?? 'Tournament';
    final mode = registration['mode']?.toString() ?? 'N/A';
    final mapName = registration['mapName']?.toString() ?? 'N/A';
    final username = registration['username']?.toString() ?? 'N/A';
    final characterId = registration['characterId']?.toString() ?? 'N/A';
    final status = registration['status']?.toString() ?? 'Registered';
    final registeredAt = _formatDate(
      registration['registeredAt']?.toString(),
    );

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
          _detailRow(Icons.calendar_month, 'REGISTERED ON', registeredAt),
          const SizedBox(height: 12),
          _detailRow(Icons.verified, 'STATUS', status),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            height: 43,
            child: OutlinedButton(
              onPressed: () => _cancelRegistration(name),
              style: OutlinedButton.styleFrom(
                foregroundColor: red,
                side: const BorderSide(color: red),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(9),
                ),
              ),
              child: const Text(
                'CANCEL REGISTRATION',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(String? value) {
    if (value == null) return 'Not available';

    final date = DateTime.tryParse(value);
    if (date == null) return 'Not available';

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
