import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

import '../common.dart';
import '../models/platform_model.dart';
import 'sabi_strings.dart';
import 'sabi_ui.dart' show SabiServer;

/// Follows the language the translation tables picked.
SabiStrings sabiStrings() =>
    SabiStrings(appTextDirection() == TextDirection.rtl);

const kSabiRepo = 'https://github.com/sabi-karami/SABIDESK';

/// The ID servers a user can choose between.
class SabiServers {
  SabiServers._();

  static final own = ServerConfig(
      idServer: 'desk.bisimonlineapp.ir',
      key: 'ebYiSwer2LjwDJ2VNyWO7XrALNpDDrCE2Q1x7hbUEyY=');
  static final public = ServerConfig(
      idServer: 'rs-ny.rustdesk.com',
      key: 'OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw=');
  static final iran = ServerConfig(
      idServer: 'iranrustdesk.ir',
      relayServer: 'relay1.iranrustdesk.ir',
      key: 'yn6BbkP3tjHc6hxvmiJTu5ExYX9+nuauVXnTFn9gN1g=');

  /// What to go back to when the Iran server is turned off.
  static const _kLast = 'sabi-last-server';
  static const _kCustom = 'sabi-custom-server';

  static final current = SabiServer.own.obs;
  static bool _switching = false;

  static SabiServer _of(String host) {
    final h = host.trim().toLowerCase();
    if (h.isEmpty || h == own.idServer) return SabiServer.own;
    if (h == public.idServer) return SabiServer.public;
    if (h == iran.idServer) return SabiServer.iran;
    return SabiServer.custom;
  }

  static bool get canChange =>
      !bind.isDisableSettings() && !isOptionFixed('custom-rendezvous-server');

  static Future<void> refresh() async {
    if (_switching) return;
    final host = await bind.mainGetOption(key: 'custom-rendezvous-server');
    if (!_switching) current.value = _of(host);
  }

  static Future<void> setIran(bool on) async {
    if (on) return use(SabiServer.iran);
    final last = bind.mainGetLocalOption(key: _kLast);
    return use(SabiServer.values.firstWhere(
        (v) => v.name == last && v != SabiServer.iran,
        orElse: () => SabiServer.own));
  }

  static Future<void> use(SabiServer v) async {
    if (_switching || v == current.value) return;
    _switching = true;
    try {
      final from = current.value;
      if (from == SabiServer.custom) {
        await bind.mainSetLocalOption(
            key: _kCustom,
            value: jsonEncode({
              for (final k in ['custom-rendezvous-server', 'relay-server', 'key'])
                k: await bind.mainGetOption(key: k)
            }));
      }
      if (v == SabiServer.iran) {
        await bind.mainSetLocalOption(key: _kLast, value: from.name);
      }
      var target = switch (v) {
        SabiServer.own => own,
        SabiServer.public => public,
        SabiServer.iran => iran,
        SabiServer.custom => _custom(),
      };
      if (target.idServer.isEmpty) {
        v = SabiServer.own;
        target = own;
      }
      // The host goes last, so the new connection starts with the right key.
      await bind.mainSetOption(key: 'relay-server', value: target.relayServer);
      await bind.mainSetOption(key: 'key', value: target.key);
      await bind.mainSetOption(
          key: 'custom-rendezvous-server', value: target.idServer);
      current.value = v;
    } finally {
      _switching = false;
    }
  }

  static ServerConfig _custom() {
    try {
      return ServerConfig.fromOptions(
          jsonDecode(bind.mainGetLocalOption(key: _kCustom)));
    } catch (_) {
      return ServerConfig();
    }
  }
}
