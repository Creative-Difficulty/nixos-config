user_pref("zen.widget.linux.transparency", true);
user_pref("browser.shell.checkDefaultBrowser", false);
// Filled in where users/linux.nix and users/darwin.nix link this file
user_pref("media.hardware-video-decoding.force-enabled", @force_hardware_decoding@);
// Neither the RTX 2060 nor the M2 Pro can decode AV1 in hardware, so sites would fall back to CPU decoding
user_pref("media.av1.enabled", false);
user_pref("ui.systemUsesDarkTheme", 1);
user_pref("layout.css.prefers-color-scheme.content-override", 0);
user_pref("browser.tabs.animate", false);
