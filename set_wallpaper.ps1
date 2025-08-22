# Run as Administrator
$wallpaperPath = "C:\Windows\Web\Wallpaper\YourCompany\wallpaper.jpg"

# Function: Set wallpaper for a specific registry hive
function Set-WallpaperRegistry {
    param (
        [string]$regPath
    )

    Set-ItemProperty -Path "$regPath" -Name Wallpaper -Value $wallpaperPath
    Set-ItemProperty -Path "$regPath" -Name WallpaperStyle -Value "2"        # Stretch
    Set-ItemProperty -Path "$regPath" -Name TileWallpaper -Value "0"
}

# 1. Set for current user
Set-WallpaperRegistry -regPath "HKCU:\Control Panel\Desktop"
RUNDLL32.EXE user32.dll,UpdatePerUserSystemParameters

# 2. Set for default user (for new users)
$defaultHive = "HKU\DefaultUser"
reg load HKU\DefaultUser "C:\Users\Default\NTUSER.DAT" | Out-Null
try {
    Set-WallpaperRegistry -regPath "Registry::HKEY_USERS\DefaultUser\Control Panel\Desktop"
} finally {
    reg unload HKU\DefaultUser | Out-Null
}

# 3. Set for all existing users
# Get all user profiles except system ones
$profileList = Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\ProfileList'
foreach ($profile in $profileList) {
    $sid = $profile.PSChildName
    $profilePath = $profile.GetValue('ProfileImagePath')

    # Skip system profiles
    if ($profilePath -match 'System32|ServiceProfiles|LocalService|NetworkService') {
        continue
    }

    # Load user hive if not loaded
    if (-not (Test-Path "HKU\$sid")) {
        $ntUserDat = "$profilePath\NTUSER.DAT"
        if (Test-Path $ntUserDat) {
            try {
                reg load "HKU\$sid" "$ntUserDat" | Out-Null
                $loaded = $true
            } catch {
                Write-Warning "Failed to load hive for $sid"
                continue
            }
        } else {
            continue
        }
    } else {
        $loaded = $false
    }

    try {
        Set-WallpaperRegistry -regPath "Registry::HKEY_USERS\$sid\Control Panel\Desktop"
    } catch {
        Write-Warning "Failed to set wallpaper for $sid"
    } finally {
        if ($loaded) {
            reg unload "HKU\$sid" | Out-Null
        }
    }
}
