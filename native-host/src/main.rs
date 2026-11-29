use std::fs;
use std::io::{self, Read};
use std::path::Path;

fn main() -> io::Result<()> {
    const URL_FILE: &str = "/tmp/chrome-current-url";

    let stdin = io::stdin();
    let mut input = stdin.lock();

    loop {
        let mut header = [0u8; 4];

        match input.read_exact(&mut header) {
            Ok(()) => {}
            Err(e) if e.kind() == io::ErrorKind::UnexpectedEof => break,
            Err(e) => return Err(e),
        }

        let size = u32::from_le_bytes(header) as usize;
        let mut buffer = vec![0; size];

        input.read_exact(&mut buffer)?;

        let message: serde_json::Value =
            serde_json::from_slice(&buffer).map_err(io::Error::other)?;

        let Some(url) = message.get("url").and_then(|value| value.as_str()) else {
            continue;
        };

        if fs::read_to_string(URL_FILE).is_ok_and(|current| current == url) {
            continue;
        }

        fs::write(Path::new(URL_FILE), url)?;
    }

    Ok(())
}
