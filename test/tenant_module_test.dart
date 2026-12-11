import 'package:flutter_test/flutter_test.dart';

import 'package:roomease/features/owner/contracts/models/contract_model.dart';
import 'package:roomease/features/owner/invoices/models/invoice_model.dart';
import 'package:roomease/features/owner/payments/models/payment_model.dart';
import 'package:roomease/features/tenant/contracts/models/tenant_contract_detail_model.dart';
import 'package:roomease/features/tenant/contracts/repositories/tenant_contract_repository.dart';
import 'package:roomease/features/tenant/contracts/viewmodels/tenant_contract_view_model.dart';
import 'package:roomease/features/tenant/dashboard/models/tenant_dashboard_model.dart';
import 'package:roomease/features/tenant/invoices/repositories/tenant_invoice_repository.dart';
import 'package:roomease/features/tenant/invoices/viewmodels/tenant_invoice_view_model.dart';
import 'package:roomease/features/tenant/payments/repositories/tenant_payment_repository.dart';
import 'package:roomease/features/tenant/payments/viewmodels/tenant_payment_view_model.dart';
import 'package:roomease/features/tenant/shared/tenant_formatters.dart';

class _FakeContractRepository implements TenantContractRepository {
  @override
  Stream<List<ContractModel>> watchMyContracts() => const Stream.empty();

  @override
  Future<TenantContractDetailModel> loadContractDetail(ContractModel contract) {
    return Future.value(TenantContractDetailModel(contract: contract));
  }
}

class _FakeInvoiceRepository implements TenantInvoiceRepository {
  @override
  Stream<List<InvoiceModel>> watchMyInvoices() => const Stream.empty();

  @override
  Stream<InvoiceModel?> watchInvoiceById(String invoiceId) =>
      const Stream.empty();
}

class _FakePaymentRepository implements TenantPaymentRepository {
  @override
  Stream<List<PaymentModel>> watchMyPayments() => const Stream.empty();

  @override
  Stream<List<PaymentModel>> watchPaymentsByInvoice(String invoiceId) =>
      const Stream.empty();

  @override
  Stream<PaymentModel?> watchPaymentById(String paymentId) =>
      const Stream.empty();
}

