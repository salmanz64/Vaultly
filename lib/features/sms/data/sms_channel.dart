import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Transient representation of one SMS. The [body] is never persisted — it is
/// only passed through the parser and then discarded.
class IncomingSms {
  const IncomingSms({
    required this.sender,
    required this.body,
    required this.timestamp,
  });

  final String sender;
  final String body;
  final DateTime timestamp;

  factory IncomingSms.fromMap(Object? raw) {
    final map = (raw as Map?) ?? const {};
    return IncomingSms(
      sender: map['sender'] as String? ?? '',
      body: map['body'] as String? ?? '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(
        (map['timestamp'] as num?)?.toInt() ?? 0,
      ),
    );
  }
}

/// Dart side of the Android MethodChannel/EventChannel SMS bridge.
class SmsChannel {
  const SmsChannel();

  static const _method = MethodChannel('com.vaultly/sms');
  static const _events = EventChannel('com.vaultly/sms_events');

  bool get isSupported => defaultTargetPlatform == TargetPlatform.android;

  Future<bool> hasPermission() async {
    if (!isSupported) return false;
    try {
      return await _method.invokeMethod<bool>('hasPermission') ?? false;
    } on PlatformException {
      return false;
    }
  }

  /// Must only be called after the UI has explained why SMS access is needed.
  Future<bool> requestPermission() async {
    if (!isSupported) return false;
    try {
      return await _method.invokeMethod<bool>('requestPermission') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<List<IncomingSms>> readRecent({
    int limit = 100,
    DateTime? since,
  }) async {
    if (!isSupported) return const [];
    try {
      final raw = await _method.invokeMethod<List<dynamic>>('readRecent', {
        'limit': limit,
        'since': (since ?? DateTime(2020)).millisecondsSinceEpoch,
      });
      return (raw ?? const []).map(IncomingSms.fromMap).toList();
    } on PlatformException {
      return const [];
    }
  }

  Stream<IncomingSms> watchIncoming() => _events
      .receiveBroadcastStream()
      .map(IncomingSms.fromMap)
      .where((message) => message.body.isNotEmpty);

  Future<bool> startObserving() async {
    if (!isSupported) return false;
    try {
      return await _method.invokeMethod<bool>('startObserving') ?? false;
    } on PlatformException {
      return false;
    }
  }

  Future<void> stopObserving() async {
    if (!isSupported) return;
    try {
      await _method.invokeMethod<void>('stopObserving');
    } on PlatformException {
      // Observation is best-effort; manual import keeps working.
    }
  }
}
