import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:url_launcher/url_launcher_string.dart';

import '../common.dart';
import '../common/formatter/id_formatter.dart';
import '../common/widgets/dialog.dart';
import '../common/widgets/login.dart';
import '../desktop/pages/desktop_setting_page.dart';
import '../models/ab_model.dart';
import '../models/platform_model.dart';
import '../models/user_model.dart';
import '../utils/http_service.dart' as http;
import 'sabi_bind.dart';
import 'sabi_ui.dart';

/// The account page when signed in, the sign-in dialog otherwise.
void openSabiAccount() {
  if (gFFI.userModel.isLogin &&
      isDesktop &&
      !bind.isDisableSettings() &&
      DesktopSettingPage.tabKeys.contains(SettingsTabKey.account)) {
    DesktopSettingPage.switch2page(SettingsTabKey.account);
  } else if (!gFFI.userModel.isLogin) {
    loginDialog();
  }
}

/// The choice of ID server, with a word about what it does.
class SabiServerChooser extends StatelessWidget {
  const SabiServerChooser({Key? key, this.enabled = true, this.onChanged})
      : super(key: key);

  final bool enabled;
  final VoidCallback? onChanged;

  Future<void> _change(Future<void> Function() change) async {
    final before = SabiServers.current.value;
    await change();
    final now = SabiServers.current.value;
    if (now == before) return;
    final strings = sabiStrings();
    showToast(strings.serverChanged(sabiServerName(strings, now)));
    onChanged?.call();
  }

  @override
  Widget build(BuildContext context) => Obx(() => SabiServerPicker(
        strings: sabiStrings(),
        server: SabiServers.current.value,
        enabled: enabled && SabiServers.canChange,
        onPick: (v) => _change(() => SabiServers.use(v)),
        onIran: (on) => _change(() => SabiServers.setIran(on)),
      ));
}

/// The notices that have to travel with the program.
void showSabiLicences(String notice) {
  gFFI.dialogManager.show((setState, close, context) {
    final s = sabiStrings();
    return CustomAlertDialog(
      title: _title('📜', s.licences),
      contentBoxConstraints: const BoxConstraints(minWidth: 400, maxWidth: 480),
      content: SelectionArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(s.licencesBody, style: const TextStyle(height: 1.7)),
            const SizedBox(height: 14),
            Text(notice,
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 12.5, height: 1.6)),
          ],
        ),
      ),
      actions: [
        dialogButton(s.sourceCode,
            onPressed: () => launchUrlString(kSabiRepo), isOutline: true),
        dialogButton('OK', onPressed: close),
      ],
      onSubmit: close,
      onCancel: close,
    );
  });
}

Widget _title(String emoji, String text) =>
    Row(mainAxisSize: MainAxisSize.min, children: [
      SabiEmoji(emoji, size: 22),
      const SizedBox(width: 10),
      Flexible(child: Text(text)),
    ]);

/// Creates an account with an invite code. True once signed in.
Future<bool?> signUpDialog() async {
  final username = TextEditingController();
  final password = TextEditingController();
  final repeat = TextEditingController();
  final invite = TextEditingController();
  String? nameError, passwordError, repeatError, inviteError;
  var error = '';
  var busy = false;
  var closed = false;

  final res = await gFFI.dialogManager.show<bool>((setState, close, context) {
    final s = sabiStrings();

    cancel() {
      closed = true;
      close(false);
    }

    submit() async {
      if (busy) return;
      final name = username.text.trim();
      final code = invite.text.trim();
      setState(() {
        error = '';
        nameError = RegExp(r'^[A-Za-z0-9_.-]{3,32}$').hasMatch(name)
            ? null
            : s.usernameRule;
        passwordError = password.text.length < 8 ? s.passwordRule : null;
        repeatError = password.text == repeat.text ? null : s.passwordsDiffer;
        inviteError = code.isEmpty ? s.inviteNeeded : null;
        busy = nameError == null &&
            passwordError == null &&
            repeatError == null &&
            inviteError == null;
      });
      if (!busy) return;
      try {
        final url = await bind.mainGetApiServer();
        final resp = await http.post(Uri.parse('$url/api/register'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'username': name,
              'password': password.text,
              'invite': code,
              'id': await bind.mainGetMyId(),
            }));
        final body =
            jsonDecode(decode_http_response(resp)) as Map<String, dynamic>;
        if (closed) return;
        if (body['error'] != null) {
          error = translate(body['error'].toString());
        } else {
          final login = gFFI.userModel.getLoginResponseFromAuthBody(body);
          await bind.mainSetLocalOption(
              key: 'access_token', value: login.access_token!);
          await bind.mainSetLocalOption(
              key: 'user_info', value: jsonEncode(login.user ?? {}));
          closed = true;
          close(true);
          showToast(s.welcome);
          return;
        }
      } catch (e) {
        debugPrint('Sign-up failed: $e');
        error = s.accountUnreachable;
      }
      if (!closed) setState(() => busy = false);
    }

    return CustomAlertDialog(
      title: _title('🎟️', s.signUp),
      contentBoxConstraints: const BoxConstraints(minWidth: 400, maxWidth: 440),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DialogTextField(
            title: s.username,
            controller: username,
            autoFocus: true,
            helperText: s.usernameRule,
            prefixIcon: DialogTextField.kUsernameIcon,
            errorText: nameError),
        PasswordWidget(
            controller: password,
            autoFocus: false,
            title: s.accountPassword,
            errorText: passwordError),
        PasswordWidget(
            controller: repeat,
            autoFocus: false,
            title: s.repeatPassword,
            errorText: repeatError),
        DialogTextField(
            title: s.inviteCode,
            controller: invite,
            autoFocus: false,
            hintText: 'XXXX-XXXX-XXXX',
            prefixIcon: const Icon(Icons.confirmation_number_outlined),
            errorText: inviteError),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(error,
                textAlign: TextAlign.center,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        if (busy)
          const Padding(
              padding: EdgeInsets.only(top: 10),
              child: LinearProgressIndicator()),
      ]),
      actions: [
        dialogButton(s.cancel, onPressed: cancel, isOutline: true),
        dialogButton(s.signUp, onPressed: busy ? null : submit),
      ],
      onSubmit: submit,
      onCancel: cancel,
    );
  });
  if (res == true) await UserModel.updateOtherModels();
  return res;
}

