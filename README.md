# Chrome Current Tab URL

A minimal Chrome Manifest V3 extension and Rust Native Messaging host that keep
the URL of the active tab in `/tmp/chrome-current-url`.

The URL is updated when you:
- activate another tab;
- navigate the active tab to a new URL;
- focus a different Chrome window.

No remote-debugging port, polling, popup, or toolbar click is required.

## Requirements

- Chromium based browser on Linux
- Rust toolchain (`cargo` and `rustc`)

## 1. Build the native host

From the repository root:

```sh
cargo build --release --manifest-path native-host/Cargo.toml
```

Install the executable somewhere stable:

```sh
install -Dm755 native-host/target/release/chrome-current-url \
    "$HOME/.local/bin/chrome-current-url"
```

The native messaging manifest must use the executable's absolute path.

## 2. Load the extension

1. Open `chrome://extensions`.
2. Enable **Developer mode**.
3. Choose **Load unpacked**.
4. Select this repository's `extension/` directory.
5. Copy the extension ID shown on its card.

Keep the extension in the same directory. Its ID can change if you remove and
reload it from a different location.

## 3. Register the native messaging host

For Google Chrome, create its native messaging host directory:

```sh
mkdir -p "$HOME/.config/google-chrome/NativeMessagingHosts"
```

For Chromium, use:

```sh
mkdir -p "$HOME/.config/chromium/NativeMessagingHosts"
```

Copy the example manifest to the appropriate directory. For Google Chrome:

```sh
cp native-host/com.current_tab_url.json.example \
    "$HOME/.config/google-chrome/NativeMessagingHosts/com.current_tab_url.json"
```

Edit `com.current_tab_url.json` and replace:

- `/ABSOLUTE/PATH/TO/chrome-current-url` with the output of
  `realpath "$HOME/.local/bin/chrome-current-url"`;
- `YOUR_EXTENSION_ID` with the extension ID from `chrome://extensions`.

Example:

```json
{
  "name": "com.current_tab_url",
  "description": "Writes the active Chrome tab URL to /tmp/chrome-current-url",
  "path": "/home/your-user/.local/bin/chrome-current-url",
  "type": "stdio",
  "allowed_origins": [
    "chrome-extension://abcdefghijklmnopqrstuvwxyzabcdef/"
  ]
}
```

The `path` must be an absolute path. Chrome does not expand `~`, `$HOME`, or
search `$PATH` for this executable.

## 4. Restart Chrome and test

Completely quit and restart Chrome after registering the host. The extension
will connect to the native host and update the file as tab activity changes.

Read the URL from a shell:

```sh
cat /tmp/chrome-current-url
```

Or assign it in Bash:

```bash
URL=$(< /tmp/chrome-current-url)
printf '%s\n' "$URL"
```

The file is created after the extension sends its first URL. It may not exist
until Chrome has started and the extension has initialized.

## How it works

The extension uses `chrome.tabs.query()` with
`{ active: true, lastFocusedWindow: true }` and sends the URL through Chrome
Native Messaging. The Rust host reads the Native Messaging length-prefixed
JSON messages from standard input and writes changed URLs to
`/tmp/chrome-current-url`.

The host does not print to standard output because that stream is reserved for
the Native Messaging protocol. It does not poll or keep a separate cache.

## Notes

- This is intended for a single active Chrome instance/profile. If multiple
  profiles or independent Chrome instances run concurrently, they can write to
  the same `/tmp/chrome-current-url` file.
- `chrome://` and other restricted pages may not expose a URL in the same way
  as ordinary web pages.
- `/tmp` is temporary and is normally cleared on reboot.
