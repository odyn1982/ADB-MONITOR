#Requires -Version 5.1
# Regression tests for the audit of 2.7.0. No device or network required.
BeforeAll {
    Add-Type -AssemblyName System.Windows.Forms
    $path = Join-Path (Split-Path -Parent $PSScriptRoot) 'adb_monitor.ps1'
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($path,[ref]$null,[ref]$null)
    $names = 'Update-BackgroundAdbTasks','Stop-AllBackgroundAdbTasks','Complete-AdbChain','Save-AppLogcat','Show-AppPermissionsDialog','ConvertFrom-RuntimePermissions','Get-Sha256FromChecksumText','Stop-LiveLogcat','Update-AdbStatus','Read-BgFileText'
    foreach ($fn in $ast.FindAll({param($n) $n -is [Management.Automation.Language.FunctionDefinitionAst]},$false)) {
        if ($names -contains $fn.Name) { . ([scriptblock]::Create($fn.Extent.Text)) }
    }
    function T($key) { $key }
    function Show-Balloon($title,$message) { $script:notice=$message }
    function Write-AppLog { }
    function Show-SavedLogInExplorer { }
    function Get-LogDirectory { $TestDrive }
    function Get-DeviceLogHeader { 'header ' }
    function Get-SafeFileName { 'lab' }
    function Get-ApkInfo { }
    function Invoke-Adb { if($args[0] -eq 'devices -l'){return 'B device model:PhoneB'};return '42' }
    function Invoke-AdbUtf8 { @{Success=$true;Output="runtime permissions:`n  android.permission.CAMERA: granted=true";Error='';TimedOut=$false} }
    function Invoke-WithPausedTimer { $script:opened=$true; return [Windows.Forms.DialogResult]::Cancel }
    function Check-BackgroundLogs {}
    function Get-DeviceCapabilities {}
    function Update-CapabilitiesMenu {}
    function Update-DevicesMenu {}
    function Set-TrayText {}
    function Get-BatteryTelemetry {}
    function Update-BridgeMenuStatus {}
    function Get-PrivilegeBridgeStatus {}
}
Describe 'Kontrakty integracyjne' {
    BeforeEach {
        $script:BgTasks = New-Object System.Collections.Generic.List[object]
        $script:Recovery=@{}; $script:RecentJobs=New-Object System.Collections.Queue
        $script:notice=''; $script:opened=$false
    }
    It 'TECH-001 finalizuje zadanie bez procesu' {
        $script:BgTasks.Add(@{Kind='test';Results=New-Object System.Collections.Generic.List[object];Index=0;ArgList=@('fake');Proc=$null})
        Update-BackgroundAdbTasks
        $script:BgTasks.Count | Should -Be 0
    }
    It 'TECH-001 zatrzymuje pusta kolejke' {
        { Stop-AllBackgroundAdbTasks } | Should -Not -Throw
    }
    It 'TECH-001 odczytuje wyniki instalacji' {
        $results=New-Object System.Collections.Generic.List[object]
        $results.Add(@{Text='Success';ExitCode=0})
        Complete-AdbChain @{Results=$results;Ctx=@{Name='demo'};Kind='apk';ArgList=@('fake')}
        $script:notice | Should -Be 'ApkDoneBody'
    }
    It 'TECH-002 log zawiera dane' {
        Save-AppLogcat 'A' 'org.example'
        Get-Content -Raw (Get-ChildItem $TestDrive -Filter 'Logcat_App*').FullName | Should -Match 'CAMERA'
    }
    It 'TECH-002 otwiera okno dla wyniku z uprawnieniami' {
        Show-AppPermissionsDialog 'A' 'org.example'
        $script:opened | Should -BeTrue
    }
    It 'TECH-003 zachowuje jedyne dane po nieudanym zapisie' {
        $script:LogcatRawFile=Join-Path $TestDrive 'data.raw'
        Set-Content $script:LogcatRawFile 'sample'
        $script:LogcatFinalFile=Join-Path $TestDrive 'missing/log.txt'
        $script:itemLogcatLive=@{Text=''}
        Stop-LiveLogcat
        Test-Path (Join-Path $TestDrive 'data.raw') | Should -BeTrue
    }
    It 'PRODUCT-001 nie laczy nowego celu ze starym statusem' {
        $script:LastState='device';$script:PreferredSerial='A';$script:ActiveSerial='A'
        $script:CapsSerial='A';$script:LastBatteryCheck=Get-Date
        $script:itemStatus=@{Text='PhoneA 90%'};$script:notify=@{};$script:itemBatSummary=@{}
        Update-AdbStatus
        "$script:ActiveSerial $($script:itemStatus.Text)" | Should -Not -Match '^B |PhoneA 90%'
        $script:ActiveSerial | Should -BeNullOrEmpty
    }
    It 'TECH-006 odrzuca sume innego pliku' {
        $h='a'*64
        Get-Sha256FromChecksumText "$h  other.zip" 'x.zip' | Should -BeNullOrEmpty
    }
}
