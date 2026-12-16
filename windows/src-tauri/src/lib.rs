pub mod ai;
pub mod archives;
pub mod models;
pub mod safety;
pub mod scanner;
pub mod trash_ops;
pub mod uninstaller;

use models::{
    AiProviderInfo, AiRecommendation, AppSettings, ArchiveRecord, CleanupCategory, CompressRequest,
    DiskInfo, DuplicateGroup, FolderEntry, HistoryEntry, InstalledApp, LargeFile, SevenZipStatus,
    SmartCandidate, TrashResult, UsageSlice,
};
use tauri::{
    menu::{Menu, MenuItem},
    tray::{MouseButton, MouseButtonState, TrayIconBuilder, TrayIconEvent},
    Manager,
};
use tauri_plugin_global_shortcut::{Code, GlobalShortcutExt, Modifiers, Shortcut, ShortcutState};

#[tauri::command]
fn get_home_dir() -> String {
    safety::home_dir().to_string_lossy().to_string()
}

#[tauri::command]
fn get_disk_info() -> DiskInfo {
    scanner::get_disk_info()
}

#[tauri::command]
async fn scan_breakdown() -> Result<Vec<UsageSlice>, String> {
    tokio::task::spawn_blocking(scanner::scan_breakdown)
        .await
        .map_err(|e| e.to_string())
}

#[tauri::command]
async fn scan_cleanup() -> Result<Vec<CleanupCategory>, String> {
    tokio::task::spawn_blocking(scanner::scan_cleanup)
        .await
        .map_err(|e| e.to_string())
}

#[tauri::command]
async fn scan_folder(path: String) -> Result<Vec<FolderEntry>, String> {
    tokio::task::spawn_blocking(move || scanner::scan_folder(&path))
        .await
        .map_err(|e| e.to_string())?
}

#[tauri::command]
async fn scan_large_files(min_mb: u64) -> Result<Vec<LargeFile>, String> {
    tokio::task::spawn_blocking(move || scanner::scan_large_files(min_mb))
        .await
        .map_err(|e| e.to_string())
}

#[tauri::command]
async fn scan_duplicates() -> Result<Vec<DuplicateGroup>, String> {
    tokio::task::spawn_blocking(scanner::scan_duplicates)
        .await
        .map_err(|e| e.to_string())
}

#[tauri::command]
async fn scan_smart_candidates() -> Result<Vec<SmartCandidate>, String> {
    tokio::task::spawn_blocking(scanner::scan_smart_candidates)
        .await
        .map_err(|e| e.to_string())
}

#[tauri::command]
async fn move_to_trash(items: Vec<(String, u64)>, source: String) -> Result<TrashResult, String> {
    tokio::task::spawn_blocking(move || trash_ops::move_paths_to_trash(items, source))
        .await
        .map_err(|e| e.to_string())
}

#[tauri::command]
fn get_history() -> Vec<HistoryEntry> {
    trash_ops::load_history()
}

#[tauri::command]
async fn restore_history(ids: Vec<String>) -> Result<Vec<HistoryEntry>, String> {
    tokio::task::spawn_blocking(move || trash_ops::restore_history_entries(ids))
        .await
        .map_err(|e| e.to_string())?
}

#[tauri::command]
async fn purge_history(ids: Vec<String>) -> Result<Vec<HistoryEntry>, String> {
    tokio::task::spawn_blocking(move || trash_ops::purge_history_entries(ids))
        .await
        .map_err(|e| e.to_string())?
}

#[tauri::command]
fn clear_history() -> Result<Vec<HistoryEntry>, String> {
    trash_ops::clear_history_log()
}

#[tauri::command]
fn reveal_path(path: String) -> Result<(), String> {
    trash_ops::reveal_in_file_manager(&path)
}

#[tauri::command]
fn get_settings() -> AppSettings {
    safety::load_settings()
}

#[tauri::command]
fn save_settings(settings: AppSettings) -> Result<AppSettings, String> {
    safety::save_settings(&settings)?;
    Ok(settings)
}

#[tauri::command]
fn add_never_touch(path: String) -> Result<AppSettings, String> {
    let mut settings = safety::load_settings();
    if !settings.never_touch.contains(&path) {
        settings.never_touch.push(path);
        safety::save_settings(&settings)?;
    }
    Ok(settings)
}

#[tauri::command]
fn detect_ai_providers() -> Vec<AiProviderInfo> {
    ai::detect_providers()
}

#[tauri::command]
fn preview_ai_prompt(candidates: Vec<SmartCandidate>) -> String {
    ai::build_triage_prompt(&candidates)
}

#[tauri::command]
async fn run_ai_triage(
    provider: String,
    candidates: Vec<SmartCandidate>,
) -> Result<Vec<AiRecommendation>, String> {
    tokio::task::spawn_blocking(move || ai::run_local_ai_triage(&provider, candidates))
        .await
        .map_err(|e| e.to_string())?
}

