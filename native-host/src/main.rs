use std::fs;
use std::io::{self, Read, Write};
use std::os::unix::fs::OpenOptionsExt;

const URL_FILE: &str = "/tmp/chrome-current-url";
const MAX_MESSAGE_SIZE: usize = 1024 * 1024;

fn write_url(url: &str) -> io::Result<()> {
    let tmp = format!("{}.{}", URL_FILE, std::process::id());

    let result = (|| {
        let mut file = fs::OpenOptions::new()
            .write(true)
            .create_new(true)
            .mode(0o600)
            .open(&tmp)?;

        file.write_all(url.as_bytes())?;
        fs::rename(&tmp, URL_FILE)
    })();

    if result.is_err() {
        let _ = fs::remove_file(&tmp);
    }

    result
}

fn main() -> io::Result<()> {
    let stdin = io::stdin();
    let mut input = stdin.lock();

    let mut header = [0u8; 4];
    let mut buffer = Vec::new();
    let mut last_url = String::new();

    loop {
        match input.read_exact(&mut header) {
            Ok(()) => {}
            Err(e) if e.kind() == io::ErrorKind::UnexpectedEof => break,
            Err(e) => return Err(e),
        }

        let size = u32::from_ne_bytes(header) as usize;

        if size == 0 || size > MAX_MESSAGE_SIZE {
            return Err(io::Error::new(
                io::ErrorKind::InvalidData,
                "invalid message size",
            ));
        }

        buffer.resize(size, 0);
        input.read_exact(&mut buffer)?;

        let message: serde_json::Value =
            serde_json::from_slice(&buffer).map_err(io::Error::other)?;

        let Some(url) = message["url"].as_str() else {
            continue;
        };

        if url.is_empty() || url == last_url {
            continue;
        }

        write_url(url)?;

        last_url.clear();
        last_url.push_str(url);
    }

    Ok(())
}

