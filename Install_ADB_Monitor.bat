@echo off
setlocal
set "BAT_FILE=%~f0"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -Command "$c=[System.IO.File]::ReadAllText($env:BAT_FILE,[System.Text.Encoding]::UTF8);$m='###PS_'+'START###';$i=$c.IndexOf($m);if($i -ge 0){&([scriptblock]::Create($c.Substring($i+$m.Length)))}"
exit /b %errorlevel%
###PS_START###
# ============================================================
# ADB Monitor v2.7.0 - Bilingual GUI Installer + Portable + Tools Picker (PL / EN)
# ============================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$InstallerDir        = Split-Path -Parent $env:BAT_FILE
$AppVersion          = "2.7.0"
$UninstallBatBase64  = "QGVjaG8gb2ZmDQpzZXRsb2NhbA0Kc2V0ICJCQVRfRklMRT0lfmYwIg0KcG93ZXJzaGVsbC5leGUgLU5vUHJvZmlsZSAtU1RBIC1FeGVjdXRpb25Qb2xpY3kgQnlwYXNzIC1XaW5kb3dTdHlsZSBIaWRkZW4gLUNvbW1hbmQgIiRjPVtTeXN0ZW0uSU8uRmlsZV06OlJlYWRBbGxUZXh0KCRlbnY6QkFUX0ZJTEUsW1N5c3RlbS5UZXh0LkVuY29kaW5nXTo6VVRGOCk7JG09JyMjI1BTXycrJ1NUQVJUIyMjJzskaT0kYy5JbmRleE9mKCRtKTtpZigkaSAtZ2UgMCl7Jihbc2NyaXB0YmxvY2tdOjpDcmVhdGUoJGMuU3Vic3RyaW5nKCRpKyRtLkxlbmd0aCkpKX0iDQpleGl0IC9iICVlcnJvcmxldmVsJQ0KIyMjUFNfU1RBUlQjIyMNCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09DQojIEFEQiBNb25pdG9yIHYyLjcuMCAtIFVuaW5zdGFsbGVyIChQTCAvIEVOKQ0KIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0NCkFkZC1UeXBlIC1Bc3NlbWJseU5hbWUgU3lzdGVtLldpbmRvd3MuRm9ybXMNCkFkZC1UeXBlIC1Bc3NlbWJseU5hbWUgU3lzdGVtLkRyYXdpbmcNCg0KJHJlZ1BhdGggICAgICA9ICJIS0NVOlxTb2Z0d2FyZVxNaWNyb3NvZnRcV2luZG93c1xDdXJyZW50VmVyc2lvblxVbmluc3RhbGxcQURCTW9uaXRvciINCiRJbnN0YWxsZXJEaXIgPSBTcGxpdC1QYXRoIC1QYXJlbnQgJGVudjpCQVRfRklMRQ0KJEluc3RhbGxEaXIgICA9ICRudWxsDQoNCiMgMSkgRm9sZGVyIG5leHQgdG8gdGhpcyAuYmF0IChub3JtYWwgY2FzZSksIDIpIEluc3RhbGxMb2NhdGlvbiBmcm9tIHRoZSByZWdpc3RyeSwgMykgZGVmYXVsdCAlTE9DQUxBUFBEQVRBJVxBREJNb25pdG9yDQokY2FuZGlkYXRlcyA9IEAoJEluc3RhbGxlckRpcikNCnRyeSB7ICRjYW5kaWRhdGVzICs9IChHZXQtSXRlbVByb3BlcnR5IC1MaXRlcmFsUGF0aCAkcmVnUGF0aCAtTmFtZSAiSW5zdGFsbExvY2F0aW9uIiAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSkuSW5zdGFsbExvY2F0aW9uIH0gY2F0Y2gge30NCiRjYW5kaWRhdGVzICs9IChKb2luLVBhdGggJGVudjpMT0NBTEFQUERBVEEgIkFEQk1vbml0b3IiKQ0KZm9yZWFjaCAoJGMgaW4gJGNhbmRpZGF0ZXMpIHsNCiAgICBpZiAoJGMgLWFuZCAoVGVzdC1QYXRoIC1MaXRlcmFsUGF0aCAoSm9pbi1QYXRoICRjICJhZGJfbW9uaXRvci5wczEiKSkpIHsgJEluc3RhbGxEaXIgPSAkYzsgYnJlYWsgfQ0KfQ0KaWYgKC1ub3QgJEluc3RhbGxEaXIpIHsgJEluc3RhbGxEaXIgPSAkSW5zdGFsbGVyRGlyIH0NCiRJbnN0YWxsRGlyID0gW1N5c3RlbS5JTy5QYXRoXTo6R2V0RnVsbFBhdGgoJEluc3RhbGxEaXIpLlRyaW1FbmQoJ1wnKQ0KDQojIFNhZmV0eTogbmV2ZXIgdHJlYXQgYSBkcml2ZSByb290IG9yIGEgdXNlci9zeXN0ZW0gZm9sZGVyIGFzIHRoZSBhcHBsaWNhdGlvbiBmb2xkZXINCmZ1bmN0aW9uIFRlc3QtU2FmZUFwcERpcihbc3RyaW5nXSRkaXIpIHsNCiAgICBpZiAoLW5vdCAkZGlyKSB7IHJldHVybiAkZmFsc2UgfQ0KICAgICRyb290ID0gW1N5c3RlbS5JTy5QYXRoXTo6R2V0UGF0aFJvb3QoJGRpcikNCiAgICBpZiAoLW5vdCAkcm9vdCAtb3IgJGRpci5MZW5ndGggLWxlICRyb290LlRyaW1FbmQoJ1wnKS5MZW5ndGgpIHsgcmV0dXJuICRmYWxzZSB9DQogICAgJHByb3RlY3RlZCA9IEAoDQogICAgICAgICRlbnY6VVNFUlBST0ZJTEUsICRlbnY6TE9DQUxBUFBEQVRBLCAkZW52OkFQUERBVEEsICRlbnY6U3lzdGVtUm9vdCwgJGVudjpQcm9ncmFtRmlsZXMsICR7ZW52OlByb2dyYW1GaWxlcyh4ODYpfSwgJGVudjpURU1QLA0KICAgICAgICBbRW52aXJvbm1lbnRdOjpHZXRGb2xkZXJQYXRoKCJEZXNrdG9wIiksIFtFbnZpcm9ubWVudF06OkdldEZvbGRlclBhdGgoIk15RG9jdW1lbnRzIiksDQogICAgICAgIChKb2luLVBhdGggJGVudjpVU0VSUFJPRklMRSAiRG93bmxvYWRzIikNCiAgICApDQogICAgZm9yZWFjaCAoJHBkIGluICRwcm90ZWN0ZWQpIHsNCiAgICAgICAgaWYgKC1ub3QgJHBkKSB7IGNvbnRpbnVlIH0NCiAgICAgICAgdHJ5IHsgaWYgKCRkaXIgLWllcSBbU3lzdGVtLklPLlBhdGhdOjpHZXRGdWxsUGF0aCgkcGQpLlRyaW1FbmQoJ1wnKSkgeyByZXR1cm4gJGZhbHNlIH0gfSBjYXRjaCB7fQ0KICAgIH0NCiAgICByZXR1cm4gKFRlc3QtUGF0aCAtTGl0ZXJhbFBhdGggKEpvaW4tUGF0aCAkZGlyICJhZGJfbW9uaXRvci5wczEiKSkNCn0NCiRhcHBEaXJPayA9IFRlc3QtU2FmZUFwcERpciAkSW5zdGFsbERpcg0KDQojIE1vdmUgd29ya2luZyBkaXJlY3Rvcnkgb3V0IG9mICRJbnN0YWxsRGlyIHNvIFdpbmRvd3MgZG9lcyBub3QgbG9jayB0aGUgZm9sZGVyDQp0cnkgeyBTZXQtTG9jYXRpb24gLUxpdGVyYWxQYXRoICRlbnY6VEVNUCB9IGNhdGNoIHt9DQoNCiMgRGV0ZWN0IGxhbmd1YWdlIGZyb20gY29uZmlnIG9yIFdpbmRvd3MgVUkNCiR1aUxhbmcgPSBbU3lzdGVtLkdsb2JhbGl6YXRpb24uQ3VsdHVyZUluZm9dOjpDdXJyZW50VUlDdWx0dXJlLlR3b0xldHRlcklTT0xhbmd1YWdlTmFtZS5Ub1VwcGVyKCkNCiRMYW5nID0gaWYgKCR1aUxhbmcgLWVxICJQTCIpIHsgIlBMIiB9IGVsc2UgeyAiRU4iIH0NCiRjZmdGaWxlID0gSm9pbi1QYXRoICRJbnN0YWxsRGlyICJhZGJfbW9uaXRvcl9jb25maWcudHh0Ig0KaWYgKFRlc3QtUGF0aCAtTGl0ZXJhbFBhdGggJGNmZ0ZpbGUpIHsNCiAgICB0cnkgew0KICAgICAgICBmb3JlYWNoICgkbG4gaW4gKEdldC1Db250ZW50IC1MaXRlcmFsUGF0aCAkY2ZnRmlsZSAtRW5jb2RpbmcgVVRGOCAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSkpIHsNCiAgICAgICAgICAgIGlmICgkbG4gLW1hdGNoICdeXHMqTGFuZ3VhZ2Vccyo9XHMqKFBMfEVOKVxzKiQnKSB7ICRMYW5nID0gJG1hdGNoZXNbMV0uVG9VcHBlcigpIH0NCiAgICAgICAgfQ0KICAgIH0gY2F0Y2gge30NCn0NCg0KJFQgPSBpZiAoJExhbmcgLWVxICJQTCIpIHsNCiAgICBAew0KICAgICAgICBUaXRsZSAgICAgICA9ICJEZWluc3RhbGF0b3IgQURCIE1vbml0b3IgdjIuNy4wIg0KICAgICAgICBDb25maXJtICAgICA9ICJDenkgbmEgcGV3bm8gY2hjZXN6IG9kaW5zdGFsb3dhxIcgQURCIE1vbml0b3IgeiBmb2xkZXJ1OmByYG4kSW5zdGFsbERpcmByYG5gcmBuWm9zdGFuxIUgdXN1bmnEmXRlIHNrcsOzdHkgKE1lbnUgU3RhcnQsIFB1bHBpdCwgQXV0b3N0YXJ0KSwgcGxpa2kgcHJvZ3JhbXUsIGZvbGRlciB0b29sc1wgb3JheiB3cGlzIHcgcHJvZ3JhbWFjaCBXaW5kb3dzLiINCiAgICAgICAgS2VlcENmZyAgICAgPSAiQ3p5IHVzdW7EhcSHIHRha8W8ZSB6YXBpc2FuZSB1c3Rhd2llbmlhIChhZGJfbW9uaXRvcl9jb25maWcudHh0LCDFm2NpZcW8a2kgbmFyesSZZHppLCBrb21lbmR5IFNoaXp1a3UvUG9ydGVyKT9gcmBuYHJgblRBSyA9IHVzdcWEIHdzenlzdGtvIGNhxYJrb3dpY2llYHJgbk5JRSA9IHphY2hvd2FqIHBsaWsga29uZmlndXJhY2ppIG5hIHByenlzesWCb8WbxIciDQogICAgICAgIE5vdEFwcERpciAgID0gIkZvbGRlcjpgcmBuJEluc3RhbGxEaXJgcmBubmllIHd5Z2zEhWRhIG5hIGZvbGRlciBBREIgTW9uaXRvciAoYnJhayBhZGJfbW9uaXRvci5wczEgbHViIGZvbGRlciBzeXN0ZW1vd3kgLyBnxYLDs3dueSBkeXNrdSkuYHJgbmByYG5ab3N0YW7EhSB1c3VuacSZdGUgdHlsa28gc2tyw7N0eSBpIHdwaXMgdyBwcm9ncmFtYWNoIFdpbmRvd3MgLSDFvGFkbmUgcGxpa2kgbmllIHpvc3RhbsSFIHNrYXNvd2FuZS5gcmBuYHJgbktvbnR5bnVvd2HEhz8iDQogICAgICAgIERvbmUgICAgICAgID0gIkFEQiBNb25pdG9yIHpvc3RhxYIgcG9tecWbbG5pZSBvZGluc3RhbG93YW55LiINCiAgICAgICAgTGVmdG92ZXIgICAgPSAiYHJgbmByYG5Gb2xkZXIgemF3aWVyYSBpbm5lIHBsaWtpLCB3acSZYyBuaWUgem9zdGHFgiB1c3VuacSZdHk6YHJgbiRJbnN0YWxsRGlyIg0KICAgIH0NCn0gZWxzZSB7DQogICAgQHsNCiAgICAgICAgVGl0bGUgICAgICAgPSAiQURCIE1vbml0b3IgdjIuNy4wIFVuaW5zdGFsbGVyIg0KICAgICAgICBDb25maXJtICAgICA9ICJBcmUgeW91IHN1cmUgeW91IHdhbnQgdG8gdW5pbnN0YWxsIEFEQiBNb25pdG9yIGZyb206YHJgbiRJbnN0YWxsRGlyYHJgbmByYG5UaGlzIHdpbGwgcmVtb3ZlIFN0YXJ0IE1lbnUsIERlc2t0b3AsIFN0YXJ0dXAgc2hvcnRjdXRzLCB0aGUgcHJvZ3JhbSBmaWxlcywgdGhlIHRvb2xzXCBmb2xkZXIsIGFuZCB0aGUgV2luZG93cyBBcHBzIGVudHJ5LiINCiAgICAgICAgS2VlcENmZyAgICAgPSAiRG8geW91IGFsc28gd2FudCB0byBkZWxldGUgc2F2ZWQgc2V0dGluZ3MgKGFkYl9tb25pdG9yX2NvbmZpZy50eHQsIHRvb2wgcGF0aHMsIFNoaXp1a3UvUG9ydGVyIGNvbW1hbmRzKT9gcmBuYHJgbllFUyA9IGRlbGV0ZSBldmVyeXRoaW5nIGNvbXBsZXRlbHlgcmBuTk8gPSBrZWVwIGNvbmZpZ3VyYXRpb24gZmlsZXMgZm9yIGZ1dHVyZSB1c2UiDQogICAgICAgIE5vdEFwcERpciAgID0gIlRoZSBmb2xkZXI6YHJgbiRJbnN0YWxsRGlyYHJgbmRvZXMgbm90IGxvb2sgbGlrZSBhbiBBREIgTW9uaXRvciBmb2xkZXIgKG5vIGFkYl9tb25pdG9yLnBzMSwgb3IgYSBzeXN0ZW0gLyBkcml2ZSByb290IGZvbGRlcikuYHJgbmByYG5Pbmx5IHNob3J0Y3V0cyBhbmQgdGhlIFdpbmRvd3MgQXBwcyBlbnRyeSB3aWxsIGJlIHJlbW92ZWQgLSBubyBmaWxlcyB3aWxsIGJlIGRlbGV0ZWQuYHJgbmByYG5Db250aW51ZT8iDQogICAgICAgIERvbmUgICAgICAgID0gIkFEQiBNb25pdG9yIGhhcyBiZWVuIHVuaW5zdGFsbGVkIHN1Y2Nlc3NmdWxseS4iDQogICAgICAgIExlZnRvdmVyICAgID0gImByYG5gcmBuVGhlIGZvbGRlciBjb250YWlucyBvdGhlciBmaWxlcywgc28gaXQgd2FzIGtlcHQ6YHJgbiRJbnN0YWxsRGlyIg0KICAgIH0NCn0NCg0KJHllc05vID0gW1N5c3RlbS5XaW5kb3dzLkZvcm1zLk1lc3NhZ2VCb3hCdXR0b25zXTo6WWVzTm8NCiRxSWNvbiA9IFtTeXN0ZW0uV2luZG93cy5Gb3Jtcy5NZXNzYWdlQm94SWNvbl06OlF1ZXN0aW9uDQppZiAoJGFwcERpck9rKSB7DQogICAgJGFucyA9IFtTeXN0ZW0uV2luZG93cy5Gb3Jtcy5NZXNzYWdlQm94XTo6U2hvdygkVC5Db25maXJtLCAkVC5UaXRsZSwgJHllc05vLCAkcUljb24pDQp9IGVsc2Ugew0KICAgICRhbnMgPSBbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveF06OlNob3coJFQuTm90QXBwRGlyLCAkVC5UaXRsZSwgJHllc05vLCBbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveEljb25dOjpXYXJuaW5nKQ0KfQ0KaWYgKCRhbnMgLW5lIFtTeXN0ZW0uV2luZG93cy5Gb3Jtcy5EaWFsb2dSZXN1bHRdOjpZZXMpIHsgZXhpdCAwIH0NCg0KJHJlbW92ZUFsbCA9ICRmYWxzZQ0KaWYgKCRhcHBEaXJPaykgew0KICAgICRkZWxDZmcgPSBbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveF06OlNob3coJFQuS2VlcENmZywgJFQuVGl0bGUsICR5ZXNObywgJHFJY29uKQ0KICAgICRyZW1vdmVBbGwgPSAoJGRlbENmZyAtZXEgW1N5c3RlbS5XaW5kb3dzLkZvcm1zLkRpYWxvZ1Jlc3VsdF06OlllcykNCn0NCg0KIyAxLiBTdG9wIEFEQiBNb25pdG9yIHN0YXJ0ZWQgZnJvbSBUSElTIGZvbGRlciBhbmQgYWRiIC8gc2NyY3B5IC8gZmZtcGVnIHJ1bm5pbmcgZnJvbSBpdA0KaWYgKCRhcHBEaXJPaykgew0KICAgICRwcmVmaXggPSAkSW5zdGFsbERpciArICdcJw0KICAgIHRyeSB7DQogICAgICAgICRwcm9jcyA9IEdldC1DaW1JbnN0YW5jZSBXaW4zMl9Qcm9jZXNzIC1GaWx0ZXIgIk5hbWUgPSAncG93ZXJzaGVsbC5leGUnIE9SIE5hbWUgPSAncHdzaC5leGUnIiAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQ0KICAgICAgICBmb3JlYWNoICgkcCBpbiAkcHJvY3MpIHsNCiAgICAgICAgICAgIGlmICgkcC5Qcm9jZXNzSWQgLW5lICRQSUQgLWFuZCAkcC5Db21tYW5kTGluZSAtYW5kICRwLkNvbW1hbmRMaW5lIC1tYXRjaCAnYWRiX21vbml0b3IuKlwucHMxJyAtYW5kDQogICAgICAgICAgICAgICAgJHAuQ29tbWFuZExpbmUuSW5kZXhPZigkSW5zdGFsbERpciwgW1N5c3RlbS5TdHJpbmdDb21wYXJpc29uXTo6T3JkaW5hbElnbm9yZUNhc2UpIC1nZSAwKSB7DQogICAgICAgICAgICAgICAgdHJ5IHsgU3RvcC1Qcm9jZXNzIC1JZCAkcC5Qcm9jZXNzSWQgLUZvcmNlIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlIH0gY2F0Y2gge30NCiAgICAgICAgICAgIH0NCiAgICAgICAgfQ0KICAgICAgICAkdG9vbFByb2NzID0gR2V0LUNpbUluc3RhbmNlIFdpbjMyX1Byb2Nlc3MgLUZpbHRlciAiTmFtZSA9ICdhZGIuZXhlJyBPUiBOYW1lID0gJ3NjcmNweS5leGUnIE9SIE5hbWUgPSAnZmZtcGVnLmV4ZScgT1IgTmFtZSA9ICdmZnByb2JlLmV4ZScgT1IgTmFtZSA9ICdnbmlyZWh0ZXQuZXhlJyBPUiBOYW1lID0gJ2FhcHQyLmV4ZSciIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlDQogICAgICAgIGZvcmVhY2ggKCRhcCBpbiAkdG9vbFByb2NzKSB7DQogICAgICAgICAgICBpZiAoJGFwLkV4ZWN1dGFibGVQYXRoIC1hbmQgJGFwLkV4ZWN1dGFibGVQYXRoLlN0YXJ0c1dpdGgoJHByZWZpeCwgW1N5c3RlbS5TdHJpbmdDb21wYXJpc29uXTo6T3JkaW5hbElnbm9yZUNhc2UpKSB7DQogICAgICAgICAgICAgICAgdHJ5IHsgU3RvcC1Qcm9jZXNzIC1JZCAkYXAuUHJvY2Vzc0lkIC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSB9IGNhdGNoIHt9DQogICAgICAgICAgICB9DQogICAgICAgIH0NCiAgICB9IGNhdGNoIHt9DQogICAgU3RhcnQtU2xlZXAgLU1pbGxpc2Vjb25kcyA2MDANCn0NCg0KIyAyLiBSZW1vdmUgc2hvcnRjdXRzDQpmb3JlYWNoICgkc2MgaW4gQCgNCiAgICAoSm9pbi1QYXRoIChbRW52aXJvbm1lbnRdOjpHZXRGb2xkZXJQYXRoKCJEZXNrdG9wIikpICJBREIgTW9uaXRvci5sbmsiKSwNCiAgICAoSm9pbi1QYXRoIChbRW52aXJvbm1lbnRdOjpHZXRGb2xkZXJQYXRoKCJTdGFydHVwIikpICJBREIgTW9uaXRvci5sbmsiKQ0KKSkgew0KICAgIGlmIChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRzYykgeyBSZW1vdmUtSXRlbSAtTGl0ZXJhbFBhdGggJHNjIC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSB9DQp9DQokc3RhcnRNZW51RGlyID0gSm9pbi1QYXRoIChbRW52aXJvbm1lbnRdOjpHZXRGb2xkZXJQYXRoKCJQcm9ncmFtcyIpKSAiQURCIE1vbml0b3IiDQppZiAoVGVzdC1QYXRoIC1MaXRlcmFsUGF0aCAkc3RhcnRNZW51RGlyKSB7DQogICAgUmVtb3ZlLUl0ZW0gLUxpdGVyYWxQYXRoICRzdGFydE1lbnVEaXIgLVJlY3Vyc2UgLUZvcmNlIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlDQp9DQoNCiMgMy4gUmVtb3ZlIEhLQ1UgVW5pbnN0YWxsIHJlZ2lzdHJ5IGVudHJ5IGFuZCB0aGUgdG9hc3Qgbm90aWZpY2F0aW9uIGFwcCBpZA0KaWYgKFRlc3QtUGF0aCAtTGl0ZXJhbFBhdGggJHJlZ1BhdGgpIHsNCiAgICBSZW1vdmUtSXRlbSAtTGl0ZXJhbFBhdGggJHJlZ1BhdGggLVJlY3Vyc2UgLUZvcmNlIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlDQp9DQokdG9hc3RLZXkgPSAiSEtDVTpcU29mdHdhcmVcQ2xhc3Nlc1xBcHBVc2VyTW9kZWxJZFxBREJNb25pdG9yLlRyYXkiDQppZiAoVGVzdC1QYXRoIC1MaXRlcmFsUGF0aCAkdG9hc3RLZXkpIHsNCiAgICBSZW1vdmUtSXRlbSAtTGl0ZXJhbFBhdGggJHRvYXN0S2V5IC1SZWN1cnNlIC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQ0KfQ0KDQojIDNiLiBGYWxsYmFjayBkYXRhIGZvbGRlciAodXNlZCB3aGVuIHRoZSBwcm9ncmFtIGZvbGRlciB3YXMgcmVhZC1vbmx5KTogZGVidWcgbG9nIGFuZCBVQUQgbGlzdCBvbmx5DQokZGF0YURpciA9IEpvaW4tUGF0aCAkZW52OkxPQ0FMQVBQREFUQSAiQURCTW9uaXRvcl9kYXRhIg0KZm9yZWFjaCAoJGRmIGluIEAoInVhZF9saXN0cy5qc29uIiwgImFkYl9tb25pdG9yX2RlYnVnLmxvZyIsICJhZGJfbW9uaXRvcl9kZWJ1Zy5sb2cuMSIpKSB7DQogICAgJGRwID0gSm9pbi1QYXRoICRkYXRhRGlyICRkZg0KICAgIGlmIChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRkcCkgeyBSZW1vdmUtSXRlbSAtTGl0ZXJhbFBhdGggJGRwIC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSB9DQp9DQppZiAoKFRlc3QtUGF0aCAtTGl0ZXJhbFBhdGggJGRhdGFEaXIpIC1hbmQgQChHZXQtQ2hpbGRJdGVtIC1MaXRlcmFsUGF0aCAkZGF0YURpciAtRm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUpLkNvdW50IC1lcSAwKSB7DQogICAgUmVtb3ZlLUl0ZW0gLUxpdGVyYWxQYXRoICRkYXRhRGlyIC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZQ0KfQ0KDQojIDQuIFJlbW92ZSBPTkxZIGZpbGVzIHRoYXQgYmVsb25nIHRvIEFEQiBNb25pdG9yIChubyBibGluZCAicm1kaXIgL3MiIG9mIHRoZSB3aG9sZSBmb2xkZXIpDQokZGVsYXllZENtZCA9ICRudWxsDQokbGVmdG92ZXIgPSAkZmFsc2UNCmlmICgkYXBwRGlyT2spIHsNCiAgICAkaXRlbXMgPSBAKCJhZGJfbW9uaXRvci5wczEiLCAiaWNvbnMiLCAidG9vbHMiLCAicGxhdGZvcm0tdG9vbHMiLCAiSU5TVFJVS0NKQS50eHQiLCAiUkVBRE1FX0VOLnR4dCIsICJDSEFOR0VMT0cubWQiLCAiU3RhcnRfQURCX01vbml0b3IuYmF0IiwNCiAgICAgICAgICAgICAgICJ1YWRfbGlzdHMuanNvbiIsICJhZGJfbW9uaXRvcl9kZWJ1Zy5sb2ciLCAiYWRiX21vbml0b3JfZGVidWcubG9nLjEiKQ0KICAgIGlmICgkcmVtb3ZlQWxsKSB7DQogICAgICAgICRpdGVtcyArPSBAKCJhZGJfbW9uaXRvcl9jb25maWcudHh0IiwgImFkYl9wYXRoLnR4dCIsICJzY3JjcHlfcGF0aC50eHQiLCAiZmZtcGVnX3BhdGgudHh0IiwNCiAgICAgICAgICAgICAgICAgICAgImduaXJlaHRldF9wYXRoLnR4dCIsICJhYXB0Ml9wYXRoLnR4dCIsICJidW5kbGV0b29sX3BhdGgudHh0IikNCiAgICB9DQogICAgZm9yZWFjaCAoJGl0ZW0gaW4gJGl0ZW1zKSB7DQogICAgICAgICRwID0gSm9pbi1QYXRoICRJbnN0YWxsRGlyICRpdGVtDQogICAgICAgIGlmIChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRwKSB7IFJlbW92ZS1JdGVtIC1MaXRlcmFsUGF0aCAkcCAtUmVjdXJzZSAtRm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUgfQ0KICAgIH0NCiAgICAkc2VsZlVuaW5zdCA9IEpvaW4tUGF0aCAkSW5zdGFsbERpciAiVW5pbnN0YWxsX0FEQl9Nb25pdG9yLmJhdCINCiAgICAkb3RoZXJzID0gQChHZXQtQ2hpbGRJdGVtIC1MaXRlcmFsUGF0aCAkSW5zdGFsbERpciAtRm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUgfCBXaGVyZS1PYmplY3QgeyAkXy5OYW1lIC1uZSAiVW5pbnN0YWxsX0FEQl9Nb25pdG9yLmJhdCIgfSkNCiAgICBpZiAoJG90aGVycy5Db3VudCAtZ3QgMCAtYW5kICRyZW1vdmVBbGwpIHsgJGxlZnRvdmVyID0gJHRydWUgfQ0KICAgIGlmIChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRzZWxmVW5pbnN0KSB7DQogICAgICAgICMgInJkIiBXSVRIT1VUIC9zIHJlbW92ZXMgdGhlIGZvbGRlciBvbmx5IGlmIGl0IGlzIGVtcHR5IGFmdGVyIGRlbGV0aW5nIHRoaXMgLmJhdA0KICAgICAgICAkZGVsYXllZENtZCA9ICIvZCAvcyAvYyBgInBpbmcgLW4gMyAxMjcuMC4wLjEgPm51bCAmIGRlbCAvZiAvcSBgIiRzZWxmVW5pbnN0YCIgJiByZCBgIiRJbnN0YWxsRGlyYCIgMj5udWxgIiINCiAgICB9IGVsc2VpZiAoJG90aGVycy5Db3VudCAtZXEgMCkgew0KICAgICAgICB0cnkgeyBbU3lzdGVtLklPLkRpcmVjdG9yeV06OkRlbGV0ZSgkSW5zdGFsbERpciwgJGZhbHNlKSB9IGNhdGNoIHt9DQogICAgfQ0KfQ0KDQokZG9uZVRleHQgPSAkVC5Eb25lDQppZiAoJGxlZnRvdmVyKSB7ICRkb25lVGV4dCArPSAkVC5MZWZ0b3ZlciB9DQpbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveF06OlNob3coJGRvbmVUZXh0LCAkVC5UaXRsZSwgW1N5c3RlbS5XaW5kb3dzLkZvcm1zLk1lc3NhZ2VCb3hCdXR0b25zXTo6T0ssIFtTeXN0ZW0uV2luZG93cy5Gb3Jtcy5NZXNzYWdlQm94SWNvbl06OkluZm9ybWF0aW9uKSB8IE91dC1OdWxsDQoNCiMgU2NoZWR1bGUgZGVsYXllZCBzZWxmLXJlbW92YWwgQUZURVIgdGhlIE1lc3NhZ2VCb3ggY2xvc2VzIHNvIG5vIGhhbmRsZSBsb2NrcyAkSW5zdGFsbERpcg0KaWYgKCRkZWxheWVkQ21kKSB7DQogICAgU3RhcnQtUHJvY2VzcyAiY21kLmV4ZSIgLVdvcmtpbmdEaXJlY3RvcnkgJGVudjpURU1QIC1Bcmd1bWVudExpc3QgJGRlbGF5ZWRDbWQgLVdpbmRvd1N0eWxlIEhpZGRlbg0KfQ0K"
$ShortcutIcoBase64   = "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"
$ReadmeToolsBase64   = "77u/PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0NCiAgQURCIE1PTklUT1IgdjIuNy4wIOKAlCBGT0xERVIgTkFSWsSYRFpJIC8gVE9PTFMgRk9MREVSICh0b29sc1wpDQo9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQ0KDQpbUExdIEphayBkemlhxYJhIGZvbGRlciB0b29sc1w/DQotLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLQ0KQURCIE1vbml0b3IgYXV0b21hdHljem5pZSB3eWtyeXdhIG5hcnrEmWR6aWEgdW1pZXN6Y3pvbmUgdHV0YWoNCihwcmlvcnl0ZXRvd28gcHJ6ZWQgc3lzdGVtb3d5bSBQQVRILCBkemnEmWtpIGN6ZW11IGR6aWHFgmEgdyAxMDAlDQpzYW1vZHppZWxuaWUgcsOzd25pZcW8IHogcGVuZHJpdmUnYSB3IHRyeWJpZSBQb3J0YWJsZSk6DQoNCiAgdG9vbHNcYWRiXCAgICAgIC0+IEpFRFlOQSwgbmFqbm93c3phIGtvcGlhIGFkYi5leGUgKCsgQWRiV2luQXBpLmRsbCwNCiAgICAgICAgICAgICAgICAgICAgIEFkYldpblVzYkFwaS5kbGwsIG9wY2pvbmFsbmllIGxpYndpbnB0aHJlYWQtMS5kbGwgb3JheiBmYXN0Ym9vdC5leGUNCiAgICAgICAgICAgICAgICAgICAgIGkgbWtlMmZzL21ha2VfZjJmcywgamXFm2xpIHBvY2hvZHrEhSB6IFBsYXRmb3JtLVRvb2xzKS4NCiAgICAgICAgICAgICAgICAgICAgIEluc3RhbGF0b3IgcG9yw7N3bnVqZSB3ZXJzamUgKGFkYiB2ZXJzaW9uKSBtacSZZHp5DQogICAgICAgICAgICAgICAgICAgICB3c2themFueW0vcG9icmFueW0gYWRiLmV4ZSBhIGFkYi5leGUgeiBwYWN6a2kgc2NyY3B5DQogICAgICAgICAgICAgICAgICAgICBpIGtvcGl1amUgdHV0YWogd3nFgsSFY3puaWUgbmFqbm93c3rEhSB3ZXJzasSZLg0KICB0b29sc1xzY3JjcHlcICAgLT4gc2NyY3B5LmV4ZSArIHNjcmNweS1zZXJ2ZXIgKyB3c3p5c3RraWUgYmlibGlvdGVraSBETEwNCiAgICAgICAgICAgICAgICAgICAgIHogZm9sZGVydSBzY3JjcHkgKFNETDIvU0RMMywgYXZjb2RlYy9hdmZvcm1hdC9hdnV0aWwsDQogICAgICAgICAgICAgICAgICAgICBzd3Jlc2FtcGxlL3N3c2NhbGUsIGxpYnVzYiBpdGQuKSB6IHd5asSFdGtpZW0gQWRiV2luKi5kbGwNCiAgICAgICAgICAgICAgICAgICAgIChCRVogZHVwbGlrYXR1IGFkYi5leGUhKSBvcmF6IHNjcmNweV9ydW4uYmF0IGRvDQogICAgICAgICAgICAgICAgICAgICByxJljem5lZ28gdXJ1Y2hhbWlhbmlhIHNjcmNweSB6ZSB3c3DDs2xueW0gdG9vbHNcYWRiXGFkYi5leGUuDQogIHRvb2xzXGZmbXBlZ1wgICAtPiBmZm1wZWcuZXhlICgrIG9wY2pvbmFsbmllIGZmcHJvYmUuZXhlIG9yYXogRExMLA0KICAgICAgICAgICAgICAgICAgICAgamXFm2xpIHXFvHl3YXN6IHdlcnNqaSBzaGFyZWQpLg0KDQpOYXJ6xJlkemlhIG9wY2pvbmFsbmUgKHYyLjcpIC0gaW5zdGFsYXRvciBpY2ggbmllIHBvYmllcmE7IHdza2HFvCBqZSB3DQppbnN0YWxhdG9yemUgKHNrb3BpdWplIGplIHR1dGFqKSBhbGJvIHdyenXEhyByxJljem5pZToNCiAgdG9vbHNcZ25pcmVodGV0XCAgLT4gZ25pcmVodGV0LmV4ZSArIGduaXJlaHRldC5hcGsgKHdlcnNqYSBSdXN0LCB3aW42NCkNCiAgICAgICAgICAgICAgICAgICAgICAgeiBnaXRodWIuY29tL0dlbnltb2JpbGUvZ25pcmVodGV0L3JlbGVhc2VzDQogICAgICAgICAgICAgICAgICAgICAgIChwbGlrIGduaXJlaHRldC1ydXN0LXdpbjY0LXYqLnppcCkgLSBpbnRlcm5ldCB6IFBDDQogICAgICAgICAgICAgICAgICAgICAgIGRvIHRlbGVmb251IHByemV6IFVTQiAocmV2ZXJzZSB0ZXRoZXJpbmcpLg0KICB0b29sc1xhYXB0MlwgICAgICAtPiBhYXB0Mi5leGUgKEFuZHJvaWQgU0RLIGJ1aWxkLXRvb2xzIGFsYm8gcGxpaw0KICAgICAgICAgICAgICAgICAgICAgICBhYXB0Mi08d2Vyc2phPi13aW5kb3dzLmphciB6IG1hdmVuLmdvb2dsZS5jb20sDQogICAgICAgICAgICAgICAgICAgICAgIHJvenBha293YW55IGphayBaSVApIC0gb2tubw0KICAgICAgICAgICAgICAgICAgICAgICB6IGluZm9ybWFjamFtaSBvIEFQSyBwcnplZCBpbnN0YWxhY2rEhSAobmF6d2EsDQogICAgICAgICAgICAgICAgICAgICAgIHdlcnNqYSwgbWluLiBTREssIHVwcmF3bmllbmlhLCBpa29uYSkuIFd5a3J5d2FueQ0KICAgICAgICAgICAgICAgICAgICAgICB0ZcW8IGF1dG9tYXR5Y3puaWUgeiAlTE9DQUxBUFBEQVRBJVxBbmRyb2lkXFNkay4NCiAgdG9vbHNcYnVuZGxldG9vbFwgLT4gYnVuZGxldG9vbC1hbGwtKi5qYXIgKGdpdGh1Yi5jb20vZ29vZ2xlL2J1bmRsZXRvb2wpDQogICAgICAgICAgICAgICAgICAgICAgIGRvIGluc3RhbGFjamkgcGxpa8OzdyAuYWFiLiBXeW1hZ2EgSmF2eSAxMSsNCiAgICAgICAgICAgICAgICAgICAgICAgKHRvb2xzXGpyZVxiaW5camF2YS5leGUsIEpBVkFfSE9NRSBsdWIgUEFUSCksDQogICAgICAgICAgICAgICAgICAgICAgIG5wLiBFY2xpcHNlIFRlbXVyaW4geiBhZG9wdGl1bS5uZXQuDQoNCkxpc3RhIFVuaXZlcnNhbCBBbmRyb2lkIERlYmxvYXRlciAob3BpcyBpIG9jZW5hIHJ5enlrYSBwYWtpZXTDs3cgdw0KTWVuZWTFvGVyemUgYXBsaWthY2ppKSBqZXN0IHBvYmllcmFuYSBuYSDFvMSFZGFuaWUgeiByZXBvenl0b3JpdW0NClVuaXZlcnNhbC1EZWJsb2F0ZXItQWxsaWFuY2UgKGxpY2VuY2phIEdQTC0zLjApIGkgemFwaXN5d2FuYSBqYWtvDQp1YWRfbGlzdHMuanNvbiBvYm9rIHByb2dyYW11IC0gbmllIGplc3QgZG/FgsSFY3pvbmEgZG8gcGFjemtpLg0KDQpEbGFjemVnbyBqZWRubyBhZGIuZXhlIGkgb3NvYm5lIHBvZGZvbGRlcnk/DQoqIEplZG5vIGFkYi5leGUgZWxpbWludWplIGLFgsSZZHkgImFkYiBzZXJ2ZXIgdmVyc2lvbiBkb2Vzbid0IG1hdGNoIg0KICBpIHpyeXdhbmllIHBvxYLEhWN6ZcWEIEFEQiBXaS1GaSAvIGxvZ2NhdCBwcnp5IHVydWNoYW1pYW5pdSBzY3JjcHkuDQoqIE9zb2JuZSBwb2Rmb2xkZXJ5IHNjcmNweVwgaSBmZm1wZWdcIHphcG9iaWVnYWrEhSBrb25mbGlrdG9tIHdlcnNqaQ0KICBiaWJsaW90ZWsgRExMIChhdmNvZGVjL2F2Zm9ybWF0L2F2dXRpbCkuDQoqIEFEQiBNb25pdG9yIGF1dG9tYXR5Y3puaWUgcHJ6ZWthenVqZSB6bWllbm7EhSBBREIgZG8gc2NyY3B5IG9yYXoNCiAgZG9kYWplIHdzenlzdGtpZSBwb2Rmb2xkZXJ5IHRvb2xzXCBkbyBQQVRIIHcga29uc29saSBBREIgKENNRCkuDQoNCg0KW0VOXSBIb3cgZG9lcyB0aGUgdG9vbHNcIGZvbGRlciB3b3JrPw0KLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0NCkFEQiBNb25pdG9yIGF1dG9tYXRpY2FsbHkgZGV0ZWN0cyB0b29scyBwbGFjZWQgaGVyZSAod2l0aCBoaWdoZXINCnByaW9yaXR5IHRoYW4gdGhlIHN5c3RlbSBQQVRILCBtYWtpbmcgYm90aCBzdGFuZGFyZCBhbmQgUG9ydGFibGUgVVNCDQpzZXR1cHMgY29tcGxldGVseSBzZWxmLWNvbnRhaW5lZCk6DQoNCiAgdG9vbHNcYWRiXCAgICAgIC0+IFNJTkdMRSBuZXdlc3QgYWRiLmV4ZSAoKyBBZGJXaW5BcGkuZGxsLA0KICAgICAgICAgICAgICAgICAgICAgQWRiV2luVXNiQXBpLmRsbCwgb3B0aW9uYWwgbGlid2lucHRocmVhZC0xLmRsbCBwbHVzIGZhc3Rib290LmV4ZQ0KICAgICAgICAgICAgICAgICAgICAgYW5kIG1rZTJmcy9tYWtlX2YyZnMgd2hlbiBpbnN0YWxsZWQgZnJvbSBQbGF0Zm9ybS1Ub29scykuDQogICAgICAgICAgICAgICAgICAgICBUaGUgaW5zdGFsbGVyIGNvbXBhcmVzIHZlcnNpb25zIChhZGIgdmVyc2lvbikgYmV0d2Vlbg0KICAgICAgICAgICAgICAgICAgICAgc2VsZWN0ZWQvZG93bmxvYWRlZCBhZGIuZXhlIGFuZCBzY3JjcHkncyBidW5kbGVkIGFkYi5leGUNCiAgICAgICAgICAgICAgICAgICAgIGFuZCBrZWVwcyBvbmx5IHRoZSBuZXdlc3QgdmVyc2lvbiBoZXJlLg0KICB0b29sc1xzY3JjcHlcICAgLT4gc2NyY3B5LmV4ZSArIHNjcmNweS1zZXJ2ZXIgKyBldmVyeSBETEwgZnJvbSB0aGUgc2NyY3B5DQogICAgICAgICAgICAgICAgICAgICBmb2xkZXIgKFNETDIvU0RMMywgYXZjb2RlYy9hdmZvcm1hdC9hdnV0aWwsIHN3cmVzYW1wbGUvDQogICAgICAgICAgICAgICAgICAgICBzd3NjYWxlLCBsaWJ1c2IsIGV0Yy4pIGV4Y2VwdCBBZGJXaW4qLmRsbA0KICAgICAgICAgICAgICAgICAgICAgKE5PIGR1cGxpY2F0ZSBhZGIuZXhlISkgcGx1cyBzY3JjcHlfcnVuLmJhdCBmb3IgbWFudWFsDQogICAgICAgICAgICAgICAgICAgICBsYXVuY2hlcyB1c2luZyB0aGUgc2hhcmVkIHRvb2xzXGFkYlxhZGIuZXhlLg0KICB0b29sc1xmZm1wZWdcICAgLT4gZmZtcGVnLmV4ZSAoKyBvcHRpb25hbCBmZnByb2JlLmV4ZSBhbmQgRExMcw0KICAgICAgICAgICAgICAgICAgICAgaWYgdXNpbmcgYSBzaGFyZWQgRkZtcGVnIGJ1aWxkKS4NCg0KT3B0aW9uYWwgdG9vbHMgKHYyLjcpIC0gdGhlIGluc3RhbGxlciBkb2VzIG5vdCBkb3dubG9hZCB0aGVtOyBwaWNrIHRoZW0gaW4NCnRoZSBpbnN0YWxsZXIgKGl0IGNvcGllcyB0aGVtIGhlcmUpIG9yIGFkZCB0aGVtIG1hbnVhbGx5Og0KICB0b29sc1xnbmlyZWh0ZXRcICAtPiBnbmlyZWh0ZXQuZXhlICsgZ25pcmVodGV0LmFwayAoUnVzdCBidWlsZCwgd2luNjQpDQogICAgICAgICAgICAgICAgICAgICAgIGZyb20gZ2l0aHViLmNvbS9HZW55bW9iaWxlL2duaXJlaHRldC9yZWxlYXNlcw0KICAgICAgICAgICAgICAgICAgICAgICAoZ25pcmVodGV0LXJ1c3Qtd2luNjQtdiouemlwKSAtIFBDIGludGVybmV0DQogICAgICAgICAgICAgICAgICAgICAgIHRvIHRoZSBwaG9uZSBvdmVyIFVTQiAocmV2ZXJzZSB0ZXRoZXJpbmcpLg0KICB0b29sc1xhYXB0MlwgICAgICAtPiBhYXB0Mi5leGUgKEFuZHJvaWQgU0RLIGJ1aWxkLXRvb2xzLCBvciB0aGUNCiAgICAgICAgICAgICAgICAgICAgICAgYWFwdDItPHZlcnNpb24+LXdpbmRvd3MuamFyIGZyb20gbWF2ZW4uZ29vZ2xlLmNvbSwNCiAgICAgICAgICAgICAgICAgICAgICAgZXh0cmFjdGVkIGxpa2UgYSBaSVApIC0gQVBLIGluZm8NCiAgICAgICAgICAgICAgICAgICAgICAgZGlhbG9nIGJlZm9yZSBpbnN0YWxsaW5nIChuYW1lLCB2ZXJzaW9uLCBtaW4gU0RLLA0KICAgICAgICAgICAgICAgICAgICAgICBwZXJtaXNzaW9ucywgaWNvbikuIEFsc28gYXV0by1kZXRlY3RlZCBmcm9tDQogICAgICAgICAgICAgICAgICAgICAgICVMT0NBTEFQUERBVEElXEFuZHJvaWRcU2RrLg0KICB0b29sc1xidW5kbGV0b29sXCAtPiBidW5kbGV0b29sLWFsbC0qLmphciAoZ2l0aHViLmNvbS9nb29nbGUvYnVuZGxldG9vbCkNCiAgICAgICAgICAgICAgICAgICAgICAgdG8gaW5zdGFsbCAuYWFiIGZpbGVzLiBOZWVkcyBKYXZhIDExKw0KICAgICAgICAgICAgICAgICAgICAgICAodG9vbHNcanJlXGJpblxqYXZhLmV4ZSwgSkFWQV9IT01FIG9yIFBBVEgpLA0KICAgICAgICAgICAgICAgICAgICAgICBlLmcuIEVjbGlwc2UgVGVtdXJpbiBmcm9tIGFkb3B0aXVtLm5ldC4NCg0KVGhlIFVuaXZlcnNhbCBBbmRyb2lkIERlYmxvYXRlciBsaXN0IChwYWNrYWdlIGRlc2NyaXB0aW9ucyBhbmQgcmlzaw0KcmF0aW5ncyBpbiB0aGUgQXBwIE1hbmFnZXIpIGlzIGRvd25sb2FkZWQgb24gZGVtYW5kIGZyb20gdGhlDQpVbml2ZXJzYWwtRGVibG9hdGVyLUFsbGlhbmNlIHJlcG9zaXRvcnkgKEdQTC0zLjAgbGljZW5jZSkgYW5kIHNhdmVkIGFzDQp1YWRfbGlzdHMuanNvbiBuZXh0IHRvIHRoZSBwcm9ncmFtIC0gaXQgaXMgbm90IGJ1bmRsZWQuDQoNCldoeSBhIHNpbmdsZSBhZGIuZXhlIGFuZCBzZXBhcmF0ZSBzdWJmb2xkZXJzPw0KKiBBIHNpbmdsZSBhZGIuZXhlIGVsaW1pbmF0ZXMgImFkYiBzZXJ2ZXIgdmVyc2lvbiBkb2Vzbid0IG1hdGNoIiBlcnJvcnMNCiAgYW5kIHByZXZlbnRzIEFEQiBXaS1GaSAvIGxvZ2NhdCBkcm9wcyB3aGVuIGxhdW5jaGluZyBzY3JjcHkuDQoqIFNlcGFyYXRlIHNjcmNweVwgYW5kIGZmbXBlZ1wgc3ViZm9sZGVycyBwcmV2ZW50IERMTCB2ZXJzaW9uIGNvbmZsaWN0cw0KICAoYXZjb2RlYy9hdmZvcm1hdC9hdnV0aWwpLg0KKiBBREIgTW9uaXRvciBhdXRvbWF0aWNhbGx5IHBhc3NlcyB0aGUgQURCIGVudiB2YXJpYWJsZSB0byBzY3JjcHkgYW5kDQogIGFkZHMgYWxsIHRvb2xzXCBzdWJmb2xkZXJzIHRvIFBBVEggd2hlbiBvcGVuaW5nIHRoZSBBREIgQ29uc29sZSAoQ01EKS4NCg=="