// Phase 2: Uninstaller & 7-Zip Archives

#[tauri::command]
async fn list_installed_apps() -> Result<Vec<InstalledApp>, String> {
    tokio::task::spawn_blocking(uninstaller::list_installed_apps)
        .await
        .map_err(|e| e.to_string())
}

#[tauri::command]
fn launch_uninstaller(uninstall_string: String) -> Result<(), String> {
    uninstaller::launch_app_uninstaller(&uninstall_string)
}

#[tauri::command]
fn seven_zip_status() -> SevenZipStatus {
    archives::seven_zip_status()
}

#[tauri::command]
async fn compress_path(request: CompressRequest) -> Result<ArchiveRecord, String> {
    tokio::task::spawn_blocking(move || archives::compress_path(request))
        .await
        .map_err(|e| e.to_string())?
}

#[tauri::command]
fn list_archives() -> Vec<ArchiveRecord> {
    archives::load_archives()
}

#[tauri::command]
async fn verify_archive(id: String) -> Result<Vec<ArchiveRecord>, String> {
    tokio::task::spawn_blocking(move || archives::verify_archive_record(&id))
        .await
        .map_err(|e| e.to_string())?
}

#[tauri::command]
fn remove_archive_record(id: String) -> Result<Vec<ArchiveRecord>, String> {
    archives::remove_archive_record(&id)
}

fn show_main_window(app: &tauri::AppHandle) {
    if let Some(win) = app.get_webview_window("main") {
        let _ = win.unminimize();
        let _ = win.show();
        let _ = win.set_focus();
    }
}

fn format_gb(bytes: u64) -> String {
    format!("{:.1} GB", bytes as f64 / 1_000_000_000.0)
}

#[cfg_attr(mobile, tauri::mobile_entry_point)]
pub fn run() {
    tauri::Builder::default()
        .plugin(tauri_plugin_opener::init())
        .plugin(tauri_plugin_global_shortcut::Builder::new().build())
        .setup(|app| {
            // System Tray with quick disk status
            let disk = scanner::get_disk_info();
            let status_text = format!(
                "{} · {} free of {}",
                disk.name,
                format_gb(disk.free),
                format_gb(disk.total)
            );
            let status_item = MenuItem::with_id(app, "status", &status_text, false, None::<&str>)?;
            let show_item = MenuItem::with_id(app, "show", "Open Reclaim", true, None::<&str>)?;
            let quit_item = MenuItem::with_id(app, "quit", "Quit Reclaim", true, None::<&str>)?;
            let menu = Menu::with_items(app, &[&status_item, &show_item, &quit_item])?;

            let mut tray_builder = TrayIconBuilder::new()
                .menu(&menu)
                .tooltip(format!("Reclaim — {}", status_text))
                .on_menu_event(|app, event| match event.id.as_ref() {
                    "show" => show_main_window(app),
                    "quit" => app.exit(0),
                    _ => {}
                })
                .on_tray_icon_event(|tray, event| {
                    if let TrayIconEvent::Click {
                        button: MouseButton::Left,
                        button_state: MouseButtonState::Up,
                        ..
                    } = event
                    {
                        show_main_window(tray.app_handle());
                    }
                });

            if let Some(icon) = app.default_window_icon() {
                tray_builder = tray_builder.icon(icon.clone());
            }
            let _ = tray_builder.build(app);

            // Global Hotkey: Ctrl+Alt+R on Windows/Linux, Alt+Cmd+R on macOS
            #[cfg(target_os = "macos")]
            let shortcut = Shortcut::new(Some(Modifiers::ALT | Modifiers::SUPER), Code::KeyR);
            #[cfg(not(target_os = "macos"))]
            let shortcut = Shortcut::new(Some(Modifiers::CONTROL | Modifiers::ALT), Code::KeyR);

            let _ = app.global_shortcut().on_shortcut(shortcut, |app, _s, event| {
                if event.state() == ShortcutState::Pressed {
                    show_main_window(app);
                }
            });

            Ok(())
        })
        .invoke_handler(tauri::generate_handler![
            get_home_dir,
            get_disk_info,
            scan_breakdown,
            scan_cleanup,
            scan_folder,
            scan_large_files,
            scan_duplicates,
            scan_smart_candidates,
            move_to_trash,
            get_history,
            restore_history,
            purge_history,
            clear_history,
            reveal_path,
            get_settings,
            save_settings,
            add_never_touch,
            detect_ai_providers,
            preview_ai_prompt,
            run_ai_triage,
            list_installed_apps,
            launch_uninstaller,
            seven_zip_status,
            compress_path,
            list_archives,
            verify_archive,
            remove_archive_record,
        ])
        .run(tauri::generate_context!())
        .expect("error while running Reclaim");
}
