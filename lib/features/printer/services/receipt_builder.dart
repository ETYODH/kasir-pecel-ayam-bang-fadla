import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import '../../../core/utils/currency.dart';
import '../../../core/utils/date_fmt.dart';
import '../../../data/models/transaction.dart';

class ReceiptBuilder {
  Future<List<int>> build({
    required TransactionWithItems data,
    required String businessName,
    required String businessAddress,
    required String businessPhone,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    final bytes = <int>[];

    void feed(int n) => bytes.addAll(generator.feed(n));
    void hr() => bytes.addAll(generator.text('--------------------------------', styles: const PosStyles(align: PosAlign.center)));

    bytes.addAll(generator.reset());
    bytes.addAll(generator.text(
      businessName,
      styles: const PosStyles(align: PosAlign.center, bold: true, height: PosTextSize.size1, width: PosTextSize.size1),
      linesAfter: 0,
    ));
    if (businessAddress.trim().isNotEmpty) {
      bytes.addAll(generator.text(
        businessAddress,
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      ));
    }
    if (businessPhone.trim().isNotEmpty) {
      bytes.addAll(generator.text(
        'WA: $businessPhone',
        styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB),
      ));
    }
    hr();

    final t = data.transaction;
    bytes.addAll(generator.text('No : ${t.transactionNumber}', styles: const PosStyles(fontType: PosFontType.fontB)));
    bytes.addAll(generator.text('Tgl: ${DateFmt.date(t.createdAt)} ${DateFmt.time(t.createdAt)}', styles: const PosStyles(fontType: PosFontType.fontB)));
    bytes.addAll(generator.text('Byr: ${t.paymentMethod}', styles: const PosStyles(fontType: PosFontType.fontB)));
    hr();

    for (final item in data.items) {
      // Product name can wrap; print name then qty x price = subtotal
      bytes.addAll(generator.text(item.productName, styles: const PosStyles(bold: true)));
      final left = '${item.quantity} x ${Currency.format(item.price)}';
      final right = Currency.format(item.subtotal);
      bytes.addAll(generator.row([
        PosColumn(text: left, width: 7, styles: const PosStyles(fontType: PosFontType.fontB)),
        PosColumn(text: right, width: 5, styles: const PosStyles(align: PosAlign.right, fontType: PosFontType.fontB)),
      ]));
    }

    hr();
    bytes.addAll(generator.row([
      PosColumn(text: 'TOTAL', width: 6, styles: const PosStyles(bold: true, height: PosTextSize.size1, width: PosTextSize.size1)),
      PosColumn(
        text: Currency.format(t.total),
        width: 6,
        styles: const PosStyles(align: PosAlign.right, bold: true, height: PosTextSize.size1, width: PosTextSize.size1),
      ),
    ]));

    if (t.paymentMethod.toUpperCase() == 'TUNAI') {
      bytes.addAll(generator.row([
        PosColumn(text: 'Tunai', width: 6, styles: const PosStyles(fontType: PosFontType.fontB)),
        PosColumn(text: Currency.format(t.amountPaid ?? 0), width: 6, styles: const PosStyles(align: PosAlign.right, fontType: PosFontType.fontB)),
      ]));
      bytes.addAll(generator.row([
        PosColumn(text: 'Kembali', width: 6, styles: const PosStyles(fontType: PosFontType.fontB)),
        PosColumn(text: Currency.format(t.changeAmount ?? 0), width: 6, styles: const PosStyles(align: PosAlign.right, fontType: PosFontType.fontB)),
      ]));
    }

    hr();
    bytes.addAll(generator.text('Terima kasih!', styles: const PosStyles(align: PosAlign.center, bold: true)));
    bytes.addAll(generator.text('Pesanan fresh, dibuat dadakan.', styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB)));
    feed(2);
    bytes.addAll(generator.cut());

    return bytes;
  }

  Future<List<int>> buildTest({
    required String businessName,
    required String businessAddress,
  }) async {
    final profile = await CapabilityProfile.load();
    final generator = Generator(PaperSize.mm58, profile);
    final bytes = <int>[];
    bytes.addAll(generator.reset());
    bytes.addAll(generator.text(businessName, styles: const PosStyles(align: PosAlign.center, bold: true)));
    bytes.addAll(generator.text(businessAddress, styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB)));
    bytes.addAll(generator.text('--------------------------------', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.text('TES CETAK BERHASIL', styles: const PosStyles(align: PosAlign.center, bold: true)));
    bytes.addAll(generator.text(DateFmt.dateTime(DateTime.now()), styles: const PosStyles(align: PosAlign.center, fontType: PosFontType.fontB)));
    bytes.addAll(generator.text('Printer 58mm siap digunakan.', styles: const PosStyles(align: PosAlign.center)));
    bytes.addAll(generator.feed(2));
    bytes.addAll(generator.cut());
    return bytes;
  }
}
