import 'package:test/test.dart';
import 'package:uniffiti_contracts/contracts.dart';

void main() {
  test('normal enum wires remain stable', () {
    expect(ProcessingStatus.processedAccepted.wire, 'processed_accepted');
    expect(MarkStatus.expired.wire, 'expired');
  });
}
