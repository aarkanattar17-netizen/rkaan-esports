import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AccountSuspendedException implements Exception {}

class TournamentRegistrationScreen extends StatefulWidget {
  final String tournamentName;
  final String mode;
  final String mapName;
  final String entryFee;
  final String prizePool;

  const TournamentRegistrationScreen({
    super.key,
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
  final mobileController = TextEditingController();

  bool confirmed = false;
  bool isSaving = false;

  @override
  void dispose() {
    usernameController.dispose();
    characterIdController.dispose();
    mobileController.dispose();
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

      final tournamentKey =
          '${widget.tournamentName.trim()}|'
          '${widget.mode.trim()}|'
          '${widget.mapName.trim()}';

      final encodedKey = base64Url
          .encode(utf8.encode(tournamentKey))
          .replaceAll('=', '');

      // One registration document per player per tournament.
      final registrationRef = firestore
          .collection('tournament_registrations')
          .doc('${user.uid}_$encodedKey');

      final userRef = firestore.collection('users').doc(user.uid);

      final username = usernameController.text.trim();
      final characterId = characterIdController.text.trim();
      final mobile = mobileController.text.trim();

      final saved = await firestore.runTransaction<bool>(
        (transaction) async {
          // Read the player's account status inside the transaction.
          // Missing accountStatus is treated as Active for older accounts.
          final playerProfile = await transaction.get(userRef);
          final accountStatus =
              playerProfile.data()?['accountStatus']?.toString() ?? 'Active';

          if (accountStatus == 'Suspended') {
            throw AccountSuspendedException();
          }

          final existing = await transaction.get(registrationRef);

          if (existing.exists) {
            return false;
          }

          transaction.set(registrationRef, {
            'userId': user.uid,
            'email': user.email ?? '',
            'tournamentName': widget.tournamentName,
            'mode': widget.mode,
            'mapName': widget.mapName,
            'entryFee': widget.entryFee,
            'prizePool': widget.prizePool,
            'username': username,
            'characterId': characterId,
            'mobile': mobile,
            'status': 'Registered',
            'registeredAt': FieldValue.serverTimestamp(),
          });

          transaction.set(
            userRef,
            {
              'bgmiUsername': username,
              'bgmiCharacterId': characterId,
              'phone': mobile,
              'updatedAt': FieldValue.serverTimestamp(),
            },
            SetOptions(merge: true),
          );

          return true;
        },
      );

      if (!mounted) return;

      if (saved) {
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
              'Your tournament registration has been saved to Firebase. '
              'Your details are linked to your player account. '
              'No payment has been collected and an official match slot '
              'has not yet been confirmed.',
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
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'You have already registered for this tournament.',
            ),
          ),
        );
      }
    } on AccountSuspendedException {
      if (mounted) {
        await showDialog<void>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            backgroundColor: card,
            title: const Text(
              'ACCOUNT SUSPENDED',
              style: TextStyle(
                color: red,
                fontWeight: FontWeight.w900,
              ),
            ),
            content: const Text(
              'Your RKAAN ESPORTS account is currently suspended. '
              'You cannot register for new tournaments. Please contact '
              'the tournament administration for assistance.',
              style: TextStyle(color: Colors.white70),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('OK', style: TextStyle(color: red)),
              ),
            ],
          ),
        );
      }
    } catch (e) {
      debugPrint('Registration error: $e');

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save registration. Please check your connection '
              'and try again.',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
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
              const SizedBox(height: 17),
              _inputField(
                controller: mobileController,
                label: 'Mobile Number',
                hint: 'Enter your 10-digit mobile number',
                icon: Icons.phone_android,
                keyboardType: TextInputType.phone,
                maxLength: 10,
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
                    setState(() {
                      confirmed = value ?? false;
                    });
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
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _summary('ENTRY FEE', widget.entryFee),
              _summary('PRIZE POOL', widget.prizePool),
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
          style: const TextStyle(color: Colors.white60, fontSize: 9),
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
        Container(width: 4, height: 19, color: red),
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
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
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
            hintStyle: const TextStyle(color: Colors.white38, fontSize: 12),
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

            if (text.isEmpty) return 'This field is required';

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
                'SAVE REGISTRATION',
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.3,
                ),
              ),
      ),
    );
  }
}
