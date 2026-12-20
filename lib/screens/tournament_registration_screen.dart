
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AccountSuspendedException implements Exception {}

class TournamentFullException implements Exception {}

class TournamentClosedException implements Exception {}

class ProfilePhoneMissingException implements Exception {}

class TournamentRegistrationScreen extends StatefulWidget {
  final String tournamentId;
  final String tournamentName;
  final String mode;
  final String mapName;
  final String entryFee;
  final String prizePool;

  const TournamentRegistrationScreen({
    super.key,
    required this.tournamentId,
    required this.tournamentName,
    required this.mode,
    required this.mapName,
    required this.entryFee,
    required this.prizePool,
  });

  @override
  State<TournamentRegistrationScreen> createState() =>
      _TournamentRegistrationScreenState();
}

class _TournamentRegistrationScreenState
    extends State<TournamentRegistrationScreen> {
  static const red = Color(0xFFE50914);
  static const card = Color(0xFF191919);

  final _formKey = GlobalKey<FormState>();
  final usernameController = TextEditingController();
  final characterIdController = TextEditingController();

  bool confirmed = false;
  bool isSaving = false;

  late String _displayPrizePool;

  @override
  void initState() {
    super.initState();

    _displayPrizePool = widget.prizePool.trim().isEmpty
        ? 'Not specified'
        : widget.prizePool;
  }

  @override
  void dispose() {
    usernameController.dispose();
    characterIdController.dispose();
    super.dispose();
  }

  Future<void> _saveRegistration() async {
    if (!_formKey.currentState!.validate()) return;

    if (!confirmed) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please confirm your registration details.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please log in before registering.'),
        ),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      final firestore = FirebaseFirestore.instance;

      final tournamentRef =
          firestore.collection('tournaments').doc(widget.tournamentId);

      final userRef =
          firestore.collection('users').doc(user.uid);

      final registrationRef = firestore
          .collection('tournament_registrations')
          .doc('${user.uid}_${widget.tournamentId}');

      final username = usernameController.text.trim();
      final characterId = characterIdController.text.trim();

      var actualPrizePool = widget.prizePool;

      await firestore.runTransaction<void>((transaction) async {
        // Read every document before writing anything.
        final tournamentSnapshot =
            await transaction.get(tournamentRef);

        final userSnapshot =
            await transaction.get(userRef);

        final registrationSnapshot =
            await transaction.get(registrationRef);

        if (!tournamentSnapshot.exists) {
          throw TournamentClosedException();
        }

        if (!userSnapshot.exists) {
          throw AccountSuspendedException();
        }

        final profile = userSnapshot.data() ?? {};

        final accountStatus =
            profile['accountStatus']?.toString() ?? 'Active';

        // Use the phone number saved in the player's profile.
        var mobile = (profile['phone'] ??
                profile['mobile'] ??
                profile['phoneNumber'] ??
                '')
            .toString()
            .replaceAll(RegExp(r'[^0-9]'), '');

        if (mobile.length == 12 && mobile.startsWith('91')) {
          mobile = mobile.substring(2);
        }

        if (!RegExp(r'^[6-9]\d{9}$').hasMatch(mobile)) {
          throw ProfilePhoneMissingException();
        }

        if (accountStatus != 'Active') {
          throw AccountSuspendedException();
        }

        if (registrationSnapshot.exists) {
          throw StateError('ALREADY_REGISTERED');
        }

        final tournament = tournamentSnapshot.data() ?? {};

        // Read the fixed prize pool directly from the tournament.
        final savedPrizePool = tournament['prizePool'];

        if (savedPrizePool != null &&
            savedPrizePool.toString().trim().isNotEmpty) {
          actualPrizePool = savedPrizePool.toString().trim();
        }

        if (actualPrizePool.trim().isEmpty) {
          actualPrizePool = 'Not specified';
        }

        final status =
            tournament['status']?.toString().toLowerCase();

        final joinedCount =
            (tournament['joinedCount'] as num?)?.toInt() ?? 0;

        final maxParticipants =
            (tournament['maxParticipants'] as num?)?.toInt() ?? 0;

        if (status != 'open') {
          throw TournamentClosedException();
        }

        if (maxParticipants <= 0 ||
            joinedCount >= maxParticipants) {
          throw TournamentFullException();
        }

        // Save registration and slot count atomically.
        transaction.set(registrationRef, {
          'userId': user.uid,
          'tournamentId': widget.tournamentId,
          'email': user.email ?? '',
          'tournamentName': widget.tournamentName,
          'mode': widget.mode,
          'mapName': widget.mapName,
          'entryFee': widget.entryFee,
          'prizePool': actualPrizePool,
          'username': username,
          'characterId': characterId,
          'mobile': mobile,
          'status': 'Registered',
          'registeredAt': FieldValue.serverTimestamp(),
        });

        transaction.update(tournamentRef, {
          'joinedCount': joinedCount + 1,
        });

        transaction.set(
          userRef,
          {
            'bgmiUsername': username,
            'bgmiCharacterId': characterId,
            'updatedAt': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      });

      if (!mounted) return;

      setState(() {
        _displayPrizePool = actualPrizePool;
      });

      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: card,
          title: const Text(
            'Registration Saved!',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'Your registration and tournament slot have been saved. '
            'No payment has been collected. Follow the tournament '
            'announcements for further instructions.',
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text(
                'DONE',
                style: TextStyle(color: red),
              ),
            ),
          ],
        ),
      );

      if (mounted) Navigator.pop(context);
    } on AccountSuspendedException {
      _showMessage(
        'ACCOUNT NOT ACTIVE',
        'Your account is not active or your player profile is unavailable. '
            'Please contact RKAAN administration.',
      );
    } on ProfilePhoneMissingException {
      _showMessage(
        'PHONE NUMBER MISSING',
        'Your player profile does not have a valid mobile number. '
            'Please update your phone number in Edit Profile before joining a tournament.',
      );
    } on TournamentFullException {
      _showMessage(
        'TOURNAMENT FULL',
        'All slots have been taken. Please join the next tournament.',
      );
    } on TournamentClosedException {
      _showMessage(
        'REGISTRATION CLOSED',
        'This tournament is no longer accepting registrations.',
      );
    } on StateError catch (error) {
      if (error.message == 'ALREADY_REGISTERED') {
        _showMessage(
          'ALREADY REGISTERED',
          'You have already registered for this tournament.',
        );
      } else {
        _showGenericError();
      }
    } catch (error) {
      debugPrint('Registration error: $error');
      _showGenericError();
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  Future<void> _showMessage(
    String title,
    String message,
  ) async {
    if (!mounted) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: card,
        title: Text(
          title,
          style: const TextStyle(
            color: red,
            fontWeight: FontWeight.w900,
          ),
        ),
        content: Text(
          message,
          style: const TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text(
              'OK',
              style: TextStyle(color: red),
            ),
          ),
        ],
      ),
    );
  }

  void _showGenericError() {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Registration could not be completed. Please check your '
          'connection and Firestore rules, then try again.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF090909),
      appBar: AppBar(
        backgroundColor: const Color(0xFF090909),
        title: const Text(
          'TOURNAMENT REGISTRATION',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _tournamentCard(),
              const SizedBox(height: 25),
              _sectionTitle('PLAYER DETAILS'),
              const SizedBox(height: 15),
              _inputField(
                controller: usernameController,
                label: 'BGMI Username',
                hint: 'Enter your BGMI username',
                icon: Icons.person_outline,
                maxLength: 30,
              ),
              const SizedBox(height: 17),
              _inputField(
                controller: characterIdController,
                label: 'BGMI Character ID',
                hint: 'Enter your BGMI Character ID',
                icon: Icons.tag,
                keyboardType: TextInputType.number,
                maxLength: 20,
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.phone_android,
                      color: red,
                      size: 19,
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Your registered mobile number will be used automatically from your player profile.',
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              _sectionTitle('REGISTRATION CONFIRMATION'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white12),
                ),
                child: CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  value: confirmed,
                  activeColor: red,
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (value) {
                    setState(() => confirmed = value ?? false);
                  },
                  title: const Text(
                    'I confirm that my BGMI details are correct and I agree '
                    'to follow the tournament rules.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.white70,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 25),
              _continueButton(),
              const SizedBox(height: 15),
              const Center(
                child: Text(
                  'FIREBASE REGISTRATION • NO PAYMENT COLLECTED',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tournamentCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'REGISTERING FOR',
            style: TextStyle(
              color: Colors.white70,
              fontSize: 10,
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            widget.tournamentName,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'BGMI • ${widget.mode} • ${widget.mapName}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _summary('ENTRY FEE', widget.entryFee),
              _summary('PRIZE POOL', _displayPrizePool),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summary(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            color: Colors.white60,
            fontSize: 9,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 15,
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(String title) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 19,
          color: red,
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: const TextStyle(
            fontWeight: FontWeight.w900,
            fontSize: 13,
            letterSpacing: 1,
          ),
        ),
      ],
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLength = 50,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 9),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          maxLength: maxLength,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(
            counterText: '',
            hintText: hint,
            hintStyle: const TextStyle(
              color: Colors.white38,
              fontSize: 12,
            ),
            prefixIcon: Icon(icon, color: red, size: 20),
            filled: true,
            fillColor: card,
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: red),
            ),
            errorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: red),
            ),
            focusedErrorBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(11),
              borderSide: const BorderSide(color: red),
            ),
          ),
          validator: (value) {
            final text = value?.trim() ?? '';

            if (text.isEmpty) {
              return 'This field is required';
            }

            if (label == 'BGMI Character ID' &&
                !RegExp(r'^\d{5,20}$').hasMatch(text)) {
              return 'Enter a valid Character ID';
            }

            if (label == 'Mobile Number' &&
                !RegExp(r'^[6-9]\d{9}$').hasMatch(text)) {
              return 'Enter a valid 10-digit mobile number';
            }

            return null;
          },
        ),
      ],
    );
  }

  Widget _continueButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: isSaving ? null : _saveRegistration,
        style: ElevatedButton.styleFrom(
          backgroundColor: red,
          foregroundColor: Colors.white,
          disabledBackgroundColor: red.withOpacity(0.5),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(11),
          ),
        ),
        child: isSaving
            ? const SizedBox(
                height: 21,
                width: 21,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'CONFIRM & RESERVE SLOT',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1,
                ),
              ),
      ),
    );
  }
}
