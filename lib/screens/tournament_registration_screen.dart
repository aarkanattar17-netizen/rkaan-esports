import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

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
      final idToken = await user.getIdToken(true);
      if (idToken == null || idToken.isEmpty) {
        throw Exception('Please log in again and try once more.');
      }

      // The backend reads the official entry fee from Firestore.
      // The entryFee displayed by this screen is never used to charge the player.
      const supabaseUrl =
          'https://gvkjiqowoxiwlfcflgwi.supabase.co';
      const supabaseFunctionName = 'super-function';
      const supabasePublishableKey =
          'sb_publishable_oPUTM8kcPbGlRdDBMAWxIA_8eCgy6AG';

      final uri = Uri.parse(
        '$supabaseUrl/functions/v1/$supabaseFunctionName?action=join-tournament',
      );

      final result = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'apikey': supabasePublishableKey,
          'Authorization': 'Bearer $idToken',
        },
        body: jsonEncode({
          'tournamentId': widget.tournamentId,
          'tournamentName': widget.tournamentName,
          'mode': widget.mode,
          'mapName': widget.mapName,
          'prizePool': widget.prizePool,
          'username': usernameController.text.trim(),
          'characterId': characterIdController.text.trim(),
        }),
      );

      Map<String, dynamic> data = {};
      try {
        final decoded = jsonDecode(result.body);
        if (decoded is Map<String, dynamic>) data = decoded;
      } catch (_) {
        // A non-JSON response is handled below as a generic server error.
      }

      if (result.statusCode < 200 ||
          result.statusCode >= 300 ||
          data['success'] != true) {
        final code = data['code']?.toString() ?? '';
        switch (code) {
          case 'INSUFFICIENT_BALANCE':
            _showMessage(
              'INSUFFICIENT WALLET BALANCE',
              'Your wallet balance is not enough to pay the tournament entry fee. '
                  'Please add money to your wallet and try again.',
            );
            break;
          case 'ALREADY_REGISTERED':
            _showMessage(
              'ALREADY REGISTERED',
              'You have already registered for this tournament. '
                  'Your wallet will not be charged again.',
            );
            break;
          case 'TOURNAMENT_FULL':
            _showMessage(
              'TOURNAMENT FULL',
              'All slots have been taken. Please join the next tournament.',
            );
            break;
          case 'TOURNAMENT_CLOSED':
            _showMessage(
              'REGISTRATION CLOSED',
              'This tournament is no longer accepting registrations.',
            );
            break;
          case 'ACCOUNT_NOT_ACTIVE':
            _showMessage(
              'ACCOUNT NOT ACTIVE',
              'Your account is not active or your player profile is unavailable. '
                  'Please contact RKAAN administration.',
            );
            break;
          case 'PHONE_NUMBER_MISSING':
            _showMessage(
              'PHONE NUMBER MISSING',
              'Please add a valid 10-digit mobile number in your player profile, '
                  'then try joining again.',
            );
            break;
          default:
            debugPrint(
              'Tournament join failed (${result.statusCode}): ${result.body}',
            );
            _showGenericError();
        }
        return;
      }

      final chargedAmount =
          (data['entryFee'] as num?)?.toDouble() ?? 0.0;
      final balanceAfter =
          (data['balanceAfter'] as num?)?.toDouble();
      final actualPrizePool =
          data['prizePool']?.toString().trim().isNotEmpty == true
              ? data['prizePool'].toString()
              : _displayPrizePool;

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
            'Registration Successful!',
            style: TextStyle(color: Colors.white),
          ),
          content: Text(
            'Your tournament slot has been reserved.\n\n'
            'Entry fee deducted: ₹${chargedAmount.toStringAsFixed(2)}'
            '${balanceAfter == null ? '' : '\nWallet balance: ₹${balanceAfter.toStringAsFixed(2)}'}'
            '\n\nA debit transaction has been added to your wallet history.',
            style: const TextStyle(color: Colors.white70),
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
                  'SECURE WALLET PAYMENT • INSTANT SLOT RESERVATION',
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
