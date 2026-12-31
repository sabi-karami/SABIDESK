/// Texts that only exist in SABIDESK. Everything else goes through the
/// translation tables in src/lang.
class SabiStrings {
  const SabiStrings(this.fa);

  final bool fa;

  String _t(String persian, String english) => fa ? persian : english;

  String get home => _t('خانه', 'Home');
  String get server => _t('سرور', 'Server');
  String get security => _t('امنیت', 'Security');
  String get account => _t('حساب کاربری', 'Account');
  String get settings => _t('تنظیمات', 'Settings');
  String get lightMode => _t('حالت روشن', 'Light mode');
  String get darkMode => _t('حالت تیره', 'Dark mode');
  String get otherLanguage => _t('English', 'فارسی');

  String get yourId => _t('شناسه این سیستم', 'This computer’s ID');
  String get password => _t('رمز یک‌بار مصرف', 'One-time password');
  String get copyInvite => _t('کپی شناسه و رمز', 'Copy ID and password');
  String get copyId => _t('کپی شناسه', 'Copy ID');
  String get copyPassword => _t('کپی رمز', 'Copy password');
  String get newPassword => _t('رمز تازه', 'New password');
  String get passwordSettings => _t('تنظیم رمز', 'Password settings');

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
  String get cancel => _t('انصراف', 'Cancel');
  String get save => _t('ذخیره', 'Save');

  String get saveTitle => _t('ذخیره در حساب من', 'Save to my account');
  String get saveId => _t('شناسه سیستم', 'Computer ID');
  String get saveName => _t('نام دلخواه', 'A name you’ll recognise');
  String get savePassword => _t('رمز (اختیاری)', 'Password (optional)');
  String get saveNote => _t('یادداشت (اختیاری)', 'Note (optional)');
  String get saveNeedsId =>
      _t('شناسه سیستم را وارد کن', 'Enter the computer’s ID');
  String get saved => _t('ذخیره شد', 'Saved');
  String get savedList => _t('ذخیره‌شده‌ها', 'Saved');
  String get savedEmpty => _t(
      'هنوز سیستمی ذخیره نکرده‌ای. بعد از ورود، هر سیستمی را که با ستاره ذخیره کنی همین‌جا می‌بینی، روی هر رایانه‌ای که وارد شوی.',
      'Nothing saved yet. Sign in, then tap the star to save a computer. It shows up here wherever you sign in.');

  String get installTitle =>
      _t('همیشه در دسترس باشد', 'Keep it always reachable');
  String get installBody => _t(
      'با نصب، SABIDESK همراه ویندوز روشن می‌شود و حتی پیش از ورود کاربر آنلاین است.',
      'Once installed, SABIDESK starts with Windows and is online even before anyone signs in.');
  String get installButton => _t('نصب', 'Install');

  String get ownServer => _t('سرور صابی', 'Sabi server');
  String get publicServer => _t('سرور عمومی', 'Public server');
  String get iranServer => _t('سرور ایران', 'Iran server');
  String get customServer => _t('سرور دلخواه', 'Custom server');
  String get serverTitle => _t('از کدام سرور وصل شود؟', 'Which server to use?');
  String get serverHint => _t(
      'دو سیستم فقط وقتی همدیگر را پیدا می‌کنند که سرورشان یکی باشد.',
      'Two computers find each other only when they use the same server.');
  String get iranHint => _t('با تیک زدن فعال می‌شود', 'Tick it to turn it on');
  String serverChanged(String name) =>
      _t('حالا از $name استفاده می‌شود', 'Now using $name');

  String get signIn => _t('ورود', 'Sign in');
  String get signUp => _t('ساخت حساب', 'Create account');
  String get noAccount =>
      _t('حساب نداری؟ با کد دعوت بساز', 'No account? Create one with an invite');
  String get username => _t('نام کاربری', 'Username');
  String get accountPassword => _t('رمز عبور', 'Password');
  String get repeatPassword => _t('تکرار رمز عبور', 'Repeat password');
  String get inviteCode => _t('کد دعوت', 'Invite code');
  String get usernameRule => _t('۳ تا ۳۲ حرف انگلیسی، عدد، نقطه یا خط تیره',
      '3 to 32 letters, digits, dots or dashes');
  String get passwordRule =>
      _t('دست‌کم ۸ نویسه', 'At least 8 characters');
  String get passwordsDiffer =>
      _t('دو رمز یکی نیستند', 'The passwords don’t match');
  String get inviteNeeded => _t('کد دعوت لازم است', 'An invite code is needed');
  String get welcome => _t('حساب ساخته شد', 'Account created');
  String get accountUnreachable => _t(
      'سرور حساب پاسخ نداد. اینترنت را بررسی کن و دوباره امتحان کن.',
      'The account server didn’t answer. Check your internet and try again.');

  String get licences => _t('مجوزها', 'Licences');
  String get licencesBody => _t(
      'این برنامه نرم‌افزار آزاد است و با مجوز AGPL-3.0 منتشر می‌شود. کد منبع آن در مخزن زیر است.',
      'This is free software under the AGPL-3.0 licence. Its source code is in the repository below.');
  String get sourceCode => _t('کد منبع', 'Source code');
  String get aboutTagline =>
      _t('رایانه‌ات، هر جا که باشی', 'Your computer, wherever you are');

  String get setupTitle => _t('به صابی‌دسک خوش آمدی', 'Welcome to SABIDESK');
  String get setupBody => _t(
      'چند ثانیه تا دسترسی همیشگی به این سیستم.',
      'A few seconds to always-on access.');
  String get setupFolder => _t('محل نصب', 'Install folder');
  String get setupChange => _t('تغییر', 'Change');
  String get setupStartMenu => _t('منوی استارت', 'Start menu');
  String get setupDesktop => _t('آیکون دسکتاپ', 'Desktop icon');
  String get setupPrinter => _t('چاپگر راه دور', 'Remote printer');
  String get setupGo => _t('نصب کن', 'Install now');
  String get setupBusy => _t('در حال نصب…', 'Installing…');
  String get setupPortable => _t('بدون نصب اجرا کن', 'Run without installing');
  String get setupLicence => _t('با نصب، مجوز AGPL-3.0 را می‌پذیری',
      'Installing accepts the AGPL-3.0 licence');
  List<(String, String)> get setupPoints => fa
      ? const [
          ('🚀', 'همراه ویندوز روشن می‌شود'),
          ('🔐', 'اتصال رمزنگاری‌شده'),
          ('🔄', 'خودش به‌روز می‌شود'),
        ]
      : const [
          ('🚀', 'Starts with Windows'),
          ('🔐', 'Encrypted connections'),
          ('🔄', 'Keeps itself up to date'),
        ];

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
