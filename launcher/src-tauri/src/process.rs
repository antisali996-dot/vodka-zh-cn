use std::{
    fs::{self, File, OpenOptions},
    io::{BufRead, BufReader, Read, Seek, SeekFrom, Write},
    path::{Path, PathBuf},
    process::{Command, ExitStatus, Stdio},
    sync::{Arc, Mutex, mpsc},
    thread,
    time::{Duration, Instant, SystemTime, UNIX_EPOCH},
};

use anyhow::{Context, Result, ensure};
use serde::{Deserialize, Serialize};
use tauri::{AppHandle, Emitter, Manager};

pub(crate) mod crash;

use crate::{
    config::{self, Config, PlayStationInput},
    settings::{self, DEFAULT, SETTINGS, Values},
};

#[cfg(all(test, windows))]
use crate::config::GAME_EXE;
mod diagnose;
use diagnose::*;
mod environment;
use crate::platform::LaunchContext;
#[cfg(target_os = "linux")]
pub(crate) use environment::dry_check;
#[cfg(windows)]
pub(crate) use environment::is_managed_larp_env;
use environment::*;
mod evidence;
use evidence::*;
mod output;
pub(crate) use output::Output;
use output::read_lines;
mod plan;
use plan::*;
mod preparation;
use preparation::*;
mod runner;
use runner::*;
mod runtimes;
pub use runtimes::runtime_dir;
use runtimes::*;

#[derive(Clone, Copy, Debug, Deserialize, PartialEq, Serialize)]
#[serde(rename_all = "camelCase")]
pub enum Kind {
    Play,
    Shaders,
    Profile,
}

impl Kind {
    fn label(self) -> &'static str {
        match self {
            Self::Play => "Play",
            Self::Shaders => "Prepare Shaders",
            Self::Profile => "NVIDIA Shader Profile",
        }
    }
}

#[derive(Clone, Serialize)]
#[serde(rename_all = "camelCase")]
struct Status {
    kind: Kind,
    active: bool,
    message: String,
    done: Option<u64>,
    total: Option<u64>,
    failed: bool,
    cancelled: bool,
    startup_error: Option<StartupError>,
    crash: Option<crash::Crash>,
}

#[derive(Serialize, Clone)]
pub struct Line {
    pub source: &'static str,
    pub text: String,
}

#[derive(Default)]
struct Active {
    kind: Option<Kind>,
    cancelled: bool,
}

#[derive(Clone, Default)]
pub struct Runner {
    active: Arc<Mutex<Active>>,
    pub(crate) history: Arc<Mutex<crate::diagnostics::History>>,
}

pub(crate) use crate::platform::{command, ensure_nvprofile, run_nvprofile_elevated};
#[cfg(all(test, windows))]
use crate::platform::{nvprofile_probe, ps_single_quote};

#[cfg(all(test, windows))]
mod tests_contract;

#[cfg(test)]
mod tests_evidence;
#[cfg(all(test, windows))]
mod tests_launch;
#[cfg(test)]
mod tests_preparation;

#[cfg(all(test, target_os = "linux"))]
mod tests_linux;

/// Launches `vodka.exe` directly without initializing WebView2 (`--device-play`),
/// keeping the same config validation, environment setup, and `logs/launcher.log`
/// format while saving ~150-350 MB of resident Chromium memory on 16 GiB hosts.
pub fn run_device_play(base: &Path) -> Result<i32> {
    let mut config = Config::load(base)?;
    config.validate()?;
    let root = runtime_dir(&config.paths.larp_exe)?;
    let ctx = LaunchContext::new(&mut config, Kind::Play)?;
    let nvidia = configure_for_vendor(&mut config, Kind::Play, crate::hardware::detect().vendor_id)?;
    let mut command = planned(&ctx, &config, &root, Kind::Play, false)?;
    crate::pcsetup::repair_bundled_promoted_sidecars(&config, &root);
    let logs = base.join("logs");
    fs::create_dir_all(&logs)?;
    let mut log = OpenOptions::new()
        .create(true)
        .append(true)
        .open(logs.join("launcher.log"))?;
    let _ = writeln!(log, "[launcher] Play • {}", config.paths.larp_exe.display());
    if nvidia {
        crate::platform::ensure_nvprofile_with(&config.paths.larp_exe, &root, |is_status, text| {
            if !is_status {
                let _ = writeln!(log, "[launcher] {text}");
            }
        });
    }
    let mut child = command.spawn().context("Starting vodka.exe")?;
    let stdout = child.stdout.take().unwrap();
    let stderr = child.stderr.take().unwrap();
    let (send, receive) = mpsc::sync_channel(256);
    let error_send = send.clone();
    thread::spawn(move || read_lines(stdout, "stdout", send));
    thread::spawn(move || read_lines(stderr, "stderr", error_send));
    let mut exit = None;
    let mut disconnected = false;
    let mut exited_at = None;
    while exit.is_none() || !disconnected {
        match receive.recv_timeout(Duration::from_millis(60)) {
            Ok(line) => {
                let _ = writeln!(log, "[{}] {}", line.source, line.text);
                for _ in 0..255 {
                    match receive.try_recv() {
                        Ok(more) => {
                            let _ = writeln!(log, "[{}] {}", more.source, more.text);
                        }
                        Err(mpsc::TryRecvError::Disconnected) => {
                            disconnected = true;
                            break;
                        }
                        Err(mpsc::TryRecvError::Empty) => break,
                    }
                }
            }
            Err(mpsc::RecvTimeoutError::Disconnected) => disconnected = true,
            Err(mpsc::RecvTimeoutError::Timeout) => {}
        }
        if exit.is_none() {
            exit = child.try_wait()?;
            if exit.is_some() {
                exited_at = Some(Instant::now());
            }
        }
        if exited_at.is_some_and(|time| time.elapsed() > Duration::from_secs(1)) {
            break;
        }
        if disconnected && exit.is_none() {
            thread::sleep(Duration::from_millis(60));
        }
    }
    let status = exit.unwrap();
    let message = if status.success() {
        "Play finished".to_owned()
    } else {
        format!("Play exited with {}", status)
    };
    let _ = writeln!(log, "[launcher] {message}");
    Ok(status.code().unwrap_or(1))
}
