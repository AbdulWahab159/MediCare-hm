import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/bill.dart';
import '../providers/hms_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/hms_widgets.dart';

class BillingScreen extends StatefulWidget {
  const BillingScreen({super.key});

  @override
  State<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends State<BillingScreen> {
  BillStatus? _filter;

  Future<void> _markBillPaid(HmsProvider provider, String billId) async {
    try {
      await provider.markBillPaid(billId);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Payment recorded successfully.'),
          backgroundColor: AppColors.primary,
        ),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(hmsErrorMessage(error)),
          backgroundColor: AppColors.coralAlert,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HmsProvider>();
    final allBills = provider.visibleBills;
    final bills =
        allBills.where((b) => _filter == null || b.status == _filter).toList();

    final totalUnpaid = allBills
        .where((b) => b.status == BillStatus.unpaid)
        .fold<double>(0, (sum, b) => sum + b.amount);
    final totalPaid = allBills
        .where((b) => b.status == BillStatus.paid)
        .fold<double>(0, (sum, b) => sum + b.amount);

    return Scaffold(
      appBar: AppBar(title: const Text('Billing & Invoices')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
            child: Row(
              children: [
                Expanded(
                  child: SummaryCard(
                    title: 'Paid Total',
                    value: 'Rs. ${totalPaid.toStringAsFixed(0)}',
                    icon: Icons.check_circle_outline,
                    accentColor: AppColors.primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: SummaryCard(
                    title: 'Unpaid Due',
                    value: 'Rs. ${totalUnpaid.toStringAsFixed(0)}',
                    icon: Icons.warning_amber_rounded,
                    accentColor: AppColors.coralAlert,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 46,
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              scrollDirection: Axis.horizontal,
              children: [
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: FilterChip(
                    label: const Text('All'),
                    selected: _filter == null,
                    selectedColor: AppColors.primarySoft,
                    onSelected: (_) => setState(() => _filter = null),
                  ),
                ),
                ...BillStatus.values.map((status) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: FilterChip(
                      label: Text(status.label),
                      selected: _filter == status,
                      selectedColor: AppColors.primarySoft,
                      onSelected: (_) => setState(() => _filter = status),
                    ),
                  );
                }),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: RefreshIndicator(
              onRefresh: provider.loadAll,
              child: bills.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: const [
                        SizedBox(height: 120),
                        EmptyStateView(
                          icon: Icons.receipt_long_outlined,
                          title: 'No Bills Found',
                          subtitle: 'Invoices for appointments appear here.',
                        ),
                      ],
                    )
                  : ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.all(16),
                      itemCount: bills.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 10),
                      itemBuilder: (_, index) {
                        final bill = bills[index];
                        final patient = provider.getPatientById(bill.patientId);
                        final isPaid = bill.status == BillStatus.paid;

                        return SoftCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      bill.description,
                                      style: const TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  StatusBadge(
                                    label: bill.status.label,
                                    color: isPaid
                                        ? AppColors.primaryDark
                                        : AppColors.coralAlert,
                                    backgroundColor: isPaid
                                        ? AppColors.primarySoft
                                        : AppColors.coralSoft,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Patient: ${patient?.name ?? 'Patient'} • ${formatDate(bill.date)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: AppColors.textMuted,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Rs. ${bill.amount.toStringAsFixed(0)}',
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  if (!isPaid)
                                    ElevatedButton.icon(
                                      onPressed: () =>
                                          _markBillPaid(provider, bill.id),
                                      icon: const Icon(Icons.payment, size: 18),
                                      label: const Text('Mark Paid'),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
        ],
      ),
    );
  }
}
