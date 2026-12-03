import 'package:flutter_test/flutter_test.dart';
import 'package:passpoint/core/services/qr_share_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('QrShareService.buildJpeg renders a valid JPEG image', () async {
    final bytes = await QrShareService.buildJpeg(
      qrData: 'HENTORY:STUDENT:3346057',
      code: '3346057',
      title: 'Student Card',
      subtitle: 'Nelson • Tutorial',
      footer: 'PassPoint Academy',
    );

    expect(bytes.length, greaterThan(2000));
    // Valid JPEG SOI + marker prefix: FF D8 FF
    expect(bytes[0], 0xFF);
    expect(bytes[1], 0xD8);
    expect(bytes[2], 0xFF);
  });
}
