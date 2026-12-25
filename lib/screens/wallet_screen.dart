import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});

  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int _selectedActivityTab = 0;
  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  static const double minimumWithdrawal = 30;
  static const double minimumAddMoney = 15;

  static const String supabaseUrl =
      'https://gvkjiqowoxiwlfcflgwi.supabase.co';

  static const String supabasePublishableKey =
      'sb_publishable_oPUTM8kcPbGlRdDBMAWxIA_8eCgy6AG';

  // The deployed Edge Function URL path shown in Supabase is super-function.
  static const String supabaseFunctionName = 'super-function';

  String money(num value) => '₹${value.toStringAsFixed(2)}';

  double readBalance(Map<String, dynamic> data) {
    final value = data['walletBalance'];
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  DateTime? readDate(dynamic value) {
    if (value is Timestamp) return value.toDate().toLocal();
    if (value is DateTime) return value.toLocal();
    if (value is String && value.trim().isNotEmpty) {
      return DateTime.tryParse(value)?.toLocal();
    }
    return null;
  }

  DateTime? readActivityDate(
    Map<String, dynamic> data,
    String documentId,
  ) {
    final directDate = readDate(
      data['createdAt'] ?? data['timestamp'] ?? data['date'] ?? data['updatedAt'],
    );
    if (directDate != null) return directDate;

    // PayQ order IDs are generated as RKAAN_<milliseconds>_<random>.
    // Use that timestamp only as a display-order fallback when createdAt
    // is absent; this does not alter or create any Firestore data.
    final match = RegExp(r'(?:PAYQ_)?RKAAN_(\d{13})_').firstMatch(documentId);
    if (match != null) {
      final milliseconds = int.tryParse(match.group(1)!);
      if (milliseconds != null) {
        return DateTime.fromMillisecondsSinceEpoch(milliseconds).toLocal();
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(
          child: Text('Please sign in to view your wallet.'),
        ),
      );
    }

    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(user.uid);

    final transactionsQuery = db
        .collection('wallet_transactions')
        .where('userId', isEqualTo: user.uid)
        .limit(100);

    final requestsQuery = db
        .collection('withdrawal_requests')
        .where('userId', isEqualTo: user.uid)
        .limit(50);

    return Scaffold(
      backgroundColor: background,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userRef.snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.hasError) {
            return _message('Could not load wallet balance.');
          }

          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: red),
            );
          }

          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return _message('Wallet profile not found.');
          }

          final balance = readBalance(userSnapshot.data!.data() ?? {});

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: transactionsQuery.snapshots(),
            builder: (context, txSnapshot) {
              final docs = [...?txSnapshot.data?.docs];

              docs.sort((a, b) {
                final ad = readActivityDate(a.data(), a.id);
                final bd = readActivityDate(b.data(), b.id);
                if (ad == null && bd == null) return b.id.compareTo(a.id);
                if (ad == null) return 1;
                if (bd == null) return -1;
                final byDate = bd.compareTo(ad);
                return byDate != 0 ? byDate : b.id.compareTo(a.id);
              });

              final credited = docs.fold<double>(0, (sum, doc) {
                final d = doc.data();
                return sum +
                    (d['type'] == 'CREDIT' && d['amount'] is num
                        ? (d['amount'] as num).toDouble()
                        : 0);
              });

              final debited = docs.fold<double>(0, (sum, doc) {
                final d = doc.data();
                return sum +
                    (d['type'] == 'DEBIT' && d['amount'] is num
                        ? (d['amount'] as num).toDouble()
                        : 0);
              });

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _balanceCard(balance),
                    const SizedBox(height: 25),
                    _sectionTitle('WALLET ACTIONS'),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: _actionButton(
                            icon: Icons.add_circle_outline,
                            title: 'ADD MONEY',
                            onTap: () => _showAddMoneyDialog(context),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _actionButton(
                            icon: Icons.account_balance,
                            title: 'WITHDRAW',
                            onTap: () => _showWithdrawalDialog(
                              context,
                              user.uid,
                              balance,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    _sectionTitle('BALANCE BREAKDOWN'),
                    const SizedBox(height: 14),
                    _balanceRow(
                      'Total credited (last 100 records)',
                      money(credited),
                      Icons.arrow_downward,
                    ),
                    _balanceRow(
                      'Total debited (last 100 records)',
                      money(debited),
                      Icons.arrow_upward,
                    ),
                    const SizedBox(height: 25),
                    _sectionTitle('WALLET ACTIVITY'),
                    const SizedBox(height: 14),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _activityTabButton(
                              title: 'TRANSACTIONS',
                              selected: _selectedActivityTab == 0,
                              onTap: () => setState(() => _selectedActivityTab = 0),
                            ),
                          ),
                          Expanded(
                            child: _activityTabButton(
                              title: 'WITHDRAWALS',
                              selected: _selectedActivityTab == 1,
                              onTap: () => setState(() => _selectedActivityTab = 1),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_selectedActivityTab == 0) ...[
                      if (txSnapshot.hasError)
                        _message('Could not load transactions.')
                      else if (docs.isEmpty)
                        _emptyBox(
                          'NO TRANSACTIONS YET',
                          'Deposits, credits and debits will appear here.',
                        )
                      else
                        ...docs.map(_transactionCard),
                    ] else
                      StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                        stream: requestsQuery.snapshots(),
                        builder: (context, requestSnapshot) {
                          if (requestSnapshot.hasError) {
                            return _message('Could not load withdrawal requests.');
                          }
                          if (requestSnapshot.connectionState == ConnectionState.waiting) {
                            return const Center(
                              child: CircularProgressIndicator(color: red),
                            );
                          }

                          final requests = [...?requestSnapshot.data?.docs];
                          requests.sort((a, b) {
                            final ad = readActivityDate(a.data(), a.id);
                            final bd = readActivityDate(b.data(), b.id);
                            if (ad == null && bd == null) return b.id.compareTo(a.id);
                            if (ad == null) return 1;
                            if (bd == null) return -1;
                            final byDate = bd.compareTo(ad);
                            return byDate != 0 ? byDate : b.id.compareTo(a.id);
                          });

                          if (requests.isEmpty) {
                            return _emptyBox(
                              'NO WITHDRAWALS YET',
                              'Your submitted withdrawal requests will appear here.',
                            );
                          }

                          return Column(
                            children: requests.map(_requestCard).toList(),
                          );
                        },
                      ),
                    const SizedBox(height: 20),
                    const Text(
                      'Withdrawal requests are subject to admin review. '
                      'A submitted request is not a completed withdrawal.',
                      style: TextStyle(
                        color: Colors.white38,
                        fontSize: 10,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showWithdrawalDialog(
    BuildContext context,
    String userId,
    double balance,
  ) async {
    final amountController = TextEditingController();
    final upiController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          backgroundColor: card,
          title: const Text(
            'WITHDRAW MONEY',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Available wallet balance: ${money(balance)}',
                    style: const TextStyle(color: Colors.white70),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: amountController,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    style: const TextStyle(color: Colors.white),
                    decoration: _decoration('Withdrawal amount (₹)'),
                    validator: (value) {
                      final amount =
                          double.tryParse((value ?? '').trim());
                      if (amount == null || !amount.isFinite) {
                        return 'Enter a valid amount.';
                      }
                      if (amount < minimumWithdrawal) {
                        return 'Minimum withdrawal is ₹30.';
                      }
                      if (amount > balance) {
                        return 'Amount exceeds your wallet balance.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: upiController,
                    keyboardType: TextInputType.emailAddress,
                    style: const TextStyle(color: Colors.white),
                    decoration: _decoration('Your UPI ID'),
                    validator: (value) {
                      final upi = (value ?? '').trim();
                      if (upi.isEmpty) return 'Enter your UPI ID.';
                      if (!RegExp(
                        r'^[A-Za-z0-9._-]{2,256}@[A-Za-z0-9.-]{2,64}$',
                      ).hasMatch(upi)) {
                        return 'Enter a valid UPI ID.';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Your balance will not be deducted at this stage. '
                    'The admin will review your request.',
                    style: TextStyle(
                      color: Colors.white54,
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed:
                  saving ? null : () => Navigator.pop(dialogContext),
              child: const Text(
                'CANCEL',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
              ),
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      final amount =
                          double.parse(amountController.text.trim());

                      setDialogState(() => saving = true);

                      try {
                        final requestRef = FirebaseFirestore.instance
                            .collection('withdrawal_requests')
                            .doc();

                        await requestRef.set({
                          'userId': userId,
                          'amount': amount,
                          'upiId': upiController.text.trim(),
                          'status': 'Pending',
                          'createdAt': FieldValue.serverTimestamp(),
                        });

                        if (!context.mounted) return;

                        Navigator.pop(dialogContext);

                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Withdrawal request submitted.'),
                            backgroundColor: Colors.green,
                          ),
                        );
                      } catch (error) {
                        setDialogState(() => saving = false);

                        ScaffoldMessenger.of(dialogContext).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Could not submit request. '
                              'Check Firestore rules. $error',
                            ),
                            backgroundColor: red,
                          ),
                        );
                      }
                    },
              child: saving
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('SUBMIT REQUEST'),
            ),
          ],
        ),
      ),
    );

    amountController.dispose();
    upiController.dispose();
  }

  Widget _activityTabButton({
    required String title,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? red : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(9),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
          child: Center(
            child: Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _requestCard(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final status = data['status']?.toString() ?? 'Pending';

    final amount = data['amount'] is num
        ? (data['amount'] as num).toDouble()
        : 0.0;

    final date = readDate(data['createdAt']);
    final dateText = date == null
        ? 'Date pending'
        : '${date.day}/${date.month}/${date.year}';

    final statusColor =
        status == 'Approved' || status == 'Paid'
            ? Colors.greenAccent
            : status == 'Rejected'
                ? Colors.redAccent
                : Colors.orangeAccent;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  money(amount),
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 17,
                  ),
                ),
              ),
              Text(
                status.toUpperCase(),
                style: TextStyle(
                  color: statusColor,
                  fontWeight: FontWeight.bold,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Text(
            'UPI: ${data['upiId'] ?? ''}',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
            ),
          ),
          Text(
            'Submitted: $dateText',
            style: const TextStyle(
              color: Colors.white38,
              fontSize: 10,
            ),
          ),
          if ((data['rejectionReason']?.toString() ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                'Reason: ${data['rejectionReason']}',
                style: const TextStyle(
                  color: Colors.redAccent,
                  fontSize: 11,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _balanceCard(double balance) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: const LinearGradient(
            colors: [
              Color(0xFFB30C18),
              Color(0xFF570811),
              Color(0xFF1B080A),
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
              'TOTAL WALLET BALANCE',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              money(balance),
              style: const TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'RKAAN ESPORTS WALLET',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 10,
              ),
            ),
          ],
        ),
      );

  Widget _sectionTitle(String title) => Row(
        children: [
          Container(width: 4, height: 19, color: red),
          const SizedBox(width: 10),
          Text(
            title,
            style: const TextStyle(
              fontWeight: FontWeight.w900,
              fontSize: 13,
              letterSpacing: 1,
              color: Colors.white,
            ),
          ),
        ],
      );

  Widget _actionButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) =>
      SizedBox(
        height: 105,
        child: Material(
          color: card,
          borderRadius: BorderRadius.circular(13),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(13),
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, color: red, size: 29),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

  Widget _balanceRow(String title, String amount, IconData icon) =>
      Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            Icon(icon, color: red, size: 21),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                ),
              ),
            ),
            Text(
              amount,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Colors.white,
              ),
            ),
          ],
        ),
      );

  Widget _transactionCard(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final isCredit = data['type'] == 'CREDIT';

    final amount = data['amount'] is num
        ? (data['amount'] as num).toDouble()
        : 0.0;

    final date = readDate(data['createdAt']);
    final dateText = date == null
        ? 'Date pending'
        : '${date.day}/${date.month}/${date.year}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        children: [
          Icon(
            isCredit ? Icons.arrow_downward : Icons.arrow_upward,
            color: isCredit ? Colors.greenAccent : Colors.redAccent,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCredit ? 'Money credited' : 'Money debited',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  data['reason']?.toString() ?? 'Wallet transaction',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                Text(
                  '$dateText • ${document.id}',
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isCredit ? '+' : '-'}${money(amount)}',
            style: TextStyle(
              color: isCredit ? Colors.greenAccent : Colors.redAccent,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyBox(String title, String subtitle) => Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(
          vertical: 28,
          horizontal: 14,
        ),
        decoration: BoxDecoration(
          color: card,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white10),
        ),
        child: Column(
          children: [
            const Icon(
              Icons.receipt_long,
              size: 38,
              color: Colors.white24,
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 11,
              ),
            ),
          ],
        ),
      );

  Widget _message(String message) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.white70),
          ),
        ),
      );

  InputDecoration _decoration(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: Colors.white60),
        filled: true,
        fillColor: background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: Colors.white24),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: red),
        ),
      );

  Future<Map<String, dynamic>> _callPayqFunction(
    String action,
    Map<String, dynamic> body,
  ) async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      throw Exception('Please sign in again.');
    }

    final idToken = await currentUser.getIdToken(true);

    if (idToken == null || idToken.isEmpty) {
      throw Exception(
        'Could not verify your login. Please sign in again.',
      );
    }

    final uri = Uri.parse(
      '$supabaseUrl/functions/v1/$supabaseFunctionName?action=$action',
    );

    final client = HttpClient();

    try {
      final request =
          await client.postUrl(uri).timeout(
                const Duration(seconds: 25),
              );

      request.headers.set(
        HttpHeaders.contentTypeHeader,
        'application/json',
      );
      request.headers.set('apikey', supabasePublishableKey);
      request.headers.set(
        HttpHeaders.authorizationHeader,
        'Bearer $idToken',
      );

      request.write(jsonEncode(body));

      final response =
          await request.close().timeout(
                const Duration(seconds: 35),
              );

      final responseText =
          await response.transform(utf8.decoder).join();

      dynamic decoded;

      try {
        decoded = jsonDecode(responseText);
      } catch (_) {
        throw Exception(
          'Payment server returned an unreadable response.',
        );
      }

      if (decoded is! Map<String, dynamic>) {
        throw Exception(
          'Unexpected response from payment server.',
        );
      }

      if (response.statusCode < 200 ||
          response.statusCode >= 300) {
        throw Exception(
          decoded['error']?.toString() ??
              'Payment request failed (${response.statusCode}).',
        );
      }

      return decoded;
    } finally {
      client.close(force: true);
    }
  }

  Future<void> _showAddMoneyDialog(BuildContext context) async {
    final amountController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    bool processing = false;
    String statusText = 'Enter the amount you want to add.';

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          backgroundColor: card,
          title: const Text(
            'ADD MONEY',
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: amountController,
                  enabled: !processing,
                  autofocus: true,
                  keyboardType:
                      const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  style: const TextStyle(color: Colors.white),
                  decoration: _decoration('Amount (₹)'),
                  validator: (value) {
                    final amount =
                        double.tryParse((value ?? '').trim());

                    if (amount == null || !amount.isFinite) {
                      return 'Enter a valid amount.';
                    }
                    if (amount < minimumAddMoney) {
                      return 'Minimum add-money amount is ₹15.';
                    }
                    if (amount > 100000) {
                      return 'Maximum amount is ₹1,00,000.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Text(
                  statusText,
                  style: const TextStyle(
                    color: Colors.white60,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Your wallet is credited only after PayQ payment '
                  'verification. Do not close the app until you '
                  'return from payment.',
                  style: TextStyle(
                    color: Colors.white38,
                    fontSize: 10,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: processing
                  ? null
                  : () => Navigator.pop(dialogContext),
              child: const Text(
                'CANCEL',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: red,
                foregroundColor: Colors.white,
              ),
              onPressed: processing
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) {
                        return;
                      }

                      final amount =
                          double.parse(amountController.text.trim());

                      setDialogState(() {
                        processing = true;
                        statusText =
                            'Creating your secure payment order...';
                      });

                      try {
                        final created = await _callPayqFunction(
                          'create-order',
                          {'amount': amount},
                        );

                        final orderId =
                            created['order_id']?.toString() ?? '';
                        final paymentUrl =
                            created['payment_url']?.toString() ?? '';
                        final paymentUri = Uri.tryParse(paymentUrl);

                        if (orderId.isEmpty ||
                            paymentUri == null ||
                            paymentUri.scheme != 'https' ||
                            paymentUri.host != 'payq.cc') {
                          throw Exception(
                            'Payment link was missing or invalid. '
                            'Please try again.',
                          );
                        }

                        final opened = await launchUrl(
                          paymentUri,
                          mode: LaunchMode.externalApplication,
                        );

                        if (!opened) {
                          throw Exception(
                            'Could not open the PayQ payment page.',
                          );
                        }

                        setDialogState(() {
                          statusText =
                              'Complete the UPI payment. '
                              'Checking for confirmation...';
                        });

                        // Only the server webhook credits the wallet.
                        // The app checks the server-created transaction.
                        final transactionRef = FirebaseFirestore.instance
                            .collection('wallet_transactions')
                            .doc('PAYQ_$orderId');

                        bool credited = false;

                        for (var attempt = 0; attempt < 45; attempt++) {
                          await Future.delayed(
                            const Duration(seconds: 4),
                          );

                          try {
                            await _callPayqFunction(
                              'check-order',
                              {'order_id': orderId},
                            );

                            final transaction =
                                await transactionRef.get();

                            if (transaction.exists) {
                              credited = true;
                              break;
                            }
                          } catch (_) {
                            // Temporary network issues do not create credits.
                          }

                          if (!dialogContext.mounted) return;

                          setDialogState(() {
                            statusText =
                                'Waiting for verified payment confirmation...';
                          });
                        }

                        if (!dialogContext.mounted) return;

                        if (credited) {
                          Navigator.pop(dialogContext);

                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'Payment verified. Wallet balance updated.',
                              ),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } else {
                          setDialogState(() {
                            processing = false;
                            statusText =
                                'Payment is not confirmed yet. '
                                'If you paid, wait a little and reopen '
                                'your wallet. Do not pay again immediately.';
                          });
                        }
                      } catch (error) {
                        if (!dialogContext.mounted) return;

                        setDialogState(() {
                          processing = false;
                          statusText = error
                              .toString()
                              .replaceFirst('Exception: ', '');
                        });
                      }
                    },
              child: processing
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('CONTINUE TO PAY'),
            ),
          ],
        ),
      ),
    );

    amountController.dispose();
  }
}