$uiLang = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$script:Lang = if ($uiLang -eq "PL") { "PL" } else { "EN" }

$script:S = @{
    PL = @{
        Title              = "Instalator ADB Monitor v2.7.0"
        Header             = "ADB Monitor v2.7.0 — Kreator instalacji"
        SubHeader          = "Monitor ADB (USB / Wi-Fi), bateria, logcat, Menedżer aplikacji, Shizuku, Porter i tools\"
        LblLang            = "Język / Language:"
        ChkPortable        = "Tryb przenośny / Portable (np. na pendrive — bez zmian w Windows)"
        LblDirStd          = "Folder instalacji (nie wymaga uprawnień administratora):"
        LblDirPort         = "Folder wersji przenośnej (np. E:\ADB_Monitor_Portable na pendrive):"
        BtnBrowse          = "Przeglądaj..."
        BtnClear           = "Wyczyść"
        GrpTools           = "Narzędzia zewnętrzne (instalator sam wybierze wymagane pliki DLL / scrcpy-server):"
        LblAdb             = "adb.exe (wymagane — Android Platform-Tools):"
        LblScrcpy          = "scrcpy.exe (opcjonalne — podgląd ekranu + wymagane pliki):"
        LblFfmpeg          = "ffmpeg.exe (opcjonalne — konwersja wideo MP4 -> GIF / lekki MP4):"
        AdbNotFound        = "(nie wykryto — zaznacz pobieranie poniżej lub wskaż ręcznie)"
        OptNotSelected     = "(nie wskazano — opcjonalne)"
        ChkDownloadAdb     = "Pobierz oficjalne Android Platform-Tools (adb.exe) z Google (~15 MB) do tools\adb\"
        ChkCopyToTools     = "Kopiuj wskazane narzędzia (+ wymagane DLL / scrcpy-server) do folderu tools\"
        LblOptions         = "Opcje instalacji:"
        ChkStartMenu       = "Utwórz skrót w Menu Start (+ Deinstalator)"
        ChkDesktop         = "Utwórz skrót na Pulpicie"
        ChkAutostart       = "Uruchamiaj automatycznie ze startem Windows"
        ChkLaunch          = "Uruchom ADB Monitor od razu po zakończeniu"
        BtnInstallStd      = "Zainstaluj"
        BtnInstallPort     = "Utwórz Portable"
        BtnCancel          = "Anuluj"
        StatusReady        = "Gotowy do instalacji."
        StatusReadyPort    = "Tryb przenośny — skrypt, ustawienia i wybrane narzędzia (tools\) trafią do jednego folderu."
        StatusStopOld      = "Zatrzymywanie działającej kopii ADB Monitor..."
        StatusCopy         = "Kopiowanie plików skryptu, instrukcji i ikon..."
        StatusCopyTools    = "Kopiowanie wybranych narzędzi do folderu tools\ ({0})..."
        StatusDlAdb        = "Pobieranie Android Platform-Tools z Google (proszę czekać)..."
        StatusExtractAdb   = "Rozpakowywanie Android Platform-Tools do tools\adb\..."
        StatusShortcuts    = "Tworzenie skrótów i rejestracja w Windows..."
        StatusPortableDone = "Tworzenie pliku startowego Start_ADB_Monitor.bat..."
        StatusDone         = "Gotowe!"
        SelectScriptMsg    = "Nie znaleziono pliku adb_monitor.ps1 obok instalatora.`r`nWskaż pobrany plik skryptu .ps1 w następnym oknie."
        SelectScriptTit    = "Wskaż plik skryptu ADB Monitor (.ps1)"
        SelectAdbTit       = "Wskaż plik adb.exe"
        SelectScrcpyTit    = "Wskaż plik scrcpy.exe"
        SelectFfmpegTit    = "Wskaż plik ffmpeg.exe"
        SelectGnirTit      = "Wskaż plik gnirehtet.exe (wersja Rust, win64)"
        SelectAapt2Tit     = "Wskaż plik aapt2.exe (Android SDK build-tools)"
        SelectBtoolTit     = "Wskaż plik bundletool-all-*.jar"
        TipGnir            = "gnirehtet (opcjonalne) — internet z PC do telefonu przez USB. Skopiowane zostaną gnirehtet.exe i gnirehtet.apk (bez duplikatu adb.exe)."
        TipAapt2           = "aapt2 (opcjonalne) — okno z informacjami o APK przed instalacją (nazwa, wersja, uprawnienia, ikona)."
        TipBtool           = "bundletool (opcjonalne) — instalacja plików .aab. Wymaga Javy 11+."
        GnirApkWarn        = "Uwaga: obok gnirehtet.exe nie znaleziono gnirehtet.apk — skopiuj go do tools\gnirehtet\, inaczej gnirehtet nie uruchomi się."
        JavaMissingWarn    = "Uwaga: nie znaleziono Javy (java.exe). bundletool wymaga Javy 11+ — zainstaluj ją albo umieść w tools\jre\."
        DlError            = "Nie udało się pobrać Platform-Tools z Google: {0}`r`n`r`nInstalacja będzie kontynuowana — przy pierwszym uruchomieniu ADB Monitor poprosi o wskazanie adb.exe."
        ScrcpyServerWarn   = "Uwaga: obok scrcpy.exe nie znaleziono pliku 'scrcpy-server' — skopiuj go do tools\scrcpy\, inaczej scrcpy nie uruchomi się."
        SummaryToolsHdr    = "`r`n`r`nSkonfigurowane narzędzia w tools\:"
        SummaryFilesFmt    = "{0} ({1} plik/ów)"
        SummaryAdbFmt      = "{0} ({1} plik/ów, ADB v{2})"
        SummaryAdbDedup    = "  - Wybrano najnowszą wersję ADB (v{0}) spośród {1} źródeł — bez duplikatu w tools\scrcpy\"
        StatusCompareAdb   = "Porównywanie wersji adb.exe (wybór najnowszej)..."
        SuccessMsgStd      = "ADB Monitor v2.7.0 został pomyślnie zainstalowany w:`r`n{0}{1}`r`n`r`nIkona programu pojawi się w zasobniku systemowym (prawy dolny róg paska zadań)."
        SuccessMsgPort     = "Wersja przenośna (Portable) ADB Monitor v2.7.0 została utworzona w:`r`n{0}{1}`r`n`r`n• Aby uruchomić program na dowolnym komputerze Windows (niezależnie od litery dysku pendrive'a), kliknij: Start_ADB_Monitor.bat`r`n• Ustawienia oraz folder tools\ zapisują się wewnątrz tego folderu z relatywnymi ścieżkami.`r`n• System Windows nie został zmodyfikowany (brak skrótów i wpisów rejestru)."
        ErrMsg             = "Wystąpił błąd podczas instalacji:`r`n{0}"
        BadDirMsg          = "Nie można instalować bezpośrednio do tego folderu:`r`n{0}`r`n`r`nWybierz osobny (pusty) folder, np. ...\ADBMonitor."
        BusyCloseMsg       = "Instalacja jest w toku. Poczekaj na jej zakończenie."
        UninstallLabel     = "Odinstaluj ADB Monitor"
    }
    EN = @{
        Title              = "ADB Monitor v2.7.0 Setup"
        Header             = "ADB Monitor v2.7.0 — Installation Wizard"
        SubHeader          = "ADB monitor (USB / Wi-Fi), battery, logcat, App Manager, Shizuku, Porter & tools\"
        LblLang            = "Language / Język:"
        ChkPortable        = "Portable mode (e.g., USB flash drive — no Windows registry/shortcuts)"
        LblDirStd          = "Installation folder (no administrator rights required):"
        LblDirPort         = "Portable folder (e.g., E:\ADB_Monitor_Portable on a USB flash drive):"
        BtnBrowse          = "Browse..."
        BtnClear           = "Clear"
        GrpTools           = "External tools (installer automatically picks required DLLs / scrcpy-server):"
        LblAdb             = "adb.exe (required — Android Platform-Tools):"
        LblScrcpy          = "scrcpy.exe (optional — screen mirroring + required runtime files):"
        LblFfmpeg          = "ffmpeg.exe (optional — video conversion MP4 -> GIF / smaller MP4):"
        AdbNotFound        = "(not detected — check auto-download below or browse manually)"
        OptNotSelected     = "(not selected — optional)"
        ChkDownloadAdb     = "Download official Android Platform-Tools (adb.exe) from Google (~15 MB) into tools\adb\"
        ChkCopyToTools     = "Copy selected tools (+ required DLLs / scrcpy-server) into tools\ folder"
        LblOptions         = "Installation options:"
        ChkStartMenu       = "Create Start Menu shortcut (+ Uninstaller)"
        ChkDesktop         = "Create Desktop shortcut"
        ChkAutostart       = "Start automatically with Windows"
        ChkLaunch          = "Launch ADB Monitor right after completion"
        BtnInstallStd      = "Install"
        BtnInstallPort     = "Create Portable"
        BtnCancel          = "Cancel"
        StatusReady        = "Ready to install."
        StatusReadyPort    = "Portable mode — script, settings, and selected tools (tools\) stay in one folder."
        StatusStopOld      = "Stopping running ADB Monitor instance..."
        StatusCopy         = "Copying script files, manuals, and icons..."
        StatusCopyTools    = "Copying selected tools into tools\ folder ({0})..."
        StatusDlAdb        = "Downloading Android Platform-Tools from Google (please wait)..."
        StatusExtractAdb   = "Extracting Android Platform-Tools into tools\adb\..."
        StatusShortcuts    = "Creating shortcuts and registering app..."
        StatusPortableDone = "Creating Start_ADB_Monitor.bat launcher..."
        StatusDone         = "Done!"
        SelectScriptMsg    = "Could not find adb_monitor.ps1 or adb_monitor_v2.6.ps1 next to the installer.`r`nPlease select the downloaded .ps1 script file in the next dialog."
        SelectScriptTit    = "Select ADB Monitor script (.ps1)"
        SelectAdbTit       = "Select adb.exe"
        SelectScrcpyTit    = "Select scrcpy.exe"
        SelectFfmpegTit    = "Select ffmpeg.exe"
        SelectGnirTit      = "Select gnirehtet.exe (Rust build, win64)"
        SelectAapt2Tit     = "Select aapt2.exe (Android SDK build-tools)"
        SelectBtoolTit     = "Select bundletool-all-*.jar"
        TipGnir            = "gnirehtet (optional) — PC internet to the phone over USB. gnirehtet.exe and gnirehtet.apk are copied (no duplicate adb.exe)."
        TipAapt2           = "aapt2 (optional) — APK info dialog before installing (name, version, permissions, icon)."
        TipBtool           = "bundletool (optional) — installs .aab files. Needs Java 11+."
        GnirApkWarn        = "Note: gnirehtet.apk was not found next to gnirehtet.exe — copy it into tools\gnirehtet\ or gnirehtet will fail to start."
        JavaMissingWarn    = "Note: Java (java.exe) was not found. bundletool needs Java 11+ — install it or put it into tools\jre\."
        DlError            = "Failed to download Platform-Tools from Google: {0}`r`n`r`nInstallation will continue — ADB Monitor will prompt you to locate adb.exe on first run."
        ScrcpyServerWarn   = "Note: 'scrcpy-server' was not found next to scrcpy.exe — copy it into tools\scrcpy\ or scrcpy will fail to start."
        SummaryToolsHdr    = "`r`n`r`nConfigured tools in tools\:"
        SummaryFilesFmt    = "{0} ({1} file(s))"
        SummaryAdbFmt      = "{0} ({1} file(s), ADB v{2})"
        SummaryAdbDedup    = "  - Selected newest ADB (v{0}) from {1} sources — no duplicate in tools\scrcpy\"
        StatusCompareAdb   = "Comparing adb.exe versions (picking newest)..."
        SuccessMsgStd      = "ADB Monitor v2.7.0 has been installed successfully to:`r`n{0}{1}`r`n`r`nThe app icon will appear in the Windows system tray (bottom-right taskbar)."
        SuccessMsgPort     = "Portable ADB Monitor v2.7.0 has been created in:`r`n{0}{1}`r`n`r`n• To launch on any Windows PC (regardless of USB drive letter), double-click: Start_ADB_Monitor.bat`r`n• Settings and the tools\ folder stay inside this folder with relative paths.`r`n• No Windows shortcuts or registry entries were modified."
        ErrMsg             = "An error occurred during installation:`r`n{0}"
        BadDirMsg          = "Cannot install directly into this folder:`r`n{0}`r`n`r`nPlease choose a dedicated (empty) folder, e.g. ...\ADBMonitor."
        BusyCloseMsg       = "Installation is in progress. Please wait until it finishes."
        UninstallLabel     = "Uninstall ADB Monitor"
    }
}

