import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter/material.dart';
import 'package:zita_conecta/reports/report_repository.dart';

/// `true` si alguna de las conexiones reportadas permite salir a internet.
bool hasNetwork(List<ConnectivityResult> results) =>
    results.any((result) => result != ConnectivityResult.none);

/// Texto del aviso según la conexión y los reportes que faltan por enviar.
/// Devuelve `null` cuando no hay nada que avisar.
String? offlineBannerText({required bool online, required int pending}) {
  final reports = pending == 1 ? '1 reporte' : '$pending reportes';
  if (!online) {
    return pending == 0
        ? 'Sin conexión. Puedes crear reportes: se guardan en el teléfono y '
              'se envían al recuperar la señal.'
        : 'Sin conexión. $reports pendiente${pending == 1 ? '' : 's'} de '
              'envío; se enviará${pending == 1 ? '' : 'n'} al recuperar la '
              'señal.';
  }
  if (pending > 0) {
    return 'Enviando $reports guardado${pending == 1 ? '' : 's'}…';
  }
  return null;
}

/// Aviso de conexión para la pantalla principal.
///
/// Muestra cuando no hay internet, cuántos reportes del ciudadano siguen
/// guardados solo en el teléfono y avisa cuando terminan de enviarse.
class OfflineStatusBanner extends StatefulWidget {
  const OfflineStatusBanner({super.key, this.citizenId, this.connectivity});

  /// Si se indica, cuenta los reportes pendientes de este ciudadano.
  final String? citizenId;
  final Connectivity? connectivity;

  @override
  State<OfflineStatusBanner> createState() => _OfflineStatusBannerState();
}

class _OfflineStatusBannerState extends State<OfflineStatusBanner> {
  late final _connectivity = widget.connectivity ?? Connectivity();
  StreamSubscription<List<ConnectivityResult>>? _connection;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _reports;

  bool _online = true;
  int _pending = 0;

  @override
  void initState() {
    super.initState();
    _connectivity.checkConnectivity().then(_onConnectivity, onError: (_) {});
    _connection = _connectivity.onConnectivityChanged.listen(
      _onConnectivity,
      onError: (_) {},
    );

    final citizenId = widget.citizenId;
    if (citizenId != null) {
      _reports = ReportRepository().watchMyReports(citizenId).listen((
        snapshot,
      ) {
        final pending = snapshot.docs
            .where((document) => document.metadata.hasPendingWrites)
            .length;
        _onPending(pending);
      }, onError: (_) {});
    }
  }

  void _onConnectivity(List<ConnectivityResult> results) {
    if (!mounted) return;
    setState(() => _online = hasNetwork(results));
  }

  void _onPending(int pending) {
    if (!mounted) return;
    final sent = _pending > 0 && pending == 0;
    setState(() => _pending = pending);
    if (sent) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        const SnackBar(
          content: Text('Tus reportes guardados ya se enviaron al municipio.'),
        ),
      );
    }
  }

  @override
  void dispose() {
    unawaited(_connection?.cancel());
    unawaited(_reports?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final text = offlineBannerText(online: _online, pending: _pending);

    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      child: text == null
          ? const SizedBox(width: double.infinity)
          : Container(
              decoration: BoxDecoration(
                color: _online
                    ? const Color(0xFFECFDF5)
                    : const Color(0xFFFFFBEB),
                border: Border(
                  bottom: BorderSide(
                    color: _online
                        ? const Color(0xFFA7F3D0)
                        : const Color(0xFFFDE68A),
                  ),
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(
                    _online
                        ? Icons.cloud_upload_outlined
                        : Icons.cloud_off_outlined,
                    size: 19,
                    color: _online
                        ? const Color(0xFF0F766E)
                        : const Color(0xFF92400E),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  if (_pending > 0)
                    Badge.count(
                      count: _pending,
                      backgroundColor: const Color(0xFF92400E),
                    ),
                ],
              ),
            ),
    );
  }
}