/// Adds a computer to the signed-in user's saved ones.
Future<void> saveComputerDialog(String id) async {
  if (!gFFI.userModel.isLogin && await loginDialog() != true) return;
  final ab = gFFI.abModel;
  if (!ab.listInitialized || !ab.current.initialized) {
    await ab.pullAb(force: ForcePullAb.listAndCurrent, quiet: false);
  }
  if (!ab.current.initialized || !ab.current.canWrite()) {
    showToast(sabiStrings().accountUnreachable);
    return;
  }
  if (ab.isCurrentAbFull(true)) return;

  final idController = IDTextEditingController(text: formatID(id));
  final known = ab.currentAbPeers.where((p) => p.id == id).firstOrNull;
  final name = TextEditingController(text: known?.alias ?? '');
  final note = TextEditingController(text: known?.note ?? '');
  String? idError;
  var error = '';
  var busy = false;

  await gFFI.dialogManager.show((setState, close, context) {
    final s = sabiStrings();

    submit() async {
      if (busy) return;
      final target = idController.id.trim();
      if (target.isEmpty) {
        setState(() => idError = s.saveNeedsId);
        return;
      }
      setState(() {
        idError = null;
        error = '';
        busy = true;
      });
      final alias = name.text.trim();
      final text = note.text.trim();
      final old = ab.currentAbPeers.where((p) => p.id == target).firstOrNull;
      String? failed;
      if (old == null) {
        failed = await ab.addIdToCurrent(target, alias, '', [], text);
      } else {
        var ok = true;
        if (old.alias != alias) {
          ok = await ab.changeAlias(id: target, alias: alias);
        }
        if (ok && old.note != text) {
          ok = await ab.changeNote(id: target, note: text);
        }
        if (!ok) failed = translate('Failed');
      }
      if (failed != null) {
        setState(() {
          busy = false;
          error = failed!;
        });
        return;
      }
      close();
      showToast(s.saved);
    }

    return CustomAlertDialog(
      title: _title('⭐', s.saveTitle),
      contentBoxConstraints: const BoxConstraints(minWidth: 400, maxWidth: 440),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DialogTextField(
            title: s.saveId,
            controller: idController,
            autoFocus: id.isEmpty,
            inputFormatters: [IDTextInputFormatter()],
            prefixIcon: const Icon(Icons.tag_rounded),
            errorText: idError),
        DialogTextField(
            title: s.saveName,
            controller: name,
            autoFocus: id.isNotEmpty,
            prefixIcon: const Icon(Icons.badge_outlined)),
        DialogTextField(
            title: s.saveNote,
            controller: note,
            autoFocus: false,
            prefixIcon: const Icon(Icons.notes_rounded)),
        if (error.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text(error,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
          ),
        if (busy)
          const Padding(
              padding: EdgeInsets.only(top: 10),
              child: LinearProgressIndicator()),
      ]),
      actions: [
        dialogButton(s.cancel, onPressed: close, isOutline: true),
        dialogButton(s.save, onPressed: busy ? null : submit),
      ],
      onSubmit: submit,
      onCancel: close,
    );
  });
}
