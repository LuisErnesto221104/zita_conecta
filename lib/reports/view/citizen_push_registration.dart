import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

class CitizenPushRegistration extends StatefulWidget {
  const CitizenPushRegistration({
    super.key,
    required this.userId,
    required this.child,
  });

  final String userId;
  final Widget child;

  static final _deviceIds = <String, String>{};
  static final _signingOut = <String>{};

  static Future<void> unregister(String userId) async {
    _signingOut.add(userId);
    final deviceId = _deviceIds.remove(userId);
    if (deviceId == null) return;

    try {
      await FirebaseFirestore.instance
          .collection('pushTokens')
          .doc(deviceId)
          .delete()
          .timeout(const Duration(seconds: 3));
    } on TimeoutException {
      debugPrint('La baja del registro push quedó pendiente.');
    } on FirebaseException catch (error) {
      debugPrint('No se pudo retirar el registro push (${error.code}).');
    }
  }

  @override
  State<CitizenPushRegistration> createState() =>
      _CitizenPushRegistrationState();
}

class _CitizenPushRegistrationState extends State<CitizenPushRegistration> {
  StreamSubscription<String>? _tokenChanges;

  bool get _canRegister =>
      mounted &&
      !CitizenPushRegistration._signingOut.contains(widget.userId) &&
      FirebaseAuth.instance.currentUser?.uid == widget.userId;

  @override
  void initState() {
    super.initState();
    CitizenPushRegistration._signingOut.remove(widget.userId);
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      unawaited(_enablePush());
    }
  }

  Future<void> _enablePush() async {
    try {
      final messaging = FirebaseMessaging.instance;
      final permission = await messaging.requestPermission();

      if (!_canRegister ||
          permission.authorizationStatus != AuthorizationStatus.authorized) {
        return;
      }

      _tokenChanges = messaging.onTokenRefresh.listen(
        (token) => unawaited(_registerToken(token)),
        onError: (Object error) {
          debugPrint('No se pudo renovar el registro push.');
        },
      );

      final token = await messaging.getToken();
      if (token != null) await _registerToken(token);
    } on FirebaseException catch (error) {
      debugPrint('No se pudieron activar los avisos push (${error.code}).');
    }
  }

  Future<void> _registerToken(String token) async {
    if (!_canRegister) return;

    final deviceId = Uri.encodeComponent(token);
    final tokens = FirebaseFirestore.instance.collection('pushTokens');
    final previousId = CitizenPushRegistration._deviceIds[widget.userId];

    CitizenPushRegistration._deviceIds[widget.userId] = deviceId;

    try {
      final batch = FirebaseFirestore.instance.batch();
      batch.set(tokens.doc(deviceId), {
        'uid': widget.userId,
        'token': token,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      if (previousId != null && previousId != deviceId) {
        batch.delete(tokens.doc(previousId));
      }

      await batch.commit();
    } on FirebaseException catch (error) {
      debugPrint('No se pudo guardar el registro push (${error.code}).');
    }
  }

  @override
  void dispose() {
    unawaited(_tokenChanges?.cancel());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
