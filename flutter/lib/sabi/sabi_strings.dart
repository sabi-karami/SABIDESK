/// Texts that only exist in SABIDESK. Everything else goes through RustDesk's
/// own translation tables.
class SabiStrings {
  const SabiStrings(this.fa);

  final bool fa;

  String _t(String persian, String english) => fa ? persian : english;

  String get yourId => _t('شناسه این سیستم', 'This computer’s ID');
  String get password => _t('رمز یک‌بار مصرف', 'One-time password');
  String get copyInvite => _t('کپی شناسه و رمز', 'Copy ID and password');
  String get copyId => _t('کپی شناسه', 'Copy ID');
  String get copyPassword => _t('کپی رمز', 'Copy password');
  String get newPassword => _t('رمز تازه', 'New password');
  String get passwordSettings => _t('تنظیم رمز', 'Password settings');
  String get settings => _t('تنظیمات', 'Settings');

  String get online => _t('آنلاین', 'Online');
  String get connecting => _t('در حال اتصال', 'Connecting');
  String get offline => _t('منتظر سرور', 'Waiting for the server');
  String get stopped => _t('سرویس خاموش است', 'Service is off');
  String get startService => _t('روشن کردن سرویس', 'Start service');

  String onlineFor(String time) =>
      _t('$time پیوسته در دسترس', 'Reachable for $time');
  String retryingFor(String time) =>
      _t('تلاش خودکار، $time', 'Retrying on its own, $time');
  String get stoppedHint =>
      _t('تا روشن نشود کسی نمی‌تواند وصل شود', 'Nobody can connect until it’s on');

  String get connectTitle =>
      _t('به کدام سیستم وصل می‌شوی؟', 'Which computer do you want to reach?');
  String get enterId => _t('شناسه یا نام سیستم', 'ID or computer name');
  String get connect => _t('اتصال', 'Connect');
  String get pasteAndConnect => _t('چسباندن و اتصال', 'Paste and connect');
  String get nothingToPaste => _t(
      'شناسه‌ای در کلیپ‌بورد نیست', 'There’s no ID on the clipboard');
  String get files => _t('فایل‌ها', 'Files');
  String get terminal => _t('ترمینال', 'Terminal');
  String get camera => _t('دوربین', 'Camera');
  String get tunnel => _t('تونل TCP', 'TCP tunnel');
  String get askApproval => _t('درخواست اجازه', 'Ask to connect');

  String get installTitle =>
      _t('همیشه در دسترس باشد', 'Keep it always reachable');
  String get installBody => _t(
      'با نصب، SABIDESK همراه ویندوز روشن می‌شود و حتی پیش از ورود کاربر آنلاین است.',
      'Once installed, SABIDESK starts with Windows and is online even before anyone signs in.');
  String get installButton => _t('نصب', 'Install');

  String get ownServer => _t('سرور شخصی', 'Your own server');
  String get publicServer =>
      _t('سرور عمومی RustDesk', 'RustDesk public server');
  String get setServer => _t('تنظیم سرور خودم', 'Set my own server');

  String duration(Duration d) {
    String text;
    if (d.inDays > 0) {
      text = _t('${d.inDays} روز و ${d.inHours % 24} ساعت',
          '${d.inDays}d ${d.inHours % 24}h');
    } else if (d.inHours > 0) {
      text = _t('${d.inHours} ساعت و ${d.inMinutes % 60} دقیقه',
          '${d.inHours}h ${d.inMinutes % 60}m');
    } else if (d.inMinutes > 0) {
      text = _t('${d.inMinutes} دقیقه', '${d.inMinutes}m');
    } else {
      text = _t('${d.inSeconds} ثانیه', '${d.inSeconds}s');
    }
    return fa ? persianDigits(text) : text;
  }

  static String persianDigits(String s) => s.replaceAllMapped(
      RegExp('[0-9]'), (m) => String.fromCharCode(0x06F0 + int.parse(m[0]!)));
}

/// The ID and one-time password one SABIDESK copies and another one pastes.
class SabiInvite {
  const SabiInvite(this.id, this.password);

  final String id;
  final String? password;

  static String encode(String id, String? password) {
    final cleanId = id.replaceAll(' ', '');
    return password == null || password.isEmpty
        ? 'SABIDESK\nID: $cleanId'
        : 'SABIDESK\nID: $cleanId\nPassword: $password';
  }

  /// Accepts a copied invite, or a bare ID such as `123 456 789`.
  static SabiInvite? parse(String? raw) {
    final text = raw?.trim() ?? '';
    if (text.isEmpty || text.length > 400) return null;
    final id = RegExp(r'^ID:[ \t]*(\S[^\r\n]*?)[ \t]*$', multiLine: true)
        .firstMatch(text)
        ?.group(1);
    if (id != null) {
      final password =
          RegExp(r'^Password:[ \t]*(\S+)[ \t]*$', multiLine: true)
              .firstMatch(text)
              ?.group(1);
      return SabiInvite(id.replaceAll(' ', ''), password);
    }
    final bare = text.replaceAll(' ', '');
    return RegExp(r'^\d{6,16}$').hasMatch(bare) ? SabiInvite(bare, null) : null;
  }
}
