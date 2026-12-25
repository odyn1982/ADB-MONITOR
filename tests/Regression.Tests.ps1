#Requires -Version 5.1
# Regression tests for the audit of 2.7.0. No device or network required.
BeforeAll {
    . (Join-Path $PSScriptRoot 'Source.ps1')
    function T($key) { $key }
    function Show-SavedLogInExplorer { }
    function Get-LogDirectory { $TestDrive }
    function Get-DeviceLogHeader { 'header ' }
    function Get-SafeFileName { 'lab' }
    function Invoke-Adb { '42' }
    function Invoke-AdbUtf8 { @{Success=$true;Output="runtime permissions:`n  android.permission.CAMERA: granted=true";Error='';TimedOut=$false} }
    function Show-AppDialog { $script:opened=$true; return 'Cancel' }
    . $script:FakeCalls
}
Describe 'Kontrakty integracyjne' {
    BeforeEach {
        Reset-TestState
        $script:opened=$false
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
        $script:Balloons[-1] | Should -Be 'ApkDoneTitle | ApkDoneBody'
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
        Stop-LiveLogcat
        $script:Balloons[-1] | Should -Be 'LiveLogSaveErrTitle | RecoveryLog'
        Test-Path (Join-Path $TestDrive 'data.raw') | Should -BeTrue
    }
    It 'PRODUCT-001 nie laczy nowego celu ze starym statusem' {
        Set-TestPhone 'A' 'PhoneA'
        $script:PreferredSerial='A'; $script:LastBatInfo=@{Level=90}; Show-DeviceStatusText
        $script:StatusText | Should -Match 'PhoneA.*90%'
        Update-AdbStatus $false "List of devices attached`nB device model:PhoneB"
        "$script:ActiveSerial $script:StatusText $($notify.Text)" | Should -Not -Match '^B |PhoneA|90%'
        $script:ActiveSerial | Should -BeNullOrEmpty
        $script:LastBatInfo | Should -BeNullOrEmpty
    }
    It 'TECH-006 odrzuca sume innego pliku' {
        $h='a'*64
        Get-Sha256FromChecksumText "$h  other.zip" 'x.zip' | Should -BeNullOrEmpty
    }
}
