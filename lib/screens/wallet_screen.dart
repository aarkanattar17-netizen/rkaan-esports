import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);

  String money(num value) => '₹${value.toStringAsFixed(2)}';

  double readBalance(Map<String, dynamic> data) {
    final value = data['walletBalance'];
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  DateTime? readDate(dynamic value) {
    if (value is Timestamp) return value.toDate().toLocal();
    if (value is DateTime) return value.toLocal();
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(
          child: Text(
            'Please sign in to view your wallet.',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    final userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
    final transactionsQuery = FirebaseFirestore.instance
        .collection('wallet_transactions')
        .where('userId', isEqualTo: user.uid)
        .limit(100);

    return Scaffold(
      backgroundColor: background,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userRef.snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.hasError) {
            return _message('Could not load wallet balance. Please try again.');
          }
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: red),
            );
          }
          if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
            return _message('Wallet profile not found for this account.');
          }

          final userData = userSnapshot.data!.data() ?? <String, dynamic>{};
          final balance = readBalance(userData);

          return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: transactionsQuery.snapshots(),
            builder: (context, transactionSnapshot) {
              final docs = [...?transactionSnapshot.data?.docs];
              docs.sort((a, b) {
                final aDate = readDate(a.data()['createdAt']);
                final bDate = readDate(b.data()['createdAt']);
                if (aDate == null && bDate == null) return 0;
                if (aDate == null) return 1;
                if (bDate == null) return -1;
                return bDate.compareTo(aDate);
              });

              final credited = docs.fold<double>(0, (total, doc) {
                final data = doc.data();
                if (data['type'] == 'CREDIT' && data['amount'] is num) {
                  return total + (data['amount'] as num).toDouble();
                }
                return total;
              });

              final debited = docs.fold<double>(0, (total, doc) {
                final data = doc.data();
                if (data['type'] == 'DEBIT' && data['amount'] is num) {
                  return total + (data['amount'] as num).toDouble();
                }
                return total;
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
                            onTap: () => _showInfo(context, 'Add Money'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _actionButton(
                            icon: Icons.account_balance,
                            title: 'WITHDRAW',
                            onTap: () => _showInfo(context, 'Withdraw'),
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
                    _sectionTitle('TRANSACTION HISTORY'),
                    const SizedBox(height: 14),
                    if (transactionSnapshot.hasError)
                      _message(
                        'Could not load transactions. Please try again later.',
                      )
                    else if (transactionSnapshot.connectionState ==
                            ConnectionState.waiting &&
                        docs.isEmpty)
                      const Center(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: CircularProgressIndicator(color: red),
                        ),
                      )
                    else if (docs.isEmpty)
                      _emptyTransactions()
                    else
                      ...docs.map((doc) => _transactionCard(doc)),
                    const SizedBox(height: 20),
                    const Text(
                      'Wallet balance and transaction records are read from your RKAAN ESPORTS account.',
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

  Widget _balanceCard(double balance) {
    return Container(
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
              letterSpacing: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '₹${balance.toStringAsFixed(2)}',
            style: const TextStyle(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              const Icon(
                Icons.shield_outlined,
                color: Colors.white70,
                size: 17,
              ),
              const SizedBox(width: 7),
              Text(
                'RKAAN ESPORTS WALLET',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.8),
                  fontSize: 10,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ],
      ),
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
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _actionButton({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return SizedBox(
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
  }

  Widget _balanceRow(String title, String amount, IconData icon) {
    return Container(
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
  }

  Widget _transactionCard(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
  ) {
    final data = document.data();
    final type = data['type']?.toString() ?? 'UNKNOWN';
    final isCredit = type == 'CREDIT';
    final amountValue = data['amount'];
    final amount = amountValue is num ? amountValue.toDouble() : 0.0;
    final date = readDate(data['createdAt']);
    final dateText = date == null
        ? 'Date pending'
        : '${date.day.toString().padLeft(2, '0')}/'
            '${date.month.toString().padLeft(2, '0')}/${date.year} '
            '${date.hour.toString().padLeft(2, '0')}:'
            '${date.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            backgroundColor: (isCredit ? Colors.green : Colors.red)
                .withOpacity(0.14),
            child: Icon(
              isCredit ? Icons.arrow_downward : Icons.arrow_upward,
              color: isCredit ? Colors.greenAccent : Colors.redAccent,
            ),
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
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data['reason']?.toString() ?? 'Wallet transaction',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$dateText\nTransaction ID: ${document.id}',
                  style: const TextStyle(
                    color: Colors.white38,
                    fontSize: 9,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '${isCredit ? '+' : '-'}₹${amount.toStringAsFixed(2)}',
            style: TextStyle(
              color: isCredit ? Colors.greenAccent : Colors.redAccent,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyTransactions() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 30),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: Colors.white10),
      ),
      child: const Column(
        children: [
          Icon(Icons.receipt_long, size: 42, color: Colors.white24),
          SizedBox(height: 12),
          Text(
            'NO TRANSACTIONS YET',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 12,
              color: Colors.white,
            ),
          ),
          SizedBox(height: 7),
          Text(
            'Your wallet activity will appear here.',
            style: TextStyle(color: Colors.white54, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _message(String message) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
      ),
    );
  }

  void _showInfo(BuildContext context, String action) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: card,
        title: Text(action),
        content: const Text(
          'This action is not enabled yet. Please contact RKAAN ESPORTS support.',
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
}