function L([string]$k, [object[]]$a = @()) {
    $v = $script:S[$script:Lang][$k]
    if ($a -and $a.Count -gt 0) { return [string]::Format($v, $a) }
    return $v
}

function Detect-ExistingAdb([string]$installDir) {
    $cands = @(
        (Join-Path $InstallerDir "tools\adb\adb.exe"),
        (Join-Path $InstallerDir "tools\adb.exe"),
        (Join-Path $InstallerDir "platform-tools\adb.exe"),
        (Join-Path $InstallerDir "adb.exe"),
        (Join-Path $installDir "tools\adb\adb.exe"),
        (Join-Path $installDir "tools\adb.exe"),
        (Join-Path $installDir "platform-tools\adb.exe"),
        (Join-Path $installDir "adb.exe")
    )
    foreach ($p in $cands) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }

    $cmd = Get-Command adb -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    $sysCands = @(
        "$env:LOCALAPPDATA\Android\Sdk\platform-tools\adb.exe",
        "C:\platform-tools\adb.exe",
        "C:\adb\adb.exe",
        "${env:ProgramFiles(x86)}\Minimal ADB and Fastboot\adb.exe",
        "$env:ProgramFiles\Minimal ADB and Fastboot\adb.exe",
        "$env:USERPROFILE\Downloads\platform-tools\adb.exe",
        "$env:USERPROFILE\Desktop\platform-tools\adb.exe"
    )
    foreach ($p in $sysCands) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }
    return ""
}

