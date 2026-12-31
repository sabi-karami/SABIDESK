import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_hbb/sabi/sabi_ui.dart';
import 'package:flutter_test/flutter_test.dart';

// Draws the home page and the installer without Rust:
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

void _nothing() {}
void _nowhere(Offset _) {}

Widget _app(
        {required bool fa, required bool dark, required Widget child}) =>
    MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: false,
        brightness: dark ? Brightness.dark : Brightness.light,
        fontFamily: 'Vazirmatn',
        fontFamilyFallback: const ['NotoColorEmoji'],
      ),
      home: Directionality(
        textDirection: fa ? TextDirection.rtl : TextDirection.ltr,
        child: Scaffold(
          backgroundColor: (dark ? SabiPalette.night : SabiPalette.day).page,
          body: child,
        ),
      ),
    );

Widget _home({required bool fa, required SabiStatus status}) {
  final s = SabiStrings(fa);
  Widget device(String name, String id, String platform, bool online) =>
      SabiTilt(
        child: SabiDeviceFace(
          seed: id,
          platform: SabiEmoji(platform, size: 30),
          title: name,
          subtitle: id,
          online: online,
          locked: online,
        ),
      );
  return Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
    SabiDock(items: [
      SabiDockItem('🏠', s.home, _nothing, selected: true),
      SabiDockItem('🛰️', s.server, _nothing),
      SabiDockItem('🔐', s.security, _nothing),
      SabiDockItem('🙂', s.account, _nothing),
      SabiDockItem('⚙️', s.settings, _nothing),
    ], tail: [
      SabiDockItem('🌙', s.darkMode, _nothing),
      SabiDockItem('', s.otherLanguage, _nothing, text: fa ? 'EN' : 'فا'),
    ]),
    Expanded(
      child: SabiHomeLayout(
        strings: s,
        computer: ThisComputerCard(
          strings: s,
          id: '482 915 036',
          password: 'k7m2xq',
          status: status,
          since: DateTime.now().subtract(status == SabiStatus.online
              ? const Duration(hours: 5, minutes: 12)
              : const Duration(seconds: 23)),
          onCopyId: _nothing,
          onCopyInvite: _nothing,
          onStartService: _nothing,
          onCopyPassword: _nothing,
          onNewPassword: _nothing,
          onPasswordSettings: _nothing,
        ),
        connect: ConnectDeck(
          strings: s,
          onConnect: _nothing,
          onPaste: _nothing,
          onSave: _nothing,
          field: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Text(s.enterId, style: const TextStyle(fontSize: 16)),
          ),
          actions: [
            SabiAction('📁', s.files, _nowhere),
            SabiAction('💻', s.terminal, _nowhere),
            SabiAction('📷', s.camera, _nowhere),
            SabiAction('🔗', s.tunnel, _nowhere),
            SabiAction('🙋', s.askApproval, _nowhere),
          ],
        ),
        notice: status == SabiStatus.online
            ? null
            : Padding(
                padding: const EdgeInsets.only(top: 16),
                child: SabiNotice(
                    title: s.installTitle,
                    body: s.installBody,
                    button: s.installButton,
                    onTap: _nothing),
              ),
        devices: Column(children: [
          SizedBox(
            height: 44,
            child: Row(children: [
              SabiTabChip(
                  emoji: '🕘',
                  label: fa ? 'اخیر' : 'Recent',
                  selected: true,
                  onTap: _nothing),
              const SizedBox(width: 8),
              SabiTabChip(
                  emoji: '⭐',
                  label: s.savedList,
                  selected: false,
                  onTap: _nothing),
            ]),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: GridView.extent(
              maxCrossAxisExtent: 230,
              mainAxisSpacing: 14,
              crossAxisSpacing: 14,
              childAspectRatio: 1.45,
              children: [
                device('office-pc', '482 915 111', '🪟', true),
                device('home', '903 112 645', '🪟', true),
                device('laptop', '771 204 930', '🍎', false),
                device('ubuntu-srv', '118 640 227', '🐧', true),
                device('studio', '640 552 018', '🪟', false),
              ],
            ),
          ),
        ]),
        footer: SabiFooter(
          strings: s,
          picker: SabiServerPicker(
              strings: s,
              server: status == SabiStatus.connecting
                  ? SabiServer.iran
                  : SabiServer.own,
              onPick: (_) {},
              onIran: (_) {}),
          account: status == SabiStatus.stopped ? 'alex' : '',
          onAccount: _nothing,
        ),
      ),
    ),
  ]);
}

Widget _setup({required bool fa}) {
  final s = SabiStrings(fa);
  return SabiSetupView(
    strings: s,
    path: r'C:\Program Files\SABIDESK',
    busy: false,
    enabled: true,
    options: [
      ('📌', s.setupStartMenu, true, (_) {}),
      ('🖥️', s.setupDesktop, true, (_) {}),
      ('🖨️', s.setupPrinter, false, (_) {}),
    ],
    onChangePath: _nothing,
    onInstall: _nothing,
    onCancel: _nothing,
    onLicence: _nothing,
    onPortable: _nothing,
  );
}

void main() {
  setUpAll(() async {
    await _loadFont('Vazirmatn', [
      for (final w in ['Regular', 'Medium', 'Bold', 'Black'])
        'assets/fonts/Vazirmatn-$w.ttf'
    ]);
    const emoji = '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf';
    if (File(emoji).existsSync()) await _loadFont('NotoColorEmoji', [emoji]);
    final flutter = Platform.environment['FLUTTER_ROOT'];
    if (flutter != null) {
      await _loadFont('MaterialIcons', [
        '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf'
      ]);
    }
  });

  final shots = <String, (bool, bool, Size, Widget)>{
    'home-fa-dark': (
      true,
      true,
      const Size(1120, 740),
      _home(fa: true, status: SabiStatus.online)
    ),
    'home-en-light': (
      false,
      false,
      const Size(1120, 740),
      _home(fa: false, status: SabiStatus.online)
    ),
    'connecting-fa-light': (
      true,
      false,
      const Size(1120, 740),
      _home(fa: true, status: SabiStatus.connecting)
    ),
    'small-en-dark': (
      false,
      true,
      const Size(820, 560),
      _home(fa: false, status: SabiStatus.stopped)
    ),
    'setup-fa-dark': (true, true, const Size(800, 540), _setup(fa: true)),
    'setup-en-light': (false, false, const Size(800, 540), _setup(fa: false)),
  };
  shots.forEach((name, shot) {
    testWidgets(name, (tester) async {
      tester.view.physicalSize = shot.$3;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester
          .pumpWidget(_app(fa: shot.$1, dark: shot.$2, child: shot.$4));
      await tester.runAsync(() async {
        for (final e in find.byType(Image).evaluate().toList()) {
          await precacheImage((e.widget as Image).image, e);
        }
      });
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
