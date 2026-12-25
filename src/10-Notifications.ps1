# --- Windows toast notifications (WinRT, PowerShell 5.1) with balloon fallback ---
function Register-ToastAppId {
    if ($null -ne $script:ToastReady) { return $script:ToastReady }
    try {
        $null = [Windows.UI.Notifications.ToastNotificationManager, Windows.UI.Notifications, ContentType = WindowsRuntime]
        $null = [Windows.Data.Xml.Dom.XmlDocument, Windows.Data.Xml.Dom.XmlDocument, ContentType = WindowsRuntime]
        if ($script:IsPortable) {
            # Portable: leave no registry traces on someone else's PC -> use PowerShell's own app id
            $script:ToastAppIdInUse = '{1AC14E77-02E7-4E5D-B744-2EB1AE5198B7}\WindowsPowerShell\v1.0\powershell.exe'
        } else {
            $key = "HKCU:\Software\Classes\AppUserModelId\$($script:ToastAppId)"
            if (-not (Test-Path -LiteralPath $key)) { New-Item -Path $key -Force | Out-Null }
            Set-ItemProperty -LiteralPath $key -Name "DisplayName" -Value "ADB Monitor"
            $ico = Join-Path $PSScriptRoot "icons\usb-connected-256.ico"
            if (Test-Path -LiteralPath $ico) { Set-ItemProperty -LiteralPath $key -Name "IconUri" -Value $ico }
            $script:ToastAppIdInUse = $script:ToastAppId
        }
        $script:ToastReady = $true
    } catch {
        Write-AppLog "Toast notifications unavailable" $_
        $script:ToastReady = $false
    }
    return $script:ToastReady
}

function Show-Toast([string]$title, [string]$msg, [string]$kind) {
    if (-not (Register-ToastAppId)) { return $false }
    try {
        $t = [System.Security.SecurityElement]::Escape($title)
        $m = [System.Security.SecurityElement]::Escape($msg)
        $audio = if ($kind -eq "Info" -or $kind -eq "None") { "<audio silent=`"true`"/>" } else { "" }
        $xmlText = "<toast><visual><binding template=`"ToastGeneric`"><text>$t</text><text>$m</text></binding></visual>$audio</toast>"
        $doc = New-Object Windows.Data.Xml.Dom.XmlDocument
        $doc.LoadXml($xmlText)
        $toast = New-Object Windows.UI.Notifications.ToastNotification($doc)
        $toast.Tag = "adbm" + [guid]::NewGuid().ToString("N").Substring(0, 10)
        $toast.Group = "ADBMonitor"
        $toast.ExpirationTime = [DateTimeOffset]::Now.AddHours(12)
        [Windows.UI.Notifications.ToastNotificationManager]::CreateToastNotifier($script:ToastAppIdInUse).Show($toast)
        return $true
    } catch {
        $script:ToastFailCount++
        Write-AppLog "Show-Toast failed ($($script:ToastFailCount))" $_
        return $false
    }
}

function Show-Balloon([string]$title, [string]$msg, [System.Windows.Forms.ToolTipIcon]$iconType) {
    if ($script:UseToasts -and $script:ToastFailCount -lt 3) {
        if (Show-Toast $title $msg ([string]$iconType)) { return }
    }
    $notify.BalloonTipTitle = $title
    $notify.BalloonTipText = $msg
    $notify.BalloonTipIcon = $iconType
    $notify.ShowBalloonTip(3500)
}
