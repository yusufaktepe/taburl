# TabURL

A minimal Manifest V3 browser extension and Rust Native Messaging host that keep
the URL of the active tab in `/tmp/taburl`.

The URL is updated when you:
- activate another tab;
- navigate the active tab to a new URL;
- focus a different browser window.

No remote-debugging port, polling, popup, or toolbar click is required.

## Requirements

- Google Chrome, Chromium, Brave, Vivaldi, Microsoft Edge or Firefox (121+) on Linux (native packages)
- Rust toolchain (`cargo` and `rustc`)
- `serde_json` (downloaded by Cargo during the first build)

## 1. Install the native host

Choose automatic or manual installation, then continue to step 2.

### Automatic installation

From the repository root, run:

```sh
./install.sh
```

For other browsers:

```sh
./install.sh chromium
./install.sh brave
./install.sh vivaldi
./install.sh edge
./install.sh firefox
```

Register multiple browsers with one build:

```sh
./install.sh brave vivaldi
./install.sh all
```

`all` creates registration directories for every listed browser, even if it is
not installed. The default remains Google Chrome. The installer builds the Rust
host once, installs it in `~/.local/bin`, and registers the fixed extension ID for each selected browser. No extension ID argument or root access is needed
for user-level registration.

| Browser | Directory under `$XDG_CONFIG_HOME` (default `~/.config`) | Extensions page |
| --- | --- | --- |
| Chrome | `google-chrome/NativeMessagingHosts` | `chrome://extensions` |
| Chromium | `chromium/NativeMessagingHosts` | `chrome://extensions` |
| Brave | `BraveSoftware/Brave-Browser/NativeMessagingHosts` | `brave://extensions` |
| Vivaldi | `vivaldi/NativeMessagingHosts` | `vivaldi://extensions` |
| Edge | `microsoft-edge/NativeMessagingHosts` | `edge://extensions` |
| Firefox | `~/.mozilla/native-messaging-hosts` | `about:debugging#/runtime/this-firefox` |

#### Installer options

```sh
./install.sh --help
./install.sh --prefix "$HOME/.local" brave
./install.sh --no-build chromium
./install.sh --uninstall brave
./install.sh --uninstall all
```

`--prefix DIR` installs the executable in `DIR/bin`; use an absolute path.
`--no-build` skips Cargo and requires an existing release executable (in
`native-host/target/release`, or under `CARGO_TARGET_DIR` if set).
Options can be combined with multiple browser names.

`--uninstall` removes the selected user-level manifests without building.
The shared executable is removed only when no supported browser registration
remains in the supported user-level configuration directories. Use the same `--prefix` and
`XDG_CONFIG_HOME` as during installation. For example:

```sh
./install.sh --prefix "$HOME/custom" --uninstall all
```

The default browser is Chrome, including for uninstallation. Remove the
unpacked extension separately through each browser's extensions page.
The installer does not delete the URL cache or build artifacts.

### Manual installation

If you prefer not to run `install.sh`, follow these steps from the repository
root. No root privileges are required for standard user-level registration.

#### Build and install the Rust executable

```sh
cargo build --release --manifest-path native-host/Cargo.toml
install -Dm755 "${CARGO_TARGET_DIR:-native-host/target}/release/taburl" \
    "$HOME/.local/bin/taburl"
```

#### Register the Native Messaging host

Choose the browser directory from the table above. For example, for Brave:

```sh
Config=${XDG_CONFIG_HOME:-$HOME/.config}
Browser=BraveSoftware/Brave-Browser
Dir="$Config/$Browser/NativeMessagingHosts"
mkdir -p "$Dir"
cp native-host/com.taburl.json.example \
    "$Dir/com.taburl.json"
```

For Chrome, set `Browser=google-chrome`; for Chromium, `Browser=chromium`;
for Vivaldi, `Browser=vivaldi`; and for Edge,
`Browser=microsoft-edge`. Repeat registration for each browser you want to use.