function Detect-ExistingScrcpy([string]$installDir) {
    $cands = @(
        (Join-Path $InstallerDir "tools\scrcpy\scrcpy.exe"),
        (Join-Path $InstallerDir "tools\scrcpy.exe"),
        (Join-Path $InstallerDir "scrcpy.exe"),
        (Join-Path $installDir "tools\scrcpy\scrcpy.exe"),
        (Join-Path $installDir "tools\scrcpy.exe"),
        (Join-Path $installDir "scrcpy.exe")
    )
    foreach ($p in $cands) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }

    $cmd = Get-Command scrcpy -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    foreach ($p in @("C:\scrcpy\scrcpy.exe", "$env:USERPROFILE\Downloads\scrcpy\scrcpy.exe")) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return ""
}

function Detect-ExistingFfmpeg([string]$installDir) {
    $cands = @(
        (Join-Path $InstallerDir "tools\ffmpeg\ffmpeg.exe"),
        (Join-Path $InstallerDir "tools\ffmpeg.exe"),
        (Join-Path $InstallerDir "ffmpeg.exe"),
        (Join-Path $installDir "tools\ffmpeg\ffmpeg.exe"),
        (Join-Path $installDir "tools\ffmpeg.exe"),
        (Join-Path $installDir "ffmpeg.exe")
    )
    foreach ($p in $cands) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }

    $cmd = Get-Command ffmpeg -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }

    foreach ($p in @("C:\ffmpeg\bin\ffmpeg.exe", "C:\ffmpeg\ffmpeg.exe", "$env:USERPROFILE\Downloads\ffmpeg\bin\ffmpeg.exe")) {
        if (Test-Path -LiteralPath $p) { return $p }
    }
    return ""
}

