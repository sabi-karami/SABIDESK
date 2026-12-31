use hbb_common::regex::Regex;
use std::ops::Deref;

mod en;
mod fa;

pub const LANGS: &[(&str, &str)] = &[("en", "English"), ("fa", "فارسی")];

/// The saved choice, else the language of the system when it is Persian, else English.
fn resolve_lang(saved_lang: &str, locale: &str) -> &'static str {
    let lang = if saved_lang.is_empty() {
        locale
    } else {
        saved_lang
    };
    match lang.split(|c| c == '-' || c == '_').next() {
        Some(x) if x.eq_ignore_ascii_case("fa") => "fa",
        _ => "en",
    }
}

#[cfg(not(any(target_os = "android", target_os = "ios")))]
pub fn translate(name: String) -> String {
    let locale = sys_locale::get_locale().unwrap_or_default();
    translate_locale(name, &locale)
}

pub fn translate_locale(name: String, locale: &str) -> String {
    let lang = resolve_lang(
        &hbb_common::config::LocalConfig::get_option("lang"),
        locale,
    );
    let m = match lang {
        "fa" => fa::T.deref(),
        _ => en::T.deref(),
    };
    let (name, placeholder_value) = extract_placeholder(&name);
    let replace = |s: &&str| {
        let mut s = s.to_string();
        if let Some(value) = placeholder_value.as_ref() {
            s = s.replace("{}", &value);
        }
        if !crate::is_rustdesk() {
            if s.contains("RustDesk")
                && !name.starts_with("upgrade_rustdesk_server_pro")
                && name != "powered_by_me"
            {
                let app_name = crate::get_app_name();
                if !app_name.contains("RustDesk") {
                    s = s.replace("RustDesk", &app_name);
                } else {
                    // https://github.com/rustdesk/rustdesk-server-pro/issues/845
                    // If app_name contains "RustDesk" (e.g., "RustDesk-Admin"), we need to avoid
                    // replacing "RustDesk" within the already-substituted app_name, which would
                    // cause duplication like "RustDesk-Admin" -> "RustDesk-Admin-Admin".
                    //
                    // app_name only contains alphanumeric and hyphen.
                    const PLACEHOLDER: &str = "#A-P-P-N-A-M-E#";
                    if !s.contains(PLACEHOLDER) {
                        s = s.replace(&app_name, PLACEHOLDER);
                        s = s.replace("RustDesk", &app_name);
                        s = s.replace(PLACEHOLDER, &app_name);
                    } else {
                        // It's very unlikely to reach here.
                        // Skip replacement to avoid incorrect result.
                    }
                }
            }
        }
        s
    };
    if let Some(v) = m.get(&name as &str) {
        if !v.is_empty() {
            return replace(v);
        }
    }
    if lang != "en" {
        if let Some(v) = en::T.get(&name as &str) {
            if !v.is_empty() {
                return replace(v);
            }
        }
    }
    replace(&name.as_str())
}

// Matching pattern is {}
// Write {value} in the UI and {} in the translation file
//
// Example:
// Write in the UI: translate("There are {24} hours in a day")
// Write in the translation file: ("There are {} hours in a day", "{} hours make up a day")
fn extract_placeholder(input: &str) -> (String, Option<String>) {
    if let Ok(re) = Regex::new(r#"\{(.*?)\}"#) {
        if let Some(captures) = re.captures(input) {
            if let Some(inner_match) = captures.get(1) {
                let name = re.replace(input, "{}").to_string();
                let value = inner_match.as_str().to_string();
                return (name, Some(value));
            }
        }
    }
    (input.to_string(), None)
}

mod test {
    #[test]
    fn test_extract_placeholders() {
        use super::extract_placeholder as f;

        assert_eq!(f(""), ("".to_string(), None));
        assert_eq!(
            f("{3} sessions"),
            ("{} sessions".to_string(), Some("3".to_string()))
        );
        assert_eq!(f(" } { "), (" } { ".to_string(), None));
        // Allow empty value
        assert_eq!(
            f("{} sessions"),
            ("{} sessions".to_string(), Some("".to_string()))
        );
        // Match only the first one
        assert_eq!(
            f("{2} times {4} makes {8}"),
            ("{} times {4} makes {8}".to_string(), Some("2".to_string()))
        );
    }

    #[test]
    fn test_resolve_lang() {
        use super::resolve_lang as f;

        assert_eq!(f("", "fa-IR"), "fa");
        assert_eq!(f("", "fa_IR.UTF-8"), "fa");
        assert_eq!(f("", "en-US"), "en");
        assert_eq!(f("", "de-DE"), "en");
        assert_eq!(f("en", "fa-IR"), "en");
        assert_eq!(f("fa", "en-US"), "fa");
        // A language an older version offered.
        assert_eq!(f("zh-cn", "fa-IR"), "en");
    }

    #[test]
    fn test_translations_keep_the_placeholders_of_their_english_text() {
        use super::*;

        // Some callers fill `{}` themselves (Dart `.replaceAll('{}', ...)`), so the English text,
        // not only the key, decides how many `{}` a translation needs.
        for (key, value) in fa::T.iter() {
            if value.is_empty() {
                continue;
            }
            let english = en::T.get(key).filter(|v| !v.is_empty()).unwrap_or(key);
            assert_eq!(
                english.matches("{}").count(),
                value.matches("{}").count(),
                "{key:?} => {value:?}"
            );
        }
    }
}