Open the copied `com.taburl.json` in a text editor and replace
`/ABSOLUTE/PATH/TO/taburl` with the absolute path printed by:

```sh
realpath "$HOME/.local/bin/taburl"
```

For example, the completed manifest might look like this:

```json
{
  "name": "com.taburl",
  "description": "TabURL native messaging host",
  "path": "/home/your-user/.local/bin/taburl",
  "type": "stdio",
  "allowed_origins": [
    "chrome-extension://dfdaochkjekjofhipdmedphgacfipand/"
  ]
}
```

Use your actual absolute executable path, escaping any special JSON characters
if necessary. Chrome does not expand `~` or `$HOME` or search `$PATH` in the
manifest. Leave `allowed_origins` unchanged: the extension already has a fixed
ID. Continue to step 2 after registration.

#### Firefox registration

```sh
MozillaDir=$HOME/.mozilla
Dir=$MozillaDir/native-messaging-hosts
mkdir -p "$Dir"
cp native-host/com.taburl.firefox.json.example \
    "$Dir/com.taburl.json"
```

Replace the executable path in the copied manifest with its absolute path, as
above. Firefox uses `allowed_extensions` with the fixed Gecko ID
`{e037421a-609f-41c2-bcef-0d5910de6f79}` instead of `allowed_origins`.

### Nonstandard installations

Sandboxed Flatpak/Snap packages and custom user-data directories may require
additional configuration and are not covered by this installer.

## 2. Load the extension

### Chromium-based browsers

1. Open the extensions page for your browser (see table above).
2. Enable **Developer mode**.
3. Choose **Load unpacked** and select the repository's `extension/` directory.

The public key in `manifest.json` fixes the extension ID to
`dfdaochkjekjofhipdmedphgacfipand`. Keep that key unchanged in future releases.
If upgrading from an earlier unpacked version, remove the old extension first.

### Firefox

For permanent installation, download `taburl.xpi` from the repository's GitHub Releases, then open `about:addons` and choose **Install Add-on From File** from the gear menu. Register the native host first using `./install.sh firefox`.

For development (temporary installation):

1. Copy `extension` to a separate directory, such as `firefox-extension`.
2. Replace the Chromium manifest with the supplied Firefox manifest:

   ```sh
   mv firefox-extension/manifest.json.firefox firefox-extension/manifest.json
   ```
3. Open `about:debugging#/runtime/this-firefox`.
4. Click **Load Temporary Add-on**.
5. Select `firefox-extension/manifest.json`.

Temporary add-ons are removed when Firefox exits. For permanent installation
on standard Firefox releases, obtain a Mozilla-signed XPI (an unlisted AMO
submission is sufficient). No signed XPI is included here.

## 3. Test

Load or reload the extension after registering the host. Do not restart Firefox
if using a temporary add-on. The extension will connect to the native host and update the file as tab activity changes.

Read the URL from a shell:

```sh
cat /tmp/taburl
```

Or assign it in Bash:

```bash
URL=$(< /tmp/taburl)
printf '%s\n' "$URL"
```

The file is created after the extension sends its first URL. It may not exist
until the browser has started and the extension has initialized.

## How it works

The extension uses `chrome.tabs.query()` with
`{ active: true, lastFocusedWindow: true }` and sends the URL through
Native Messaging. The Rust host reads the Native Messaging length-prefixed
JSON messages from standard input and writes changed URLs to
`/tmp/taburl`.

The host does not print to standard output because that stream is reserved for
the Native Messaging protocol. It does not poll. It reuses the message buffer, caches the last URL in memory,
limits incoming messages to 1 MiB, and atomically replaces the output file
with permissions `0600`. Release builds prioritize binary size.
If the output file is deleted, it is recreated on the next changed URL.

## Notes

- This is intended for a single active browser instance/profile. If multiple
  profiles or independent browser instances run concurrently, they can write to
  the same `/tmp/taburl` file.
- `chrome://` and other restricted pages may not expose a URL in the same way
  as ordinary web pages.
- `/tmp` is temporary and is normally cleared on reboot.