# Optional tools added in v2.7: gnirehtet, aapt2, bundletool
function Detect-ExistingOptional([string]$installDir, [string]$kind) {
    $cands = @()
    foreach ($base in @($InstallerDir, $installDir)) {
        if (-not $base) { continue }
        switch ($kind) {
            "gnirehtet" { $cands += @((Join-Path $base "tools\gnirehtet\gnirehtet.exe"), (Join-Path $base "tools\gnirehtet.exe")) }
            "aapt2"     { $cands += @((Join-Path $base "tools\aapt2\aapt2.exe"), (Join-Path $base "tools\aapt2.exe")) }
            "bundletool" {
                foreach ($d in @((Join-Path $base "tools\bundletool"), (Join-Path $base "tools"))) {
                    if (Test-Path -LiteralPath $d) {
                        $cands += @(Get-ChildItem -LiteralPath $d -Filter "bundletool*.jar" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | ForEach-Object { $_.FullName })
                    }
                }
            }
        }
    }
    foreach ($p in $cands) { if ($p -and (Test-Path -LiteralPath $p)) { return $p } }

    switch ($kind) {
        "gnirehtet" {
            $cmd = Get-Command gnirehtet -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($cmd) { return $cmd.Source }
            $dl = Join-Path $env:USERPROFILE "Downloads"
            if (Test-Path -LiteralPath $dl) {
                $g = Get-ChildItem -LiteralPath $dl -Directory -Filter "gnirehtet*" -ErrorAction SilentlyContinue | ForEach-Object { Join-Path $_.FullName "gnirehtet.exe" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
                if ($g) { return $g }
            }
        }
        "aapt2" {
            foreach ($sr in @($env:ANDROID_HOME, $env:ANDROID_SDK_ROOT, (Join-Path $env:LOCALAPPDATA "Android\Sdk"))) {
                if (-not $sr) { continue }
                $bt = Join-Path $sr "build-tools"
                if (-not (Test-Path -LiteralPath $bt)) { continue }
                $newest = Get-ChildItem -LiteralPath $bt -Directory -ErrorAction SilentlyContinue | Sort-Object {
                    $parts = @((($_.Name -replace '[^0-9.].*$', '').Split('.')) | Where-Object { $_ -ne "" })
                    while ($parts.Count -lt 4) { $parts += "0" }
                    try { [version]($parts[0..3] -join '.') } catch { [version]"0.0.0.0" }
                } -Descending | ForEach-Object { Join-Path $_.FullName "aapt2.exe" } | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
                if ($newest) { return $newest }
            }
            $cmd = Get-Command aapt2 -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($cmd) { return $cmd.Source }
        }
        "bundletool" {
            $dl = Join-Path $env:USERPROFILE "Downloads"
            if (Test-Path -LiteralPath $dl) {
                $j = Get-ChildItem -LiteralPath $dl -Filter "bundletool*.jar" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
                if ($j) { return $j.FullName }
            }
        }
    }
    return ""
}

function Test-JavaAvailable([string]$installDir) {
    foreach ($p in @((Join-Path $installDir "tools\jre\bin\java.exe"), (Join-Path $installDir "tools\java\bin\java.exe"))) {
        if (Test-Path -LiteralPath $p) { return $true }
    }
    if ($env:JAVA_HOME -and (Test-Path -LiteralPath (Join-Path $env:JAVA_HOME "bin\java.exe"))) { return $true }
    if ($env:ProgramFiles -and (Test-Path -LiteralPath (Join-Path $env:ProgramFiles "Android\Android Studio\jbr\bin\java.exe"))) { return $true }
    return [bool](Get-Command java -CommandType Application -ErrorAction SilentlyContinue)
}

function Get-SuggestedPortableDir {
    try {
        $usb = Get-CimInstance Win32_LogicalDisk -Filter "DriveType = 2" -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($usb -and $usb.DeviceID) {
            return (Join-Path ($usb.DeviceID + "\") "ADB_Monitor_Portable")
        }
    } catch {}
    return (Join-Path ([Environment]::GetFolderPath("Desktop")) "ADB_Monitor_Portable")
}

function Find-SourceScript {
    foreach ($name in @("adb_monitor.ps1", "adb_monitor_v2.7.0.ps1", "adb_monitor_v2.6.1.ps1")) {
        $p = Join-Path $InstallerDir $name
        if (Test-Path -LiteralPath $p) { return $p }
    }
    $found = Get-ChildItem -LiteralPath $InstallerDir -Filter "adb_monitor*.ps1" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($found) { return $found.FullName }
    return $null
}

# Stops adb / scrcpy / ffmpeg running FROM the given folder, so their files can be overwritten
function Stop-AdbInDirectory([string]$dirPath) {
    if (-not $dirPath -or -not (Test-Path -LiteralPath $dirPath)) { return }
    $prefix = [System.IO.Path]::GetFullPath($dirPath).TrimEnd('\') + '\'
    $adbExe = Join-Path $dirPath "adb.exe"
    if (Test-Path -LiteralPath $adbExe) {
        try {
            $kp = Start-Process -FilePath $adbExe -ArgumentList "kill-server" -WindowStyle Hidden -PassThru -ErrorAction SilentlyContinue
            if ($kp) { if (-not $kp.WaitForExit(5000)) { try { $kp.Kill() } catch {} }; $kp.Dispose() }
        } catch {}
    }
    try {
        $procs = Get-CimInstance Win32_Process -Filter "Name = 'adb.exe' OR Name = 'scrcpy.exe' OR Name = 'ffmpeg.exe' OR Name = 'ffprobe.exe' OR Name = 'gnirehtet.exe' OR Name = 'aapt2.exe'" -ErrorAction SilentlyContinue
        foreach ($ap in $procs) {
            if ($ap.ExecutablePath -and $ap.ExecutablePath.StartsWith($prefix, [System.StringComparison]::OrdinalIgnoreCase)) {
                try { Stop-Process -Id $ap.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
            }
        }
    } catch {}
    Start-Sleep -Milliseconds 300
}

# Returns a safe target folder: never a drive root, a known user/system folder, or a foreign non-empty folder
function Resolve-SafeInstallDir([string]$dir) {
    try { $full = [System.IO.Path]::GetFullPath($dir).TrimEnd('\') } catch { return $null }
    if (-not $full) { return $null }
    $root = [System.IO.Path]::GetPathRoot($full)
    if (-not $root) { return $null }
    if ($full.Length -le $root.TrimEnd('\').Length) {
        # Drive root (e.g. a pendrive E:\) -> dedicated subfolder
        return (Join-Path $root "ADB_Monitor_Portable")
    }
    $protected = @(
        $env:USERPROFILE, $env:LOCALAPPDATA, $env:APPDATA, $env:SystemRoot, $env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:TEMP,
        [Environment]::GetFolderPath("Desktop"), [Environment]::GetFolderPath("MyDocuments"),
        [Environment]::GetFolderPath("Programs"), [Environment]::GetFolderPath("Startup"),
        (Join-Path $env:USERPROFILE "Downloads")
    )
    foreach ($pd in $protected) {
        if (-not $pd) { continue }
        try { $pf = [System.IO.Path]::GetFullPath($pd).TrimEnd('\') } catch { continue }
        if ($full -ieq $pf) { return (Join-Path $full "ADBMonitor") }
    }
    if (Test-Path -LiteralPath $full -PathType Leaf) { return $null }
    if (Test-Path -LiteralPath $full) {
        $hasApp = Test-Path -LiteralPath (Join-Path $full "adb_monitor.ps1")
        $anyItem = @(Get-ChildItem -LiteralPath $full -Force -ErrorAction SilentlyContinue | Select-Object -First 1).Count -gt 0
        if ($anyItem -and -not $hasApp) { return (Join-Path $full "ADBMonitor") }
    }
    return $full
}

function Get-AdbExeVersion([string]$adbExe) {
    $fallback = @{
        Valid     = $false
        Path      = $adbExe
        Display   = "?"
        Primary   = [version]"0.0.0.0"
        Build     = [long]0
        BridgeVer   = [version]"0.0.0.0"
        HasFastboot = $false
        MTime       = [DateTime]::MinValue
    }
    if (-not $adbExe -or -not (Test-Path -LiteralPath $adbExe)) { return $fallback }
    try {
        $fallback.MTime = (Get-Item -LiteralPath $adbExe).LastWriteTimeUtc
        $fallback.HasFastboot = (Test-Path -LiteralPath (Join-Path (Split-Path -Parent $adbExe) "fastboot.exe"))
    } catch {}

    $p = $null
    try {
        $psi = New-Object System.Diagnostics.ProcessStartInfo
        $psi.FileName = $adbExe
        $psi.Arguments = "version"
        $psi.WorkingDirectory = Split-Path -Parent $adbExe
        $psi.RedirectStandardOutput = $true
        $psi.RedirectStandardError = $true
        $psi.UseShellExecute = $false
        $psi.CreateNoWindow = $true
        $p = [System.Diagnostics.Process]::Start($psi)
        $outTask = $p.StandardOutput.ReadToEndAsync()
        $errTask = $p.StandardError.ReadToEndAsync()
        if (-not $p.WaitForExit(3500)) {
            try { $p.Kill() } catch {}
            return $fallback
        }
        $txt = ($outTask.Result + "`n" + $errTask.Result)
        $primary = [version]"0.0.0.0"
        $build   = [long]0
        $bridge  = [version]"0.0.0.0"
        $disp    = ""

        if ($txt -match '(?m)^\s*Version\s+(\d+(?:\.\d+)+)(?:-(\d+))?') {
            $verStr = $matches[1]
            $parts = @($verStr.Split('.'))
            while ($parts.Count -lt 4) { $parts += "0" }
            try { $primary = [version](($parts[0..3]) -join '.') } catch {}
            if ($matches[2]) {
                $bNum = [long]0
                if ([long]::TryParse($matches[2], [ref]$bNum)) { $build = $bNum }
                $disp = "$verStr-$($matches[2])"
            } else {
                $disp = $verStr
            }
        }
        if ($txt -match 'Android Debug Bridge version\s+(\d+(?:\.\d+)+)') {
            $bStr = $matches[1]
            $bParts = @($bStr.Split('.'))
            while ($bParts.Count -lt 4) { $bParts += "0" }
            try { $bridge = [version](($bParts[0..3]) -join '.') } catch {}
            if (-not $disp) { $disp = $bStr }
        }

        if ($disp) {
            return @{
                Valid     = $true
                Path      = $adbExe
                Display   = $disp
                Primary   = $primary
                Build     = $build
                BridgeVer   = $bridge
                HasFastboot = $fallback.HasFastboot
                MTime       = $fallback.MTime
            }
        }
    } catch {}
    finally {
        if ($p) { try { $p.Dispose() } catch {} }
    }
    return $fallback
}

function Select-NewestAdb([string[]]$candidates) {
    $seen = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)
    $infos = New-Object System.Collections.Generic.List[object]

    foreach ($c in $candidates) {
        if (-not $c -or -not (Test-Path -LiteralPath $c)) { continue }
        $full = [System.IO.Path]::GetFullPath($c)
        if ($seen.Add($full)) {
            $infos.Add((Get-AdbExeVersion $full))
        }
    }
    if ($infos.Count -eq 0) { return $null }
    if ($infos.Count -eq 1) {
        $one = $infos[0]
        return @{ Path = $one.Path; VersionDisplay = $one.Display; CandidateCount = 1 }
    }

    $best = $infos[0]
    for ($i = 1; $i -lt $infos.Count; $i++) {
        $cur = $infos[$i]
        $isBetter = $false
        if ($cur.Valid -and -not $best.Valid) {
            $isBetter = $true
        } elseif ($cur.Valid -eq $best.Valid) {
            $cmpP = $cur.Primary.CompareTo($best.Primary)
            if ($cmpP -gt 0) {
                $isBetter = $true
            } elseif ($cmpP -eq 0) {
                if ($cur.Build -gt $best.Build) {
                    $isBetter = $true
                } elseif ($cur.Build -eq $best.Build) {
                    $cmpB = $cur.BridgeVer.CompareTo($best.BridgeVer)
                    if ($cmpB -gt 0) {
                        $isBetter = $true
                    } elseif ($cmpB -eq 0) {
                        if ($cur.HasFastboot -and -not $best.HasFastboot) {
                            $isBetter = $true
                        } elseif (($cur.HasFastboot -eq $best.HasFastboot) -and ($cur.MTime -gt $best.MTime)) {
                            $isBetter = $true
                        }
                    }
                }
            }
        }
        if ($isBetter) { $best = $cur }
    }

    return @{ Path = $best.Path; VersionDisplay = $best.Display; CandidateCount = $infos.Count }
}

function Copy-ToolSelective([string]$kind, [string]$srcExe, [string]$dstFolder) {
    if (-not $srcExe -or -not (Test-Path -LiteralPath $srcExe)) { return @{ ExePath = ""; Count = 0; Warn = "" } }
    $srcDir = Split-Path -Parent $srcExe
    if (-not (Test-Path -LiteralPath $dstFolder)) { New-Item -ItemType Directory -Path $dstFolder -Force | Out-Null }

    $patterns = switch ($kind) {
        "adb" {
            @(
                "adb.exe", "AdbWinApi.dll", "AdbWinUsbApi.dll", "libwinpthread-1.dll",
                "fastboot.exe", "mke2fs.exe", "mke2fs.conf", "make_f2fs.exe", "make_f2fs_casefold.exe"
            )
        }
        "scrcpy" {
            @(
                # scrcpy builds change their DLL set between releases (SDL2 -> SDL3, extra codecs):
                # take every DLL next to scrcpy.exe except adb's own AdbWin*.dll (handled by tools\adb\)
                "scrcpy.exe", "scrcpy-server", "*.dll"
            )
        }
        "ffmpeg" {
            @(
                "ffmpeg.exe", "ffprobe.exe",
                "avcodec-*.dll", "avdevice-*.dll", "avfilter-*.dll", "avformat-*.dll", "avutil-*.dll",
                "swresample-*.dll", "swscale-*.dll", "postproc-*.dll",
                "libwinpthread*.dll", "libgcc_s_*.dll", "libstdc++-*.dll",
                "zlib*.dll", "SDL2*.dll", "libx264*.dll", "libx265*.dll"
            )
        }
        "gnirehtet" { @("gnirehtet.exe", "gnirehtet.apk", "*.dll") }
        "aapt2"     { @("aapt2.exe", "libwinpthread-1.dll") }
        default { @((Split-Path -Leaf $srcExe)) }
    }

    $copiedSet = New-Object 'System.Collections.Generic.HashSet[string]' ([System.StringComparer]::OrdinalIgnoreCase)

    # Always include the exact picked executable
    $leafExe = Split-Path -Leaf $srcExe
    $dstExe  = Join-Path $dstFolder $leafExe
    if ([System.IO.Path]::GetFullPath($srcExe) -ne [System.IO.Path]::GetFullPath($dstExe)) {
        Copy-Item -LiteralPath $srcExe -Destination $dstExe -Force
    }
    [void]$copiedSet.Add($leafExe)

    foreach ($pat in $patterns) {
        $matchesFiles = @(Get-ChildItem -LiteralPath $srcDir -Filter $pat -File -ErrorAction SilentlyContinue)
        foreach ($mf in $matchesFiles) {
            if (($kind -eq "scrcpy" -or $kind -eq "gnirehtet") -and $mf.Name -like "AdbWin*") { continue }
            if ($copiedSet.Add($mf.Name)) {
                $dst = Join-Path $dstFolder $mf.Name
                if ([System.IO.Path]::GetFullPath($mf.FullName) -ne [System.IO.Path]::GetFullPath($dst)) {
                    Copy-Item -LiteralPath $mf.FullName -Destination $dst -Force -ErrorAction SilentlyContinue
                }
            }
        }
    }

    $warn = ""
    if ($kind -eq "scrcpy" -and -not (Test-Path -LiteralPath (Join-Path $dstFolder "scrcpy-server"))) {
        $warn = L "ScrcpyServerWarn"
    }
    if ($kind -eq "gnirehtet" -and -not (Test-Path -LiteralPath (Join-Path $dstFolder "gnirehtet.apk"))) {
        $warn = L "GnirApkWarn"
    }

    return @{ ExePath = $dstExe; Count = $copiedSet.Count; Warn = $warn }
}

function Save-ToolPathFile([string]$installDir, [string]$cfgName, [string]$exeFullPath) {
    if (-not $exeFullPath) { return }
    $fullInst = [System.IO.Path]::GetFullPath($installDir).TrimEnd('\') + '\'
    $fullExe  = [System.IO.Path]::GetFullPath($exeFullPath)
    $valToWrite = if ($fullExe.StartsWith($fullInst, [System.StringComparison]::OrdinalIgnoreCase)) {
        $fullExe.Substring($fullInst.Length)
    } else {
        $fullExe
    }
    Set-Content -LiteralPath (Join-Path $installDir $cfgName) -Value $valToWrite -Force -Encoding UTF8
}

# --- Build WinForms GUI ---
$form = New-Object System.Windows.Forms.Form
$form.Size = New-Object System.Drawing.Size(620, 721)
try {
    # Small screens (e.g. 1366x768 with a taskbar): keep the window inside the screen and allow scrolling
    $workH = [System.Windows.Forms.Screen]::PrimaryScreen.WorkingArea.Height
    if ($workH -gt 300 -and $workH -lt 721) { $form.AutoScroll = $true; $form.Height = $workH }
} catch {}
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9)

try {
    $icoBytes = [Convert]::FromBase64String($ShortcutIcoBase64)
    $icoMs = New-Object System.IO.MemoryStream(,$icoBytes)
    try { $form.Icon = New-Object System.Drawing.Icon($icoMs) } finally { $icoMs.Dispose() }
} catch {}

# Header panel
$pnlHeader = New-Object System.Windows.Forms.Panel
$pnlHeader.Location = New-Object System.Drawing.Point(0, 0)
$pnlHeader.Size = New-Object System.Drawing.Size(620, 66)
$pnlHeader.BackColor = [System.Drawing.Color]::FromArgb(24, 92, 46)
$form.Controls.Add($pnlHeader)

$lblHeader = New-Object System.Windows.Forms.Label
$lblHeader.Location = New-Object System.Drawing.Point(18, 11)
$lblHeader.Size = New-Object System.Drawing.Size(570, 26)
$lblHeader.Font = New-Object System.Drawing.Font("Segoe UI", 13, [System.Drawing.FontStyle]::Bold)
$lblHeader.ForeColor = [System.Drawing.Color]::White
$pnlHeader.Controls.Add($lblHeader)

$lblSubHeader = New-Object System.Windows.Forms.Label
$lblSubHeader.Location = New-Object System.Drawing.Point(19, 39)
$lblSubHeader.Size = New-Object System.Drawing.Size(570, 20)
$lblSubHeader.ForeColor = [System.Drawing.Color]::FromArgb(215, 240, 220)
$pnlHeader.Controls.Add($lblSubHeader)

# Language selector
$lblLang = New-Object System.Windows.Forms.Label
$lblLang.Location = New-Object System.Drawing.Point(18, 78)
$lblLang.Size = New-Object System.Drawing.Size(125, 22)
$form.Controls.Add($lblLang)

$cmbLang = New-Object System.Windows.Forms.ComboBox
$cmbLang.Location = New-Object System.Drawing.Point(148, 75)
$cmbLang.Size = New-Object System.Drawing.Size(155, 24)
$cmbLang.DropDownStyle = [System.Windows.Forms.ComboBoxStyle]::DropDownList
$cmbLang.Items.AddRange(@("Polski (PL)", "English (EN)"))
$cmbLang.SelectedIndex = if ($script:Lang -eq "PL") { 0 } else { 1 }
$form.Controls.Add($cmbLang)

# Portable mode toggle
$chkPortable = New-Object System.Windows.Forms.CheckBox
$chkPortable.Location = New-Object System.Drawing.Point(18, 106)
$chkPortable.Size = New-Object System.Drawing.Size(570, 22)
$chkPortable.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$chkPortable.ForeColor = [System.Drawing.Color]::FromArgb(24, 92, 46)
$chkPortable.Checked = $false
$form.Controls.Add($chkPortable)

# Install folder
$lblDir = New-Object System.Windows.Forms.Label
$lblDir.Location = New-Object System.Drawing.Point(18, 134)
$lblDir.Size = New-Object System.Drawing.Size(570, 19)
$form.Controls.Add($lblDir)

$defaultInstallDir  = Join-Path $env:LOCALAPPDATA "ADBMonitor"
$defaultPortableDir = Get-SuggestedPortableDir
$tbDir = New-Object System.Windows.Forms.TextBox
$tbDir.Location = New-Object System.Drawing.Point(18, 155)
$tbDir.Size = New-Object System.Drawing.Size(474, 23)
$tbDir.Text = $defaultInstallDir
$form.Controls.Add($tbDir)

$btnBrowseDir = New-Object System.Windows.Forms.Button
$btnBrowseDir.Location = New-Object System.Drawing.Point(498, 154)
$btnBrowseDir.Size = New-Object System.Drawing.Size(88, 25)
$form.Controls.Add($btnBrowseDir)

# --- External Tools GroupBox (tools\ folder) ---
$grpTools = New-Object System.Windows.Forms.GroupBox
$grpTools.Location = New-Object System.Drawing.Point(18, 188)
$grpTools.Size = New-Object System.Drawing.Size(568, 330)
$form.Controls.Add($grpTools)

# Row 1: ADB
$lblAdb = New-Object System.Windows.Forms.Label
$lblAdb.Location = New-Object System.Drawing.Point(12, 20)
$lblAdb.Size = New-Object System.Drawing.Size(540, 18)
$grpTools.Controls.Add($lblAdb)

$detectedAdb = Detect-ExistingAdb $defaultInstallDir
$tbAdb = New-Object System.Windows.Forms.TextBox
$tbAdb.Location = New-Object System.Drawing.Point(12, 39)
$tbAdb.Size = New-Object System.Drawing.Size(450, 23)
$tbAdb.Text = $detectedAdb
$grpTools.Controls.Add($tbAdb)

$btnBrowseAdb = New-Object System.Windows.Forms.Button
$btnBrowseAdb.Location = New-Object System.Drawing.Point(468, 38)
$btnBrowseAdb.Size = New-Object System.Drawing.Size(86, 25)
$grpTools.Controls.Add($btnBrowseAdb)

$chkDlAdb = New-Object System.Windows.Forms.CheckBox
$chkDlAdb.Location = New-Object System.Drawing.Point(12, 66)
$chkDlAdb.Size = New-Object System.Drawing.Size(544, 20)
$chkDlAdb.Checked = (-not [bool]$detectedAdb)
$grpTools.Controls.Add($chkDlAdb)

# Row 2: scrcpy
$lblScrcpy = New-Object System.Windows.Forms.Label
$lblScrcpy.Location = New-Object System.Drawing.Point(12, 92)
$lblScrcpy.Size = New-Object System.Drawing.Size(540, 18)
$grpTools.Controls.Add($lblScrcpy)

$detectedScrcpy = Detect-ExistingScrcpy $defaultInstallDir
$tbScrcpy = New-Object System.Windows.Forms.TextBox
$tbScrcpy.Location = New-Object System.Drawing.Point(12, 111)
$tbScrcpy.Size = New-Object System.Drawing.Size(378, 23)
$tbScrcpy.Text = $detectedScrcpy
$grpTools.Controls.Add($tbScrcpy)

$btnBrowseScrcpy = New-Object System.Windows.Forms.Button
$btnBrowseScrcpy.Location = New-Object System.Drawing.Point(396, 110)
$btnBrowseScrcpy.Size = New-Object System.Drawing.Size(84, 25)
$grpTools.Controls.Add($btnBrowseScrcpy)

$btnClearScrcpy = New-Object System.Windows.Forms.Button
$btnClearScrcpy.Location = New-Object System.Drawing.Point(484, 110)
$btnClearScrcpy.Size = New-Object System.Drawing.Size(70, 25)
$grpTools.Controls.Add($btnClearScrcpy)

# Row 3: ffmpeg
$lblFfmpeg = New-Object System.Windows.Forms.Label
$lblFfmpeg.Location = New-Object System.Drawing.Point(12, 142)
$lblFfmpeg.Size = New-Object System.Drawing.Size(540, 18)
$grpTools.Controls.Add($lblFfmpeg)

$detectedFfmpeg = Detect-ExistingFfmpeg $defaultInstallDir
$tbFfmpeg = New-Object System.Windows.Forms.TextBox
$tbFfmpeg.Location = New-Object System.Drawing.Point(12, 161)
$tbFfmpeg.Size = New-Object System.Drawing.Size(378, 23)
$tbFfmpeg.Text = $detectedFfmpeg
$grpTools.Controls.Add($tbFfmpeg)

$btnBrowseFfmpeg = New-Object System.Windows.Forms.Button
$btnBrowseFfmpeg.Location = New-Object System.Drawing.Point(396, 160)
$btnBrowseFfmpeg.Size = New-Object System.Drawing.Size(84, 25)
$grpTools.Controls.Add($btnBrowseFfmpeg)

$btnClearFfmpeg = New-Object System.Windows.Forms.Button
$btnClearFfmpeg.Location = New-Object System.Drawing.Point(484, 160)
$btnClearFfmpeg.Size = New-Object System.Drawing.Size(70, 25)
$grpTools.Controls.Add($btnClearFfmpeg)

# Rows 4-6: optional tools added in v2.7 (compact: short label + path)
$toolTip = New-Object System.Windows.Forms.ToolTip
$toolTip.AutoPopDelay = 15000
$script:OptRows = @{}
$optY = 194
foreach ($optKind in @("gnirehtet", "aapt2", "bundletool")) {
    $lblO = New-Object System.Windows.Forms.Label
    $lblO.Location = New-Object System.Drawing.Point(12, ($optY + 3))
    $lblO.Size = New-Object System.Drawing.Size(84, 18)
    $lblO.Text = switch ($optKind) { "gnirehtet" { "gnirehtet:" } "aapt2" { "aapt2:" } default { "bundletool:" } }
    $grpTools.Controls.Add($lblO)

    $tbO = New-Object System.Windows.Forms.TextBox
    $tbO.Location = New-Object System.Drawing.Point(96, $optY)
    $tbO.Size = New-Object System.Drawing.Size(294, 23)
    $tbO.Text = Detect-ExistingOptional $defaultInstallDir $optKind
    $grpTools.Controls.Add($tbO)

    $btnBO = New-Object System.Windows.Forms.Button
    $btnBO.Location = New-Object System.Drawing.Point(396, ($optY - 1))
    $btnBO.Size = New-Object System.Drawing.Size(84, 25)
    $btnBO.Tag = $optKind
    $grpTools.Controls.Add($btnBO)

    $btnCO = New-Object System.Windows.Forms.Button
    $btnCO.Location = New-Object System.Drawing.Point(484, ($optY - 1))
    $btnCO.Size = New-Object System.Drawing.Size(70, 25)
    $btnCO.Tag = $optKind
    $grpTools.Controls.Add($btnCO)

    $script:OptRows[$optKind] = @{ Label = $lblO; Text = $tbO; Browse = $btnBO; Clear = $btnCO }
    $optY += 32
}

# Copy into tools\ toggle
$chkCopyToTools = New-Object System.Windows.Forms.CheckBox
$chkCopyToTools.Location = New-Object System.Drawing.Point(12, 292)
$chkCopyToTools.Size = New-Object System.Drawing.Size(544, 22)
$chkCopyToTools.Font = New-Object System.Drawing.Font("Segoe UI", 8.8, [System.Drawing.FontStyle]::Bold)
$chkCopyToTools.Checked = $true
$grpTools.Controls.Add($chkCopyToTools)

# --- Installation Options ---
$lblOptions = New-Object System.Windows.Forms.Label
$lblOptions.Location = New-Object System.Drawing.Point(18, 528)
$lblOptions.Size = New-Object System.Drawing.Size(560, 19)
$lblOptions.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($lblOptions)

$chkStartMenu = New-Object System.Windows.Forms.CheckBox
$chkStartMenu.Location = New-Object System.Drawing.Point(24, 550)
$chkStartMenu.Size = New-Object System.Drawing.Size(284, 21)
$chkStartMenu.Checked = $true
$form.Controls.Add($chkStartMenu)

$chkDesktop = New-Object System.Windows.Forms.CheckBox
$chkDesktop.Location = New-Object System.Drawing.Point(312, 550)
$chkDesktop.Size = New-Object System.Drawing.Size(274, 21)
$chkDesktop.Checked = $true
$form.Controls.Add($chkDesktop)

$chkAutostart = New-Object System.Windows.Forms.CheckBox
$chkAutostart.Location = New-Object System.Drawing.Point(24, 573)
$chkAutostart.Size = New-Object System.Drawing.Size(284, 21)
$chkAutostart.Checked = $true
$form.Controls.Add($chkAutostart)

$chkLaunch = New-Object System.Windows.Forms.CheckBox
$chkLaunch.Location = New-Object System.Drawing.Point(312, 573)
$chkLaunch.Size = New-Object System.Drawing.Size(274, 21)
$chkLaunch.Checked = $true
$form.Controls.Add($chkLaunch)

# Progress & status
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Location = New-Object System.Drawing.Point(18, 604)
$lblStatus.Size = New-Object System.Drawing.Size(568, 20)
$lblStatus.ForeColor = [System.Drawing.Color]::DimGray
$form.Controls.Add($lblStatus)

$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Location = New-Object System.Drawing.Point(18, 630)
$progress.Size = New-Object System.Drawing.Size(348, 22)
$progress.Minimum = 0
$progress.Maximum = 100
$form.Controls.Add($progress)

$btnInstall = New-Object System.Windows.Forms.Button
$btnInstall.Location = New-Object System.Drawing.Point(374, 627)
$btnInstall.Size = New-Object System.Drawing.Size(120, 28)
$form.Controls.Add($btnInstall)

$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Location = New-Object System.Drawing.Point(500, 627)
$btnCancel.Size = New-Object System.Drawing.Size(86, 28)
$form.Controls.Add($btnCancel)

$script:SavedOptStartMenu   = $true
$script:SavedOptDesktop     = $true
$script:SavedOptAutostart   = $true
$script:SavedOptCopyToTools = $true

function Test-IsPlaceholderText([string]$txt) {
    $t = if ($txt) { $txt.Trim() } else { "" }
    return (
        -not $t -or
        $t -eq $script:S["PL"]["AdbNotFound"] -or $t -eq $script:S["EN"]["AdbNotFound"] -or
        $t -eq $script:S["PL"]["OptNotSelected"] -or $t -eq $script:S["EN"]["OptNotSelected"]
    )
}

function Apply-InstallerLang {
    $isPort = $chkPortable.Checked
    $form.Text              = L "Title"
    $lblHeader.Text         = L "Header"
    $lblSubHeader.Text      = L "SubHeader"
    $lblLang.Text           = L "LblLang"
    $chkPortable.Text       = L "ChkPortable"
    $lblDir.Text            = if ($isPort) { L "LblDirPort" } else { L "LblDirStd" }
    $btnBrowseDir.Text      = L "BtnBrowse"
    $grpTools.Text          = L "GrpTools"
    $lblAdb.Text            = L "LblAdb"
    $btnBrowseAdb.Text      = L "BtnBrowse"
    $chkDlAdb.Text          = L "ChkDownloadAdb"
    $lblScrcpy.Text         = L "LblScrcpy"
    $btnBrowseScrcpy.Text   = L "BtnBrowse"
    $btnClearScrcpy.Text    = L "BtnClear"
    $lblFfmpeg.Text         = L "LblFfmpeg"
    $btnBrowseFfmpeg.Text   = L "BtnBrowse"
    $btnClearFfmpeg.Text    = L "BtnClear"
    $chkCopyToTools.Text    = L "ChkCopyToTools"
    foreach ($ok in $script:OptRows.Keys) {
        $row = $script:OptRows[$ok]
        $row.Browse.Text = L "BtnBrowse"
        $row.Clear.Text  = L "BtnClear"
        $tipKey = switch ($ok) { "gnirehtet" { "TipGnir" } "aapt2" { "TipAapt2" } default { "TipBtool" } }
        foreach ($c in @($row.Label, $row.Text)) { $toolTip.SetToolTip($c, (L $tipKey)) }
        if (Test-IsPlaceholderText $row.Text.Text) { $row.Text.Text = L "OptNotSelected" }
    }
    $lblOptions.Text        = L "LblOptions"
    $chkStartMenu.Text      = L "ChkStartMenu"
    $chkDesktop.Text        = L "ChkDesktop"
    $chkAutostart.Text      = L "ChkAutostart"
    $chkLaunch.Text         = L "ChkLaunch"
    $btnInstall.Text        = if ($isPort) { L "BtnInstallPort" } else { L "BtnInstallStd" }
    $btnCancel.Text         = L "BtnCancel"
    $lblStatus.Text         = if ($isPort) { L "StatusReadyPort" } else { L "StatusReady" }

    if (Test-IsPlaceholderText $tbAdb.Text)    { $tbAdb.Text    = L "AdbNotFound" }
    if (Test-IsPlaceholderText $tbScrcpy.Text) { $tbScrcpy.Text = L "OptNotSelected" }
    if (Test-IsPlaceholderText $tbFfmpeg.Text) { $tbFfmpeg.Text = L "OptNotSelected" }
}

Apply-InstallerLang

$cmbLang.Add_SelectedIndexChanged({
    $script:Lang = if ($cmbLang.SelectedIndex -eq 0) { "PL" } else { "EN" }
    Apply-InstallerLang
})

$chkPortable.Add_CheckedChanged({
    $isPort = $chkPortable.Checked
    if ($isPort) {
        $script:SavedOptStartMenu   = $chkStartMenu.Checked
        $script:SavedOptDesktop     = $chkDesktop.Checked
        $script:SavedOptAutostart   = $chkAutostart.Checked
        $script:SavedOptCopyToTools = $chkCopyToTools.Checked
        $chkStartMenu.Checked   = $false; $chkStartMenu.Enabled   = $false
        $chkDesktop.Checked     = $false; $chkDesktop.Enabled     = $false
        $chkAutostart.Checked   = $false; $chkAutostart.Enabled   = $false
        $chkCopyToTools.Checked = $true;  $chkCopyToTools.Enabled = $false
        if ($tbDir.Text.Trim() -eq $defaultInstallDir) {
            $tbDir.Text = $defaultPortableDir
        }
    } else {
        $chkStartMenu.Enabled   = $true; $chkStartMenu.Checked   = $script:SavedOptStartMenu
        $chkDesktop.Enabled     = $true; $chkDesktop.Checked     = $script:SavedOptDesktop
        $chkAutostart.Enabled   = $true; $chkAutostart.Checked   = $script:SavedOptAutostart
        $chkCopyToTools.Enabled = $true; $chkCopyToTools.Checked = $script:SavedOptCopyToTools
        if ($tbDir.Text.Trim() -eq $defaultPortableDir) {
            $tbDir.Text = $defaultInstallDir
        }
    }
    Apply-InstallerLang
})

$btnBrowseDir.Add_Click({
    $fbd = New-Object System.Windows.Forms.FolderBrowserDialog
    try {
        if (Test-Path -LiteralPath $tbDir.Text) { $fbd.SelectedPath = $tbDir.Text }
        if ($fbd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $chosen = $fbd.SelectedPath
            if ($chkPortable.Checked -and $chosen -match '^[A-Za-z]:\\?$') {
                $chosen = Join-Path ($chosen.TrimEnd('\') + '\') "ADB_Monitor_Portable"
            }
            $tbDir.Text = $chosen
        }
    } finally { $fbd.Dispose() }
})

$btnBrowseAdb.Add_Click({
    $ofd = New-Object System.Windows.Forms.OpenFileDialog
    try {
        $ofd.Title = L "SelectAdbTit"
        $ofd.Filter = "ADB (adb.exe)|adb.exe|All files (*.*)|*.*"
        if ($ofd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $tbAdb.Text = $ofd.FileName
            $chkDlAdb.Checked = $false
        }
    } finally { $ofd.Dispose() }
})

$btnBrowseScrcpy.Add_Click({
    $ofd = New-Object System.Windows.Forms.OpenFileDialog
    try {
        $ofd.Title = L "SelectScrcpyTit"
        $ofd.Filter = "scrcpy (scrcpy.exe)|scrcpy.exe|All files (*.*)|*.*"
        if ($ofd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $tbScrcpy.Text = $ofd.FileName
        }
    } finally { $ofd.Dispose() }
})
$btnClearScrcpy.Add_Click({ $tbScrcpy.Text = L "OptNotSelected" })

$btnBrowseFfmpeg.Add_Click({
    $ofd = New-Object System.Windows.Forms.OpenFileDialog
    try {
        $ofd.Title = L "SelectFfmpegTit"
        $ofd.Filter = "FFmpeg (ffmpeg.exe)|ffmpeg.exe|All files (*.*)|*.*"
        if ($ofd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
            $tbFfmpeg.Text = $ofd.FileName
        }
    } finally { $ofd.Dispose() }
})
$btnClearFfmpeg.Add_Click({ $tbFfmpeg.Text = L "OptNotSelected" })

foreach ($ok in @($script:OptRows.Keys)) {
    $script:OptRows[$ok].Browse.Add_Click({
        param($sender, $e)
        $kind = [string]$sender.Tag
        $ofd = New-Object System.Windows.Forms.OpenFileDialog
        try {
            switch ($kind) {
                "gnirehtet" { $ofd.Title = L "SelectGnirTit";  $ofd.Filter = "gnirehtet (gnirehtet.exe)|gnirehtet.exe|All files (*.*)|*.*" }
                "aapt2"     { $ofd.Title = L "SelectAapt2Tit"; $ofd.Filter = "aapt2 (aapt2.exe)|aapt2.exe|All files (*.*)|*.*" }
                default     { $ofd.Title = L "SelectBtoolTit"; $ofd.Filter = "bundletool (*.jar)|*.jar|All files (*.*)|*.*" }
            }
            if ($ofd.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
                $script:OptRows[$kind].Text.Text = $ofd.FileName
            }
        } finally { $ofd.Dispose() }
    })
    $script:OptRows[$ok].Clear.Add_Click({
        param($sender, $e)
        $script:OptRows[[string]$sender.Tag].Text.Text = L "OptNotSelected"
    })
}

$btnCancel.Add_Click({ $form.Close() })

function Set-Step([string]$msg, [int]$pct) {
    $lblStatus.Text = $msg
    $progress.Value = [Math]::Min(100, [Math]::Max(0, $pct))
    [System.Windows.Forms.Application]::DoEvents()
}

function New-Lnk([string]$lnkPath, [string]$target, [string]$argsStr, [string]$workDir, [string]$iconPath, [string]$desc) {
    $wsh = New-Object -ComObject WScript.Shell
    $sc = $wsh.CreateShortcut($lnkPath)
    $sc.TargetPath = $target
    $sc.Arguments = $argsStr
    $sc.WorkingDirectory = $workDir
    $sc.WindowStyle = 7
    $sc.Description = $desc
    if ($iconPath) {
        # Accept "file.ico" and "dll,index" (e.g. shell32.dll,131)
        $iconFile = $iconPath -replace ',\-?\d+$', ''
        if (Test-Path -LiteralPath $iconFile) { $sc.IconLocation = $iconPath }
    }
    $sc.Save()
}

$script:Busy = $false
$form.Add_FormClosing({
    param($sender, $e)
    if ($script:Busy) {
        $e.Cancel = $true
        [System.Windows.Forms.MessageBox]::Show((L "BusyCloseMsg"), (L "Title"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
    }
})

$btnInstall.Add_Click({
    if ($script:Busy) { return }
    $installDir = $tbDir.Text.Trim()
    if (-not $installDir) { return }
    $safeDir = Resolve-SafeInstallDir $installDir
    if (-not $safeDir) {
        [System.Windows.Forms.MessageBox]::Show((L "BadDirMsg" @($installDir)), (L "Title"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
        return
    }
    $installDir = $safeDir
    $tbDir.Text = $installDir
    $isPortable   = $chkPortable.Checked
    $copyToTools  = ($chkCopyToTools.Checked -or $isPortable)

    $srcScript = Find-SourceScript
    if (-not $srcScript) {
        [System.Windows.Forms.MessageBox]::Show((L "SelectScriptMsg"), (L "Title"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
        $ofd = New-Object System.Windows.Forms.OpenFileDialog
        try {
            $ofd.Title = L "SelectScriptTit"
            $ofd.Filter = "PowerShell Script (*.ps1)|*.ps1"
            if ($ofd.ShowDialog() -ne [System.Windows.Forms.DialogResult]::OK) { return }
            $srcScript = $ofd.FileName
        } finally { $ofd.Dispose() }
    }

    $script:Busy            = $true
    $btnInstall.Enabled     = $false
    $btnCancel.Enabled      = $false
    $cmbLang.Enabled        = $false
    $chkPortable.Enabled    = $false
    $chkCopyToTools.Enabled = $false

    try {
        # 1. Stop running ADB Monitor if active
        Set-Step (L "StatusStopOld") 10
        try {
            $procs = Get-CimInstance Win32_Process -Filter "Name = 'powershell.exe' OR Name = 'pwsh.exe'" -ErrorAction SilentlyContinue
            foreach ($p in $procs) {
                if ($p.ProcessId -ne $PID -and $p.CommandLine -match 'adb_monitor.*\.ps1') {
                    if (-not $isPortable -or $p.CommandLine.IndexOf($installDir, [System.StringComparison]::OrdinalIgnoreCase) -ge 0) {
                        try { Stop-Process -Id $p.ProcessId -Force -ErrorAction SilentlyContinue } catch {}
                    }
                }
            }
        } catch {}
        Start-Sleep -Milliseconds 350

        # 2. Copy script, icons, manuals, and initialize tools\ folder
        Set-Step (L "StatusCopy") 22
        if (-not (Test-Path -LiteralPath $installDir)) {
            New-Item -ItemType Directory -Path $installDir -Force | Out-Null
        }
        $targetScript = Join-Path $installDir "adb_monitor.ps1"
        if ([System.IO.Path]::GetFullPath($srcScript) -ne [System.IO.Path]::GetFullPath($targetScript)) {
            Copy-Item -LiteralPath $srcScript -Destination $targetScript -Force
        }

        $iconsDir = Join-Path $installDir "icons"
        if (-not (Test-Path -LiteralPath $iconsDir)) { New-Item -ItemType Directory -Path $iconsDir -Force | Out-Null }
        foreach ($srcIconDir in @((Join-Path $InstallerDir "icons"), $InstallerDir)) {
            if (Test-Path -LiteralPath $srcIconDir) {
                foreach ($icoName in @("usb-connected-256.ico", "usb-disconnected-256_2.ico", "usb-disconnected-256.ico", "connected-error.ico")) {
                    $sp = Join-Path $srcIconDir $icoName
                    $dp = Join-Path $iconsDir $icoName
                    if ((Test-Path -LiteralPath $sp) -and ([System.IO.Path]::GetFullPath($sp) -ne [System.IO.Path]::GetFullPath($dp))) {
                        Copy-Item -LiteralPath $sp -Destination $dp -Force
                    }
                }
            }
        }
        $shortcutIcoPath = Join-Path $iconsDir "usb-connected-256.ico"
        if (-not (Test-Path -LiteralPath $shortcutIcoPath)) {
            [System.IO.File]::WriteAllBytes($shortcutIcoPath, [Convert]::FromBase64String($ShortcutIcoBase64))
        }

        foreach ($docName in @("INSTRUKCJA.txt", "README_EN.txt", "CHANGELOG.md")) {
            $sp = Join-Path $InstallerDir $docName
            $dp = Join-Path $installDir $docName
            if ((Test-Path -LiteralPath $sp) -and ([System.IO.Path]::GetFullPath($sp) -ne [System.IO.Path]::GetFullPath($dp))) {
                Copy-Item -LiteralPath $sp -Destination $dp -Force
            }
        }

        $toolsRoot = Join-Path $installDir "tools"
        if (-not (Test-Path -LiteralPath $toolsRoot)) { New-Item -ItemType Directory -Path $toolsRoot -Force | Out-Null }
        [System.IO.File]::WriteAllBytes((Join-Path $toolsRoot "README_TOOLS.txt"), [Convert]::FromBase64String($ReadmeToolsBase64))

        # Preserve existing config & update Language
        $cfgFile = Join-Path $installDir "adb_monitor_config.txt"
        $cfgMap = [ordered]@{}
        if (Test-Path -LiteralPath $cfgFile) {
            foreach ($ln in (Get-Content -LiteralPath $cfgFile -Encoding UTF8 -ErrorAction SilentlyContinue)) {
                if ($ln -match '^\s*([^=]+)=(.*)$') { $cfgMap[$matches[1].Trim()] = $matches[2].Trim() }
            }
        }
        $cfgMap["Language"] = $script:Lang
        $cfgLines = foreach ($k in $cfgMap.Keys) { "$k=$($cfgMap[$k])" }
        Set-Content -LiteralPath $cfgFile -Value $cfgLines -Force -Encoding UTF8

        # 3. Tools setup: ADB, scrcpy, ffmpeg -> tools\adb, tools\scrcpy, tools\ffmpeg
        $toolsSummary = New-Object System.Collections.Generic.List[string]
        $extraWarnings = New-Object System.Collections.Generic.List[string]

        # 3A. Gather all ADB candidates (downloaded Google Platform-Tools, user-selected adb.exe, scrcpy's bundled adb.exe)
        $enteredAdb    = if (Test-IsPlaceholderText $tbAdb.Text)    { "" } else { $tbAdb.Text.Trim() }
        $enteredScrcpy = if (Test-IsPlaceholderText $tbScrcpy.Text) { "" } else { $tbScrcpy.Text.Trim() }
        $adbCandidates = New-Object System.Collections.Generic.List[string]
        $extTmp = Join-Path $env:TEMP "adb_monitor_platform_tools_ext"

        if ($chkDlAdb.Checked) {
            Set-Step (L "StatusDlAdb") 38
            $zipTmp = Join-Path $env:TEMP "adb_monitor_platform_tools.zip"
            try {
                [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
                $wc = New-Object System.Net.WebClient
                try {
                    # Async download + message pump: the wizard window stays responsive (no "Not responding")
                    $dlTask = $wc.DownloadFileTaskAsync("https://dl.google.com/android/repository/platform-tools-latest-windows.zip", $zipTmp)
                    $dlStart = Get-Date
                    while (-not $dlTask.IsCompleted) {
                        [System.Windows.Forms.Application]::DoEvents()
                        Start-Sleep -Milliseconds 50
                        if (((Get-Date) - $dlStart).TotalSeconds -gt 600) { $wc.CancelAsync(); break }
                    }
                    try { $dlTask.Wait(5000) | Out-Null } catch {}
                    if (-not $dlTask.IsCompleted -or $dlTask.IsFaulted -or $dlTask.IsCanceled) {
                        $dlErr = if ($dlTask.Exception) { $dlTask.Exception.GetBaseException().Message } else { "timeout" }
                        throw $dlErr
                    }
                } finally { $wc.Dispose() }

                Set-Step (L "StatusExtractAdb") 50
                if (Test-Path -LiteralPath $extTmp) { Remove-Item -LiteralPath $extTmp -Recurse -Force -ErrorAction SilentlyContinue }
                Expand-Archive -LiteralPath $zipTmp -DestinationPath $extTmp -Force
                Remove-Item -LiteralPath $zipTmp -Force -ErrorAction SilentlyContinue

                $dlAdbExe = Join-Path $extTmp "platform-tools\adb.exe"
                if (Test-Path -LiteralPath $dlAdbExe) { $adbCandidates.Add($dlAdbExe) }
            } catch {
                [System.Windows.Forms.MessageBox]::Show((L "DlError" @($_.Exception.Message)), (L "Title"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Warning) | Out-Null
            }
        }

        if ($enteredAdb -and (Test-Path -LiteralPath $enteredAdb)) {
            $adbCandidates.Add($enteredAdb)
        }
        if ($enteredScrcpy -and (Test-Path -LiteralPath $enteredScrcpy)) {
            $scrcpyBundledAdb = Join-Path (Split-Path -Parent $enteredScrcpy) "adb.exe"
            if (Test-Path -LiteralPath $scrcpyBundledAdb) { $adbCandidates.Add($scrcpyBundledAdb) }
        }
        $existingToolsAdb = Join-Path $toolsRoot "adb\adb.exe"
        if (Test-Path -LiteralPath $existingToolsAdb) { $adbCandidates.Add($existingToolsAdb) }

        # Compare versions via `adb version` and pick the single newest adb.exe
        $finalAdb = ""
        $bestAdb  = $null
        if ($adbCandidates.Count -gt 0) {
            Set-Step (L "StatusCompareAdb") 56
            $bestAdb = Select-NewestAdb @($adbCandidates)
            if ($bestAdb -and $bestAdb.Path) {
                $finalAdb = $bestAdb.Path
            }
        }

        if ($finalAdb -and ($copyToTools -or $chkDlAdb.Checked)) {
            Set-Step (L "StatusCopyTools" @("adb")) 62
            $adbDst = Join-Path $toolsRoot "adb"
            Stop-AdbInDirectory $adbDst
            Stop-AdbInDirectory (Join-Path $installDir "platform-tools")
            $cpAdb = Copy-ToolSelective "adb" $finalAdb $adbDst
            $adbFileCount = $cpAdb.Count
            # If the winning adb.exe came from scrcpy (which omits fastboot.exe), grab fastboot.exe from any other Platform-Tools candidate
            if ($cpAdb.ExePath -and -not (Test-Path -LiteralPath (Join-Path $adbDst "fastboot.exe"))) {
                foreach ($candAdb in $adbCandidates) {
                    if (-not $candAdb) { continue }
                    $candDir = Split-Path -Parent $candAdb
                    $candFb  = Join-Path $candDir "fastboot.exe"
                    if (Test-Path -LiteralPath $candFb) {
                        foreach ($fbItem in @("fastboot.exe", "mke2fs.exe", "mke2fs.conf", "make_f2fs.exe", "make_f2fs_casefold.exe")) {
                            $sf = Join-Path $candDir $fbItem
                            $df = Join-Path $adbDst $fbItem
                            if ((Test-Path -LiteralPath $sf) -and -not (Test-Path -LiteralPath $df)) {
                                Copy-Item -LiteralPath $sf -Destination $df -Force -ErrorAction SilentlyContinue
                                $adbFileCount++
                            }
                        }
                        break
                    }
                }
            }
            if ($cpAdb.ExePath) {
                $finalAdb = $cpAdb.ExePath
                if ($bestAdb -and $bestAdb.VersionDisplay -and $bestAdb.VersionDisplay -ne "?") {
                    $toolsSummary.Add("  - " + (L "SummaryAdbFmt" @("tools\adb\", $adbFileCount, $bestAdb.VersionDisplay)))
                    if ($bestAdb.CandidateCount -gt 1) {
                        $toolsSummary.Add((L "SummaryAdbDedup" @($bestAdb.VersionDisplay, $bestAdb.CandidateCount)))
                    }
                } else {
                    $toolsSummary.Add("  - " + (L "SummaryFilesFmt" @("tools\adb\", $adbFileCount)))
                }
            }
        }
        if (Test-Path -LiteralPath $extTmp) { Remove-Item -LiteralPath $extTmp -Recurse -Force -ErrorAction SilentlyContinue }
        Save-ToolPathFile $installDir "adb_path.txt" $finalAdb

        # 3B. scrcpy (optional — copied WITHOUT duplicate adb.exe + creates scrcpy_run.bat)
        $finalScrcpy = ""
        if ($enteredScrcpy -and (Test-Path -LiteralPath $enteredScrcpy)) { $finalScrcpy = $enteredScrcpy }
        if ($finalScrcpy) {
            if ($copyToTools) {
                Set-Step (L "StatusCopyTools" @("scrcpy")) 70
                $scDst = Join-Path $toolsRoot "scrcpy"
                Stop-AdbInDirectory $scDst
                # Clean any legacy duplicate adb.exe / AdbWin*.dll from tools\scrcpy\
                foreach ($dupAdb in @("adb.exe", "AdbWinApi.dll", "AdbWinUsbApi.dll", "scrcpy-console.bat", "scrcpy-noconsole.vbs")) {
                    $dpOld = Join-Path $scDst $dupAdb
                    if (Test-Path -LiteralPath $dpOld) { Remove-Item -LiteralPath $dpOld -Force -ErrorAction SilentlyContinue }
                }
                $cpSc = Copy-ToolSelective "scrcpy" $finalScrcpy $scDst
                if ($cpSc.ExePath) {
                    $finalScrcpy = $cpSc.ExePath
                    # Create scrcpy_run.bat helper so manual double-click uses shared tools\adb\adb.exe
                    $scRunBat = "@echo off`r`nsetlocal`r`nif exist `"%~dp0..\adb\adb.exe`" set `"ADB=%~dp0..\adb\adb.exe`"`r`nstart `"`" /D `"%~dp0`" `"%~dp0scrcpy.exe`" %*`r`nexit /b 0`r`n"
                    [System.IO.File]::WriteAllText((Join-Path $scDst "scrcpy_run.bat"), $scRunBat, (New-Object System.Text.UTF8Encoding($false)))
                    $toolsSummary.Add("  - " + (L "SummaryFilesFmt" @("tools\scrcpy\", ($cpSc.Count + 1))))
                }
                if ($cpSc.Warn) { $extraWarnings.Add($cpSc.Warn) }
            }
            Save-ToolPathFile $installDir "scrcpy_path.txt" $finalScrcpy
        }

        # 3C. ffmpeg (optional)
        $finalFfmpeg = ""
        $enteredFfmpeg = if (Test-IsPlaceholderText $tbFfmpeg.Text) { "" } else { $tbFfmpeg.Text.Trim() }
        if ($enteredFfmpeg -and (Test-Path -LiteralPath $enteredFfmpeg)) { $finalFfmpeg = $enteredFfmpeg }
        if ($finalFfmpeg) {
            if ($copyToTools) {
                Set-Step (L "StatusCopyTools" @("ffmpeg")) 78
                $ffDst = Join-Path $toolsRoot "ffmpeg"
                Stop-AdbInDirectory $ffDst
                $cpFf = Copy-ToolSelective "ffmpeg" $finalFfmpeg $ffDst
                if ($cpFf.ExePath) {
                    $finalFfmpeg = $cpFf.ExePath
                    $toolsSummary.Add("  - " + (L "SummaryFilesFmt" @("tools\ffmpeg\", $cpFf.Count)))
                }
            }
            Save-ToolPathFile $installDir "ffmpeg_path.txt" $finalFfmpeg
        }

        # 3D. Optional v2.7 tools: gnirehtet (+apk), aapt2, bundletool (.jar)
        foreach ($optKind in @("gnirehtet", "aapt2", "bundletool")) {
            $optTb = $script:OptRows[$optKind].Text
            $optSrc = if (Test-IsPlaceholderText $optTb.Text) { "" } else { $optTb.Text.Trim() }
            if (-not $optSrc -or -not (Test-Path -LiteralPath $optSrc -PathType Leaf)) { continue }
            $optFinal = $optSrc
            if ($copyToTools) {
                Set-Step (L "StatusCopyTools" @($optKind)) 82
                $optDst = Join-Path $toolsRoot $optKind
                Stop-AdbInDirectory $optDst
                $cpO = Copy-ToolSelective $optKind $optSrc $optDst
                if ($cpO.ExePath) {
                    $optFinal = $cpO.ExePath
                    $toolsSummary.Add("  - " + (L "SummaryFilesFmt" @("tools\$optKind\", $cpO.Count)))
                }
                if ($cpO.Warn) { $extraWarnings.Add($cpO.Warn) }
            }
            $cfgName = switch ($optKind) { "gnirehtet" { "gnirehtet_path.txt" } "aapt2" { "aapt2_path.txt" } default { "bundletool_path.txt" } }
            Save-ToolPathFile $installDir $cfgName $optFinal
            if ($optKind -eq "bundletool" -and -not (Test-JavaAvailable $installDir)) { $extraWarnings.Add((L "JavaMissingWarn")) }
        }

        $psExe  = "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe"
        $psArgs = "-NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$targetScript`""

        if ($isPortable) {
            Set-Step (L "StatusPortableDone") 90
            $startBat = "@echo off`r`nsetlocal`r`nstart `"`" powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File `"%~dp0adb_monitor.ps1`"`r`nexit /b 0`r`n"
            [System.IO.File]::WriteAllText((Join-Path $installDir "Start_ADB_Monitor.bat"), $startBat, (New-Object System.Text.UTF8Encoding($false)))
        } else {
            Set-Step (L "StatusShortcuts") 88
            $uninstBatPath = Join-Path $installDir "Uninstall_ADB_Monitor.bat"
            [System.IO.File]::WriteAllBytes($uninstBatPath, [Convert]::FromBase64String($UninstallBatBase64))

            if ($chkStartMenu.Checked) {
                $smDir = Join-Path ([Environment]::GetFolderPath("Programs")) "ADB Monitor"
                if (-not (Test-Path -LiteralPath $smDir)) { New-Item -ItemType Directory -Path $smDir -Force | Out-Null }
                New-Lnk (Join-Path $smDir "ADB Monitor.lnk") $psExe $psArgs $installDir $shortcutIcoPath "ADB Monitor v$AppVersion"
                New-Lnk (Join-Path $smDir "$(L 'UninstallLabel').lnk") $uninstBatPath "" $installDir "$env:SystemRoot\System32\shell32.dll,131" (L "UninstallLabel")
            }

            if ($chkDesktop.Checked) {
                $deskLnk = Join-Path ([Environment]::GetFolderPath("Desktop")) "ADB Monitor.lnk"
                New-Lnk $deskLnk $psExe $psArgs $installDir $shortcutIcoPath "ADB Monitor v$AppVersion"
            }

            $startupLnk = Join-Path ([Environment]::GetFolderPath("Startup")) "ADB Monitor.lnk"
            if ($chkAutostart.Checked) {
                New-Lnk $startupLnk $psExe $psArgs $installDir $shortcutIcoPath "ADB Monitor v$AppVersion"
            } elseif (Test-Path -LiteralPath $startupLnk) {
                Remove-Item -LiteralPath $startupLnk -Force -ErrorAction SilentlyContinue
            }

            try {
                $regPath = "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor"
                if (-not (Test-Path -LiteralPath $regPath)) { New-Item -Path $regPath -Force | Out-Null }
                Set-ItemProperty -Path $regPath -Name "DisplayName"     -Value "ADB Monitor"
                Set-ItemProperty -Path $regPath -Name "DisplayVersion"  -Value $AppVersion
                Set-ItemProperty -Path $regPath -Name "DisplayIcon"     -Value $shortcutIcoPath
                Set-ItemProperty -Path $regPath -Name "InstallLocation" -Value $installDir
                Set-ItemProperty -Path $regPath -Name "UninstallString" -Value "`"$uninstBatPath`""
                Set-ItemProperty -Path $regPath -Name "Publisher"       -Value "ADB Monitor (odyn1982)"
                Set-ItemProperty -Path $regPath -Name "URLInfoAbout"    -Value "https://github.com/odyn1982/ADB-MONITOR"
                Set-ItemProperty -Path $regPath -Name "NoModify"        -Value 1 -Type DWord
                Set-ItemProperty -Path $regPath -Name "NoRepair"        -Value 1 -Type DWord
            } catch {}
        }

        Set-Step (L "StatusDone") 100

        if ($chkLaunch.Checked) {
            Start-Process -FilePath $psExe -ArgumentList $psArgs -WorkingDirectory $installDir -WindowStyle Hidden
        }

        $summaryBlock = ""
        if ($toolsSummary.Count -gt 0) {
            $summaryBlock = (L "SummaryToolsHdr") + "`r`n" + ($toolsSummary -join "`r`n")
        }
        if ($extraWarnings.Count -gt 0) {
            $summaryBlock += "`r`n`r`n" + ($extraWarnings -join "`r`n")
        }
        $doneText = if ($isPortable) { L "SuccessMsgPort" @($installDir, $summaryBlock) } else { L "SuccessMsgStd" @($installDir, $summaryBlock) }
        $script:Busy = $false
        [System.Windows.Forms.MessageBox]::Show($doneText, (L "Title"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Information) | Out-Null
        $form.Close()
    } catch {
        $script:Busy = $false
        [System.Windows.Forms.MessageBox]::Show((L "ErrMsg" @($_.Exception.Message)), (L "Title"), [System.Windows.Forms.MessageBoxButtons]::OK, [System.Windows.Forms.MessageBoxIcon]::Error) | Out-Null
        $btnInstall.Enabled     = $true
        $btnCancel.Enabled      = $true
        $cmbLang.Enabled        = $true
        $chkPortable.Enabled    = $true
        $chkCopyToTools.Enabled = (-not $chkPortable.Checked)
    }
})

[void]$form.ShowDialog()
$form.Dispose()
