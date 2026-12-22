import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class WalletScreen extends StatelessWidget {
  const WalletScreen({super.key});

  static const red = Color(0xFFE50914);
  static const background = Color(0xFF090909);
  static const card = Color(0xFF191919);
  static const double minimumWithdrawal = 30;

  String money(num value) => '₹${value.toStringAsFixed(2)}';

  double readBalance(Map<String, dynamic> data) {
    final value = data['walletBalance'];
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  DateTime? readDate(dynamic value) =>
      value is Timestamp ? value.toDate().toLocal() : null;

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return const Scaffold(
        backgroundColor: background,
        body: Center(child: Text('Please sign in to view your wallet.')),
      );
    }

    final db = FirebaseFirestore.instance;
    final userRef = db.collection('users').doc(user.uid);
    final transactionsQuery = db.collection('wallet_transactions')
        .where('userId', isEqualTo: user.uid).limit(100);
    final requestsQuery = db.collection('withdrawal_requests')
        .where('userId', isEqualTo: user.uid).limit(50);

    return Scaffold(
      backgroundColor: background,
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: userRef.snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.hasError) return _message('Could not load wallet balance.');
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: red));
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
                final ad = readDate(a.data()['createdAt']);
                final bd = readDate(b.data()['createdAt']);
                if (ad == null) return 1;
                if (bd == null) return -1;
                return bd.compareTo(ad);
              });
              final credited = docs.fold<double>(0, (sum, doc) {
                final d = doc.data();
                return sum + (d['type'] == 'CREDIT' && d['amount'] is num
                    ? (d['amount'] as num).toDouble() : 0);
              });
              final debited = docs.fold<double>(0, (sum, doc) {
                final d = doc.data();
                return sum + (d['type'] == 'DEBIT' && d['amount'] is num
                    ? (d['amount'] as num).toDouble() : 0);
              });

              return SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  _balanceCard(balance),
                  const SizedBox(height: 25),
                  _sectionTitle('WALLET ACTIONS'),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: _actionButton(
                      icon: Icons.add_circle_outline, title: 'ADD MONEY',
                      onTap: () => _showInfo(context, 'Add Money'))),
                    const SizedBox(width: 12),
                    Expanded(child: _actionButton(
                      icon: Icons.account_balance, title: 'WITHDRAW',
                      onTap: () => _showWithdrawalDialog(context, user.uid, balance))),
                  ]),
                  const SizedBox(height: 25),
                  _sectionTitle('BALANCE BREAKDOWN'),
                  const SizedBox(height: 14),
                  _balanceRow('Total credited (last 100 records)', money(credited), Icons.arrow_downward),
                  _balanceRow('Total debited (last 100 records)', money(debited), Icons.arrow_upward),
                  const SizedBox(height: 25),
                  _sectionTitle('WITHDRAWAL REQUESTS'),
                  const SizedBox(height: 14),
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: requestsQuery.snapshots(),
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return _message('Could not load withdrawal requests.');
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(child: CircularProgressIndicator(color: red));
                      }
                      final requests = [...?snapshot.data?.docs];
                      requests.sort((a, b) {
                        final ad = readDate(a.data()['createdAt']);
                        final bd = readDate(b.data()['createdAt']);
                        if (ad == null) return 1;
                        if (bd == null) return -1;
                        return bd.compareTo(ad);
                      });
                      if (requests.isEmpty) {
                        return _emptyBox('NO WITHDRAWAL REQUESTS', 'Your submitted requests will appear here.');
                      }
                      return Column(children: requests.map(_requestCard).toList());
                    },
                  ),
                  const SizedBox(height: 25),
                  _sectionTitle('TRANSACTION HISTORY'),
                  const SizedBox(height: 14),
                  if (txSnapshot.hasError) _message('Could not load transactions.')
                  else if (docs.isEmpty) _emptyBox('NO TRANSACTIONS YET', 'Your wallet activity will appear here.')
                  else ...docs.map(_transactionCard),
                  const SizedBox(height: 20),
                  const Text(
                    'Withdrawal requests are subject to admin review. Submitting a request does not mean payment has been made.',
                    style: TextStyle(color: Colors.white38, fontSize: 10, height: 1.5),
                  ),
                ]),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _showWithdrawalDialog(BuildContext context, String userId, double balance) async {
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
          title: const Text('WITHDRAW MONEY', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900)),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Available wallet balance: ${money(balance)}', style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(color: Colors.white),
                  decoration: _decoration('Withdrawal amount (₹)'),
                  validator: (value) {
                    final amount = double.tryParse((value ?? '').trim());
                    if (amount == null || !amount.isFinite) return 'Enter a valid amount.';
                    if (amount < minimumWithdrawal) return 'Minimum withdrawal is ₹30.';
                    if (amount > balance) return 'Amount exceeds your wallet balance.';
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
                    if (!RegExp(r'^[A-Za-z0-9._-]{2,256}@[A-Za-z0-9.-]{2,64}$').hasMatch(upi)) {
                      return 'Enter a valid UPI ID.';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your balance will not be deducted at this stage. The admin will review your request.',
                  style: TextStyle(color: Colors.white54, fontSize: 11),
                ),
              ]),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('CANCEL', style: TextStyle(color: Colors.white70)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: red, foregroundColor: Colors.white),
              onPressed: saving ? null : () async {
                if (!formKey.currentState!.validate()) return;
                final amount = double.parse(amountController.text.trim());
                setDialogState(() => saving = true);
                try {
                  final requestRef = FirebaseFirestore.instance.collection('withdrawal_requests').doc();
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
                    const SnackBar(content: Text('Withdrawal request submitted.'), backgroundColor: Colors.green),
                  );
                } catch (error) {
                  setDialogState(() => saving = false);
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    SnackBar(content: Text('Could not submit request. Check Firestore rules. $error'), backgroundColor: red),
                  );
                }
              },
              child: saving
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Text('SUBMIT REQUEST'),
            ),
          ],
        ),
      ),
    );
    amountController.dispose();
    upiController.dispose();
  }

  Widget _requestCard(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    final status = data['status']?.toString() ?? 'Pending';
    final amount = data['amount'] is num ? (data['amount'] as num).toDouble() : 0.0;
    final date = readDate(data['createdAt']);
    final dateText = date == null ? 'Date pending' : '${date.day}/${date.month}/${date.year}';
    final statusColor = status == 'Approved' || status == 'Paid'
        ? Colors.greenAccent : status == 'Rejected' ? Colors.redAccent : Colors.orangeAccent;

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white12)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(money(amount), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 17))),
          Text(status.toUpperCase(), style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11)),
        ]),
        const SizedBox(height: 7),
        Text('UPI: ${data['upiId'] ?? ''}', style: const TextStyle(color: Colors.white70, fontSize: 12)),
        Text('Submitted: $dateText', style: const TextStyle(color: Colors.white38, fontSize: 10)),
        if ((data['rejectionReason']?.toString() ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text('Reason: ${data['rejectionReason']}', style: const TextStyle(color: Colors.redAccent, fontSize: 11)),
          ),
      ]),
    );
  }

  Widget _balanceCard(double balance) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(18),
      gradient: const LinearGradient(colors: [Color(0xFFB30C18), Color(0xFF570811), Color(0xFF1B080A)], begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: Border.all(color: red.withOpacity(0.5)),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('TOTAL WALLET BALANCE', style: TextStyle(color: Colors.white70, fontSize: 11)),
      const SizedBox(height: 12),
      Text(money(balance), style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: Colors.white)),
      const SizedBox(height: 20),
      const Text('RKAAN ESPORTS WALLET', style: TextStyle(color: Colors.white70, fontSize: 10)),
    ]),
  );

  Widget _sectionTitle(String title) => Row(children: [
    Container(width: 4, height: 19, color: red),
    const SizedBox(width: 10),
    Text(title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13, letterSpacing: 1, color: Colors.white)),
  ]);

  Widget _actionButton({required IconData icon, required String title, required VoidCallback onTap}) => SizedBox(
    height: 105,
    child: Material(
      color: card,
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(13),
        child: Container(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white12)),
          child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
            Icon(icon, color: red, size: 29),
            const SizedBox(height: 10),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: Colors.white)),
          ]),
        ),
      ),
    ),
  );

  Widget _balanceRow(String title, String amount, IconData icon) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
    child: Row(children: [
      Icon(icon, color: red, size: 21),
      const SizedBox(width: 12),
      Expanded(child: Text(title, style: const TextStyle(color: Colors.white70, fontSize: 12))),
      Text(amount, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: Colors.white)),
    ]),
  );

  Widget _transactionCard(QueryDocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data();
    final isCredit = data['type'] == 'CREDIT';
    final amount = data['amount'] is num ? (data['amount'] as num).toDouble() : 0.0;
    final date = readDate(data['createdAt']);
    final dateText = date == null ? 'Date pending' : '${date.day}/${date.month}/${date.year}';
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.white10)),
      child: Row(children: [
        Icon(isCredit ? Icons.arrow_downward : Icons.arrow_upward, color: isCredit ? Colors.greenAccent : Colors.redAccent),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(isCredit ? 'Money credited' : 'Money debited', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          Text(data['reason']?.toString() ?? 'Wallet transaction', style: const TextStyle(color: Colors.white70, fontSize: 11)),
          Text('$dateText • ${document.id}', style: const TextStyle(color: Colors.white38, fontSize: 9)),
        ])),
        Text('${isCredit ? '+' : '-'}${money(amount)}', style: TextStyle(color: isCredit ? Colors.greenAccent : Colors.redAccent, fontWeight: FontWeight.w900)),
      ]),
    );
  }

  Widget _emptyBox(String title, String subtitle) => Container(
    width: double.infinity,
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 14),
    decoration: BoxDecoration(color: card, borderRadius: BorderRadius.circular(13), border: Border.all(color: Colors.white10)),
    child: Column(children: [
      const Icon(Icons.receipt_long, size: 38, color: Colors.white24),
      const SizedBox(height: 10),
      Text(title, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
      const SizedBox(height: 6),
      Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white54, fontSize: 11)),
    ]),
  );

  Widget _message(String message) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
    ),
  );

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: Colors.white60),
    filled: true,
    fillColor: background,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(9)),
    enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: Colors.white24)),
    focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(9), borderSide: const BorderSide(color: red)),
  );

  void _showInfo(BuildContext context, String action) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: card,
        title: Text(action),
        content: const Text('This action is not enabled yet. Please contact RKAAN ESPORTS support.', style: TextStyle(color: Colors.white70)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('OK', style: TextStyle(color: red))),
        ],
      ),
    );
  }
}
