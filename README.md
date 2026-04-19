# support-toolkit

A working collection of scripts from day-to-day production support. IIS, Windows Event Log, networking, Oracle, plus assorted helpers. Not a framework. Just the scripts that have repeatedly saved me hours, cleaned up and shared.

## Contents

| Folder | Area |
|---|---|
| `iis/` | Log collection, site restarts, scheduled refreshes, cleanups |
| `event-viewer/` | Windows Event Log extraction by date range or source |
| `networking/` | Morning network sanity checks, DNS lookups, route management, log search |
| `oracle/` | TNS checks, connection tests, query runners |
| `dotfiles/` | PowerShell profile plus bash setup for Windows and Ubuntu |
| `api-scripts/` | PowerShell `Invoke-RestMethod` test template |
| `misc/` | CSV cleanup, HTML-to-markdown converters, cross-log search helpers |

## Philosophy

Every support engineer rewrites the same scripts. This is my long-lived reference copy, now public so nobody has to start from zero. Most scripts are single-file and intentionally readable. Copy, paste, adapt.

## Running

### PowerShell (Windows)

```powershell
cd iis
.\get_logs.ps1
```

Unblock scripts downloaded from the internet:
```powershell
Unblock-File -Path .\*.ps1
```

### Bash (Linux / WSL / macOS)

```bash
chmod +x dotfiles/*.sh
./dotfiles/oracle_scripts.sh
```

### BAT (Windows)

```cmd
cd networking
network_overview.bat
```

## Requirements

- Windows 10/11 or Server 2016+ for the PS1 scripts
- PowerShell 5.1+ (7+ preferred)
- Bash 4+ for the `.sh` scripts
- Oracle Instant Client, if you use the Oracle helpers

## A word of caution

These have been used in production. Your environment is not mine. Read before running — especially the cleanup scripts.

## Licence

MIT
# support_toolkit
