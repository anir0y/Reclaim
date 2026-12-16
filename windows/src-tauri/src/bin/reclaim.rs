use reclaim_windows_lib::{ai, archives, scanner, trash_ops};
use std::env;
use std::io::{self, Write};
use std::process;

fn fmt_bytes(bytes: u64) -> String {
    let units = ["B", "KB", "MB", "GB", "TB"];
    let mut val = bytes as f64;
    let mut idx = 0;
    while val >= 1000.0 && idx < units.len() - 1 {
        val /= 1000.0;
        idx += 1;
    }
    if idx == 0 {
        format!("{} B", bytes)
    } else if val >= 100.0 {
        format!("{:.0} {}", val, units[idx])
    } else if val >= 10.0 {
        format!("{:.1} {}", val, units[idx])
    } else {
        format!("{:.2} {}", val, units[idx])
    }
}

fn print_help() {
    println!("Reclaim CLI v1.0.0 — Safe cleaner & disk inspector");
    println!();
    println!("USAGE:");
    println!("  reclaim scan [--json]                         Read-only cleanup report");
    println!("  reclaim clean [--dry-run] [--yes] [id]        Move safe (or named) categories to Recycle Bin");
    println!("  reclaim history [--json]                      List recently removed items");
    println!("  reclaim putback last                          Restore the last removed item");
    println!("  reclaim status [--json]                       Disk, local AI CLIs, and 7-Zip status");
}

fn main() {
    let args: Vec<String> = env::args().skip(1).collect();
    if args.is_empty() || matches!(args[0].as_str(), "-h" | "--help" | "help") {
        print_help();
        return;
    }

    let json = args.iter().any(|a| a == "--json");

    match args[0].as_str() {
        "scan" => {
            let categories = scanner::scan_cleanup();
            if json {
                println!("{}", serde_json::to_string_pretty(&categories).unwrap());
                return;
            }
            let safe_total: u64 = categories
                .iter()
                .filter(|c| c.safety == "safe")
                .map(|c| c.total_size)
                .sum();
            println!("Reclaim Scan Report");
            println!("-------------------");
            for c in &categories {
                println!(
                    "  [{:<6}] {:<36} {:>10} ({} items)  id={}",
                    c.safety.to_uppercase(),
                    c.name,
                    fmt_bytes(c.total_size),
                    c.item_count,
                    c.id
                );
            }
            println!();
            println!("Safe to clear: {}", fmt_bytes(safe_total));
        }

        "clean" => {
            let dry_run = args.iter().any(|a| a == "--dry-run");
            let yes = args.iter().any(|a| a == "--yes" || a == "-y");
            let target_id = args
                .iter()
                .skip(1)
                .find(|a| !a.starts_with('-'))
                .cloned();

            let categories = scanner::scan_cleanup();
            let chosen: Vec<_> = categories
                .into_iter()
                .filter(|c| match &target_id {
                    Some(id) => c.id == *id,
                    None => c.safety == "safe",
                })
                .collect();

            let items: Vec<(String, u64)> = chosen
                .iter()
                .flat_map(|c| c.items.iter().map(|i| (i.path.clone(), i.size)))
                .collect();
            let total: u64 = items.iter().map(|(_, s)| *s).sum();

            if items.is_empty() {
                if json {
                    println!("{{\"moved\":0,\"freedBytes\":0}}");
                } else {
                    println!("Nothing to clean.");
                }
                return;
            }

            if dry_run {
                if json {
                    println!("{}", serde_json::to_string_pretty(&chosen).unwrap());
                } else {
                    println!(
                        "Dry run: would move {} items ({}) to Recycle Bin.",
                        items.len(),
                        fmt_bytes(total)
                    );
                }
                return;
            }

            if !yes && !json {
                print!(
                    "Move {} items ({}) to Recycle Bin? [y/N]: ",
                    items.len(),
                    fmt_bytes(total)
                );
                let _ = io::stdout().flush();
                let mut line = String::new();
                let _ = io::stdin().read_line(&mut line);
                if !matches!(line.trim().to_lowercase().as_str(), "y" | "yes") {
                    println!("Cancelled.");
                    return;
                }
            }

            let res = trash_ops::move_paths_to_trash(items, "CLI".to_string());
            if json {
                println!("{}", serde_json::to_string_pretty(&res).unwrap());
            } else {
                println!(
                    "Moved {} items ({}) to Recycle Bin.",
                    res.entries.len(),
                    fmt_bytes(res.freed_bytes)
                );
                for err in res.errors {
                    eprintln!("  warning: {}", err);
                }
            }
        }

        "history" => {
            let entries = trash_ops::load_history();
            if json {
                println!("{}", serde_json::to_string_pretty(&entries).unwrap());
                return;
            }
            if entries.is_empty() {
                println!("No removed items recorded.");
                return;
            }
            for e in entries.iter().take(25) {
                println!(
                    "  [{:<8}] {:>9}  {}  ({})",
                    e.status.to_uppercase(),
                    fmt_bytes(e.size),
                    e.original_path,
                    e.source
                );
            }
        }

        "putback" => {
            let target = args.get(1).map(String::as_str).unwrap_or("");
            if target != "last" {
                eprintln!("Usage: reclaim putback last");
                process::exit(1);
            }
            let entries = trash_ops::load_history();
            let Some(last) = entries.iter().find(|e| e.status == "trashed") else {
                println!("No trashed items available to restore.");
                return;
            };
            match trash_ops::restore_history_entries(vec![last.id.clone()]) {
                Ok(_) => println!("Restored: {}", last.original_path),
                Err(e) => {
                    eprintln!("Restore failed: {}", e);
                    process::exit(1);
                }
            }
        }

        "status" => {
            let disk = scanner::get_disk_info();
            let providers = ai::detect_providers();
            let seven_zip = archives::seven_zip_status();
            if json {
                let payload = serde_json::json!({
                    "disk": disk,
                    "aiProviders": providers,
                    "sevenZip": seven_zip,
                });
                println!("{}", serde_json::to_string_pretty(&payload).unwrap());
                return;
            }
            println!("Disk: {} ({})", disk.name, disk.file_system);
            println!(
                "  Used: {} / {} ({} free)",
                fmt_bytes(disk.used),
                fmt_bytes(disk.total),
                fmt_bytes(disk.free)
            );
            println!("Local AI CLIs:");
            for p in providers {
                println!(
                    "  {:<12} {}",
                    p.name,
                    if p.available {
                        p.resolved_path.unwrap_or_else(|| "available".into())
                    } else {
                        "not found".into()
                    }
                );
            }
            println!(
                "7-Zip: {}",
                if seven_zip.available {
                    seven_zip.path.unwrap_or_else(|| "available".into())
                } else {
                    "not installed".into()
                }
            );
        }

        other => {
            eprintln!("Unknown command: {}", other);
            print_help();
            process::exit(1);
        }
    }
}
