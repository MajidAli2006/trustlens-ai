/// The channel a piece of scanned content came from. Each value carries its
/// wire name (the snake_case string in the JSON API contract) and a human
/// label. Pure Dart, shared by the scanner and analysis layers.
enum ScanInputType {
  text('text', 'Pasted text'),
  sms('sms', 'SMS message'),
  messaging('messaging', 'WhatsApp / social message'),
  email('email', 'Email'),
  url('url', 'Website URL'),
  screenshot('screenshot', 'Screenshot'),
  letter('letter', 'Photo of a letter'),
  pdf('pdf', 'PDF document'),
  qrCode('qr_code', 'QR code'),
  callDescription('call_description', 'Description of a call');

  const ScanInputType(this.wire, this.label);
  final String wire;
  final String label;

  static ScanInputType fromWire(String value) => values.firstWhere(
    (e) => e.wire == value,
    orElse: () => ScanInputType.text,
  );
}
