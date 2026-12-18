import 'package:cloud_firestore/cloud_firestore.dart';

String friendlyFolio(String reportId, [DateTime? createdAt]) {
  final date = createdAt ?? DateTime.now();
  String two(int value) => value.toString().padLeft(2, '0');
  final day = '${two(date.year % 100)}${two(date.month)}${two(date.day)}';
  final code = reportId.length > 6 ? reportId.substring(0, 6) : reportId;
  return 'ZC-$day-${code.toUpperCase()}';
}

String reportFolio(String reportId, Map<String, dynamic> data) {
  final createdAt = data['createdAt'];
  return friendlyFolio(
    reportId,
    createdAt is Timestamp ? createdAt.toDate() : null,
  );
}

String friendlyFolioFromStored(String storedFolio, [DateTime? createdAt]) {
  const prefix = 'REP-';
  if (!storedFolio.startsWith(prefix)) return storedFolio;
  return friendlyFolio(storedFolio.substring(prefix.length), createdAt);
}
