import 'package:intl/intl.dart';

class DateFmt {
  static final DateFormat _date = DateFormat('dd MMM yyyy', 'id_ID');
  static final DateFormat _time = DateFormat('HH:mm', 'id_ID');
  static final DateFormat _dateTime = DateFormat('dd MMM yyyy HH:mm', 'id_ID');
  static final DateFormat _trxId = DateFormat('yyyyMMddHHmmss');

  static String date(DateTime dt) => _date.format(dt);
  static String time(DateTime dt) => _time.format(dt);
  static String dateTime(DateTime dt) => _dateTime.format(dt);
  static String trxNumber(DateTime dt, int id) =>
      'BF-${_trxId.format(dt)}-${id.toString().padLeft(4, '0')}';

  static DateTime startOfDay(DateTime dt) => DateTime(dt.year, dt.month, dt.day);
  static DateTime endOfDay(DateTime dt) =>
      DateTime(dt.year, dt.month, dt.day, 23, 59, 59, 999);
}
