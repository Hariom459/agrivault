import 'package:agrivault/models/party_model.dart';
import 'package:agrivault/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Business model labels', () {
    test('transaction modes have stable labels and storage values', () {
      expect(TransactionMode.grainTrade.label, 'Grain Purchase/Sale');
      expect(TransactionMode.grainTrade.storageValue, 'grain_trade');
      expect(TransactionMode.cleaningPackaging.label, 'Cleaning & Packaging');
      expect(
        transactionModeFromStorage('cleaning_packaging'),
        TransactionMode.cleaningPackaging,
      );
    });

    test('party types have stable labels and storage values', () {
      expect(PartyType.farmer.label, 'Farmer');
      expect(PartyType.farmer.storageValue, 'farmer');
      expect(partyTypeFromStorage('dalal'), PartyType.dalal);
      expect(partyTypeFromStorage(null), PartyType.customer);
    });
  });
}
