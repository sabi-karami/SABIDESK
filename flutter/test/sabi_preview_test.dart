import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/sabi/sabi_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// Draws the home page without Rust:
//   flutter test --update-goldens test/sabi_preview_test.dart
// Without --update-goldens the picture tests are skipped.

Future<void> _loadFont(String family, List<String> files) async {
  final loader = FontLoader(family);
  for (final f in files) {
    loader.addFont(File(f)
        .readAsBytes()
        .then((b) => ByteData.view(Uint8List.fromList(b).buffer)));
  }
  await loader.load();
}

Widget _device(String name, String user, IconData icon, bool online) =>
    Builder(builder: (context) {
      final p = SabiPalette.of(context);
      return ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(children: [
          Expanded(
            child: Container(
              decoration: GlazeDecoration(name),
              alignment: Alignment.center,
              child: Icon(icon, size: 46, color: Colors.white),
            ),
          ),
          Container(
            color: p.surface,
            padding: const EdgeInsets.all(10),
            child: Row(children: [
              CircleAvatar(
                  radius: 4,
                  backgroundColor: online ? p.turquoise : p.muted),
              const SizedBox(width: 8),
              Text(name, style: TextStyle(fontSize: 13, color: p.text)),
            ]),
          ),
        ]),
      );
    });

Widget _home(
    {required bool fa, required bool dark, required SabiStatus status}) {
  final s = SabiStrings(fa);
  final p = dark ? SabiPalette.dark : SabiPalette.light;
  void nothing() {}
  void nowhere(Offset _) {}
  return MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: false,
      brightness: dark ? Brightness.dark : Brightness.light,
      fontFamily: 'Vazirmatn',
    ),
    home: Directionality(
      textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: p.page,
        body: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          IdentityPanel(
            strings: s,
            id: '482 915 036',
            password: 'k7m2xq',
            status: status,
            since: DateTime.now().subtract(status == SabiStatus.online
                ? const Duration(hours: 5, minutes: 12)
                : const Duration(seconds: 23)),
            onCopyId: nothing,
            onCopyInvite: nothing,
            onSettings: nothing,
            onStartService: nothing,
            onCopyPassword: nothing,
            onNewPassword: nothing,
            onPasswordSettings: nothing,
            notice: status == SabiStatus.online
                ? null
                : SabiNotice(
                    title: s.installTitle,
                    body: s.installBody,
                    button: s.installButton,
                    onTap: nothing),
            footer: Text('Powered by RustDesk',
                style: TextStyle(fontSize: 11, color: p.muted)),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(26, 26, 26, 18),
              child: Column(children: [
                ConnectDeck(
                  strings: s,
                  onConnect: nothing,
                  onPaste: nothing,
                  field: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: Text(s.enterId,
                        style: TextStyle(fontSize: 16, color: p.muted)),
                  ),
                  actions: [
                    SabiAction(Icons.folder_rounded, s.files, nowhere),
                    SabiAction(Icons.terminal_rounded, s.terminal, nowhere),
                    SabiAction(Icons.videocam_rounded, s.camera, nowhere),
                    SabiAction(Icons.lan_rounded, s.tunnel, nowhere),
                    SabiAction(Icons.how_to_reg_rounded, s.askApproval, nowhere),
                  ],
                ),
                const SizedBox(height: 24),
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 4,
                    mainAxisSpacing: 14,
                    crossAxisSpacing: 14,
                    childAspectRatio: 1.25,
                    children: [
                      _device('office-pc', '', Icons.window_rounded, true),
                      _device('home', '', Icons.window_rounded, true),
                      _device('laptop', '', Icons.laptop_rounded, false),
                      _device('ubuntu-srv', '', Icons.dns_rounded, true),
                      _device('studio', '', Icons.desktop_windows_rounded, false),
                    ],
                  ),
                ),
              ]),
            ),
          ),
        ]),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await _loadFont('Vazirmatn', [
      for (final w in ['Regular', 'Medium', 'Bold', 'Black'])
        'assets/fonts/Vazirmatn-$w.ttf'
    ]);
    final flutter = Platform.environment['FLUTTER_ROOT'];
    if (flutter != null) {
      await _loadFont('MaterialIcons', [
        '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
      ]);
    }
  });

  final shots = {
    'home-fa-dark': (true, true, SabiStatus.online, const Size(1120, 740)),
    'home-en-light': (false, false, SabiStatus.online, const Size(1120, 740)),
    'connecting-fa-dark':
        (true, true, SabiStatus.connecting, const Size(1120, 740)),
    'small-en-dark': (false, true, SabiStatus.stopped, const Size(820, 560)),
  };
  shots.forEach((name, shot) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = shot.$4;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester
          .pumpWidget(_home(fa: shot.$1, dark: shot.$2, status: shot.$3));
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
      if (autoUpdateGoldenFiles) {
        await expectLater(find.byType(MaterialApp),
            matchesGoldenFile('preview/$name.png'));
      }
      await tester.pumpWidget(const SizedBox());
    });
  });

  test('an invite survives a copy and paste', () {
    final copied = SabiInvite.encode('482 915 036', 'k7m2xq');
    expect(SabiInvite.parse(copied)!.id, '482915036');
    expect(SabiInvite.parse(copied)!.password, 'k7m2xq');
    expect(SabiInvite.parse(copied.replaceAll('\n', '\r\n'))!.id, '482915036');
    expect(SabiInvite.parse(SabiInvite.encode('482 915 036', null))!.password,
        isNull);
    expect(SabiInvite.parse(' 482 915 036 ')!.id, '482915036');
    expect(SabiInvite.parse('hello'), isNull);
    expect(SabiInvite.parse(''), isNull);
    expect(SabiInvite.parse(null), isNull);
  });
}