void main() {
  group('TenantFormatters', () {
    test('formats currency, numbers, and dates accurately', () {
      expect(TenantFormatters.formatCurrency(0), '0 đ');
      expect(TenantFormatters.formatCurrency(3500000), '3.500.000 đ');
      expect(TenantFormatters.formatNumber(12.0), '12');
      expect(TenantFormatters.formatNumber(12.5), '12.5');
      expect(TenantFormatters.formatDate(DateTime(2026, 4, 5)), '05/04/2026');
      expect(
        TenantFormatters.formatDateTime(DateTime(2026, 4, 5, 9, 7)),
        '09:07 - 05/04/2026',
      );
    });
  });

  group('TenantDashboardModel', () {
    test('computes status flags and remaining contract days', () {
      final now = DateTime.now();
      final model = TenantDashboardModel(
        isLinked: true,
        roomName: 'P101',
        totalContracts: 1,
        outstandingDebt: 1500000,
        contractEndDate: DateTime(
          now.year,
          now.month,
          now.day,
        ).add(const Duration(days: 10)),
      );

      expect(model.hasRoom, isTrue);
      expect(model.hasContract, isTrue);
      expect(model.hasOutstandingDebt, isTrue);
      expect(model.daysUntilContractEnd, 10);
    });
  });

  group('Tenant ViewModel filters', () {
    test('filters contracts by search query and status', () {
      final vm = TenantContractViewModel(repository: _FakeContractRepository());
      final now = DateTime.now();
      final contracts = [
        ContractModel(
          id: 'c1',
          contractCode: 'HD-001',
          propertyName: 'Nha tro A',
          roomName: 'P101',
          tenantNames: const ['An'],
          startDate: now.subtract(const Duration(days: 30)),
          endDate: now.add(const Duration(days: 90)),
          monthlyRent: 3000000,
          deposit: 3000000,
          paymentDay: 5,
          status: ContractStatus.active,
        ),
        ContractModel(
          id: 'c2',
          contractCode: 'HD-002',
          propertyName: 'Nha tro B',
          roomName: 'P202',
          tenantNames: const ['Binh'],
          startDate: now.subtract(const Duration(days: 200)),
          endDate: now.subtract(const Duration(days: 10)),
          monthlyRent: 2500000,
          deposit: 2500000,
          paymentDay: 5,
          status: ContractStatus.terminated,
        ),
      ];

      vm.setSearchQuery('P101');
      expect(vm.filterContracts(contracts).map((c) => c.id), ['c1']);

      vm.setSearchQuery('');
      vm.setStatusFilter('terminated');
      expect(vm.filterContracts(contracts).map((c) => c.id), ['c2']);
      vm.dispose();
    });

    test('filters invoices by search query and status', () {
      final vm = TenantInvoiceViewModel(repository: _FakeInvoiceRepository());
      final now = DateTime.now();
      final invoices = [
        InvoiceModel(
          id: 'i1',
          contractId: 'c1',
          propertyId: 'p1',
          roomId: 'r1',
          invoiceCode: 'INV-01',
          propertyName: 'Nha tro A',
          roomName: 'P101',
          billingMonth: 11,
          billingYear: 2026,
          dueDate: now.add(const Duration(days: 5)),
          totalAmount: 3000000,
          paidAmount: 0,
          status: InvoiceStatus.unpaid,
        ),
        InvoiceModel(
          id: 'i2',
          contractId: 'c1',
          propertyId: 'p1',
          roomId: 'r1',
          invoiceCode: 'INV-02',
          propertyName: 'Nha tro A',
          roomName: 'P101',
          billingMonth: 10,
          billingYear: 2026,
          dueDate: now.subtract(const Duration(days: 20)),
          totalAmount: 3000000,
          paidAmount: 3000000,
          status: InvoiceStatus.paid,
        ),
      ];

      vm.setStatusFilter('paid');
      expect(vm.filterInvoices(invoices).map((i) => i.id), ['i2']);

      vm.setStatusFilter('all');
      vm.setSearchQuery('11/2026');
      expect(vm.filterInvoices(invoices).map((i) => i.id), ['i1']);
      vm.dispose();
    });

    test('filters payments by search query and status', () {
      final vm = TenantPaymentViewModel(repository: _FakePaymentRepository());
      final payments = [
        const PaymentModel(
          id: 'pay1',
          ownerId: 'o1',
          invoiceId: 'i1',
          contractId: 'c1',
          tenantIds: ['t1'],
          invoiceCode: 'INV-01',
          propertyName: 'Nha tro A',
          roomName: 'P101',
          tenantNames: ['An'],
          amount: 1000000,
          method: PaymentMethod.bankTransfer,
          status: PaymentStatus.pending,
          transactionCode: 'FT123',
          createdBy: 'u1',
        ),
        const PaymentModel(
          id: 'pay2',
          ownerId: 'o1',
          invoiceId: 'i2',
          contractId: 'c1',
          tenantIds: ['t1'],
          invoiceCode: 'INV-02',
          propertyName: 'Nha tro A',
          roomName: 'P101',
          tenantNames: ['An'],
          amount: 3000000,
          method: PaymentMethod.cash,
          status: PaymentStatus.confirmed,
          createdBy: 'u1',
        ),
      ];

      vm.setStatusFilter('pending');
      expect(vm.filterPayments(payments).map((p) => p.id), ['pay1']);

      vm.setStatusFilter('all');
      vm.setSearchQuery('ft123');
      expect(vm.filterPayments(payments).map((p) => p.id), ['pay1']);
      vm.dispose();
    });
  });
}
