import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_poolakey/flutter_poolakey.dart';
import 'package:myket_iap/myket_iap.dart';
import 'package:myket_iap/util/iab_result.dart';
import 'package:myket_iap/util/purchase.dart';
import 'package:http/http.dart' as http;

class BmStoreBilling {
  static const String storeFlavor = String.fromEnvironment('STORE_FLAVOR', defaultValue: 'bazaar');
  static const String rsaKey = String.fromEnvironment('STORE_RSA_KEY', defaultValue: '');
  static const String serverUrl = 'https://puzzle.matin-mohammadi.ir/verify'; // آدرس ورکر
  static String lastError = '';
  static bool _connected = false;

  static Future<Map<String, dynamic>?> purchase({required String sku, String payload = ''}) async {
    lastError = '';
    final cleanKey = rsaKey.replaceAll(RegExp(r'\s+'), '');
    if (cleanKey.isEmpty) {
      lastError = 'کلید RSA در بیلد خالی است!';
      return null;
    }

    if (storeFlavor == 'bazaar') {
      try {
        if (!_connected) {
          final completer = Completer<bool>();
          await FlutterPoolakey.connect(
            cleanKey,
            onSucceed: () { _connected = true; if (!completer.isCompleted) completer.complete(true); },
            onFailed: () { _connected = false; if (!completer.isCompleted) completer.complete(false); },
            onDisconnected: () { _connected = false; },
          );
          final ok = await completer.future.timeout(const Duration(seconds: 10), onTimeout: () => false);
          if (!ok) { lastError = 'اتصال به بازار برقرار نشد.'; return null; }
        }
        final purchaseInfo = await FlutterPoolakey.purchase(sku, payload: payload);
        final token = purchaseInfo.purchaseToken;
        if (token.isNotEmpty) {
          try { await FlutterPoolakey.consume(token); } catch (_) {}
          return await _verifyOnServer(token, sku, 'bazaar');
        }
      } catch (e) {
        _connected = false; lastError = 'خطای بازار: $e';
      }
    } else if (storeFlavor == 'myket') {
      try {
        final IabResult? initRes = await MyketIAP.init(rsaKey: cleanKey, enableDebugLogging: false);
        if (initRes == null || !initRes.isSuccess()) { lastError = 'اتصال به مایکت برقرار نشد.'; return null; }
        
        final Map resultMap = await MyketIAP.launchPurchaseFlow(sku: sku, payload: payload);
        final IabResult? res = resultMap[MyketIAP.RESULT] as IabResult?;
        final Purchase? purchase = resultMap[MyketIAP.PURCHASE] as Purchase?;
        
        if (res != null && res.isSuccess() && purchase != null) {
          final token = purchase.mToken;
          try { await MyketIAP.consume(purchase: purchase); await MyketIAP.dispose(); } catch (_) {}
          return await _verifyOnServer(token, sku, 'myket');
        }
        try { await MyketIAP.dispose(); } catch (_) {}
      } catch (e) {
        lastError = 'خطای مایکت: $e';
      }
    }
    return null;
  }

  static Future<Map<String, dynamic>?> _verifyOnServer(String token, String sku, String platform) async {
    try {
      final response = await http.post(
        Uri.parse(serverUrl),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'token': token, 'sku': sku, 'platform': platform}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'cheater') {
          return {'status': 'cheater', 'message': data['message']};
        } else if (data['status'] == 'success') {
          return {'status': 'success', 'coins': data['coins']};
        }
      }
      lastError = 'خطا در ارتباط با سرور.';
      return null;
    } catch (e) {
      lastError = 'خطای شبکه: $e';
      return null;
    }
  }
}
