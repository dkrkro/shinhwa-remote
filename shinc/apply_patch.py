#!/usr/bin/env python3
"""SHINC-Remote build customization, applied in CI after checkout (hbb_common is a submodule)."""
import pathlib
import sys

APP_NAME = "SHINC-Remote"
SERVER = "121.163.207.28"
PUB_KEY = "bGY+kk0p3R1dz33YGpUpIWdbOBP53a+BQDQavzaxCPI="

root = pathlib.Path(__file__).resolve().parent.parent
cfg = root / "libs" / "hbb_common" / "src" / "config.rs"
text = cfg.read_text(encoding="utf-8")

edits = [
    (
        'pub static ref APP_NAME: RwLock<String> = RwLock::new("RustDesk".to_owned());',
        f'pub static ref APP_NAME: RwLock<String> = RwLock::new("{APP_NAME}".to_owned());',
    ),
    (
        'pub const RENDEZVOUS_SERVERS: &[&str] = &["rs-ny.rustdesk.com"];',
        f'pub const RENDEZVOUS_SERVERS: &[&str] = &["{SERVER}"];',
    ),
    (
        'pub const RS_PUB_KEY: &str = "OeVuKk5nlHiXp+APNn0Y3pC1Iwpwn44JGqrQCsWqmBw=";',
        f'pub const RS_PUB_KEY: &str = "{PUB_KEY}";',
    ),
    (
        "pub static ref DEFAULT_DISPLAY_SETTINGS: RwLock<HashMap<String, String>> = Default::default();",
        "pub static ref DEFAULT_DISPLAY_SETTINGS: RwLock<HashMap<String, String>> = RwLock::new("
        'vec![("view_style".to_owned(), "adaptive".to_owned())].into_iter().collect());',
    ),
    (
        "pub static ref OVERWRITE_SETTINGS: RwLock<HashMap<String, String>> = Default::default();",
        "pub static ref OVERWRITE_SETTINGS: RwLock<HashMap<String, String>> = RwLock::new("
        'vec![("enable-check-update".to_owned(), "N".to_owned()), '
        '("allow-auto-update".to_owned(), "N".to_owned())].into_iter().collect());',
    ),
]

for old, new in edits:
    count = text.count(old)
    if count != 1:
        sys.exit(f"patch target found {count} times: {old}")
    text = text.replace(old, new)

cfg.write_text(text, encoding="utf-8")
print(f"patched {cfg}: app={APP_NAME} server={SERVER}")
