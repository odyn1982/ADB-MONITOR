@echo off
setlocal
set "BAT_FILE=%~f0"
powershell.exe -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -Command "$c=[System.IO.File]::ReadAllText($env:BAT_FILE,[System.Text.Encoding]::UTF8);$m='###PS_'+'START###';$i=$c.IndexOf($m);if($i -ge 0){&([scriptblock]::Create($c.Substring($i+$m.Length)))}"
exit /b %errorlevel%
###PS_START###
# ============================================================
# ADB Monitor v3.0.0 - Bilingual GUI Installer + Portable + Tools Picker (PL / EN)
# ============================================================
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

$InstallerDir        = Split-Path -Parent $env:BAT_FILE
$AppVersion          = "3.0.0"
$UninstallBatBase64  = "QGVjaG8gb2ZmDQpzZXRsb2NhbA0Kc2V0ICJCQVRfRklMRT0lfmYwIg0KcG93ZXJzaGVsbC5leGUgLU5vUHJvZmlsZSAtU1RBIC1FeGVjdXRpb25Qb2xpY3kgQnlwYXNzIC1XaW5kb3dTdHlsZSBIaWRkZW4gLUNvbW1hbmQgIiRjPVtTeXN0ZW0uSU8uRmlsZV06OlJlYWRBbGxUZXh0KCRlbnY6QkFUX0ZJTEUsW1N5c3RlbS5UZXh0LkVuY29kaW5nXTo6VVRGOCk7JG09JyMjI1BTXycrJ1NUQVJUIyMjJzskaT0kYy5JbmRleE9mKCRtKTtpZigkaSAtZ2UgMCl7Jihbc2NyaXB0YmxvY2tdOjpDcmVhdGUoJGMuU3Vic3RyaW5nKCRpKyRtLkxlbmd0aCkpKX0iDQpleGl0IC9iICVlcnJvcmxldmVsJQ0KIyMjUFNfU1RBUlQjIyMNCiMgPT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09DQojIEFEQiBNb25pdG9yIHYzLjAuMCAtIFVuaW5zdGFsbGVyIChQTCAvIEVOKQ0KIyA9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0NCkFkZC1UeXBlIC1Bc3NlbWJseU5hbWUgU3lzdGVtLldpbmRvd3MuRm9ybXMNCkFkZC1UeXBlIC1Bc3NlbWJseU5hbWUgU3lzdGVtLkRyYXdpbmcNCg0KJHJlZ1BhdGggICAgICA9ICJIS0NVOlxTb2Z0d2FyZVxNaWNyb3NvZnRcV2luZG93c1xDdXJyZW50VmVyc2lvblxVbmluc3RhbGxcQURCTW9uaXRvciINCiRJbnN0YWxsZXJEaXIgPSBTcGxpdC1QYXRoIC1QYXJlbnQgJGVudjpCQVRfRklMRQ0KDQpmdW5jdGlvbiBTZWxlY3QtVW5pbnN0YWxsRGlyKFtzdHJpbmddJGJhdERpciwgW3N0cmluZ10kcmVnaXN0ZXJlZERpciwgW3N0cmluZ10kZGVmYXVsdERpcikgew0KICAgICMgTm9ybWFsIGNhc2U6IHRoZSBmb2xkZXIgb2YgdGhpcyBmaWxlLiBUaGUgdW5wYWNrZWQgZG93bmxvYWQgYWxzbyBjb250YWlucyB0aGlzIGZpbGUsIGJ1dCB0aGUgdXNlcg0KICAgICMgbWVhbnMgdGhlIGluc3RhbGxlZCBjb3B5IHRoZW4uIElzSW5zdGFsbGVkOiBzaG9ydGN1dHMsIHRoZSBlbnRyeSBpbiBXaW5kb3dzIGFuZCB0aGUgc2V0dGluZ3MgaW4gdGhlDQogICAgIyB1c2VyIHByb2ZpbGUgYmVsb25nIHRvIHRoaXMgY29weTsgdGhvc2Ugb2YgYW5vdGhlciBjb3B5IGFyZSBuZXZlciB0b3VjaGVkLg0KICAgICRpbnN0YWxsZWQgPSAnJw0KICAgIGZvcmVhY2ggKCRkIGluICRyZWdpc3RlcmVkRGlyLCAkZGVmYXVsdERpcikgew0KICAgICAgICBpZiAoLW5vdCAkaW5zdGFsbGVkIC1hbmQgJGQgLWFuZCAoVGVzdC1QYXRoIC1MaXRlcmFsUGF0aCAoSm9pbi1QYXRoICRkICdhZGJfbW9uaXRvci5wczEnKSkpIHsgJGluc3RhbGxlZCA9IFtTeXN0ZW0uSU8uUGF0aF06OkdldEZ1bGxQYXRoKCRkKS5UcmltRW5kKCdcJykgfQ0KICAgIH0NCiAgICAkaGVyZSA9IFtTeXN0ZW0uSU8uUGF0aF06OkdldEZ1bGxQYXRoKCRiYXREaXIpLlRyaW1FbmQoJ1wnKQ0KICAgICRpc0FwcCA9IFRlc3QtUGF0aCAtTGl0ZXJhbFBhdGggKEpvaW4tUGF0aCAkaGVyZSAnYWRiX21vbml0b3IucHMxJykNCiAgICAkaXNQYWNrYWdlID0gVGVzdC1QYXRoIC1MaXRlcmFsUGF0aCAoSm9pbi1QYXRoICRoZXJlICdJbnN0YWxsX0FEQl9Nb25pdG9yLmJhdCcpDQogICAgJGRpciA9IGlmICgkaW5zdGFsbGVkIC1hbmQgKC1ub3QgJGlzQXBwIC1vciAkaXNQYWNrYWdlKSkgeyAkaW5zdGFsbGVkIH0gZWxzZSB7ICRoZXJlIH0NCiAgICByZXR1cm4gQHsgRGlyID0gJGRpcjsgSXNJbnN0YWxsZWQgPSAoLW5vdCAkaW5zdGFsbGVkIC1vciAkZGlyIC1pZXEgJGluc3RhbGxlZCkgfQ0KfQ0KDQokcmVnaXN0ZXJlZCA9ICcnDQp0cnkgeyAkcmVnaXN0ZXJlZCA9IFtzdHJpbmddKEdldC1JdGVtUHJvcGVydHkgLUxpdGVyYWxQYXRoICRyZWdQYXRoIC1OYW1lICJJbnN0YWxsTG9jYXRpb24iIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlKS5JbnN0YWxsTG9jYXRpb24gfSBjYXRjaCB7ICRudWxsID0gJF8gfQ0KJHRhcmdldCAgICAgID0gU2VsZWN0LVVuaW5zdGFsbERpciAkSW5zdGFsbGVyRGlyICRyZWdpc3RlcmVkIChKb2luLVBhdGggJGVudjpMT0NBTEFQUERBVEEgIkFEQk1vbml0b3IiKQ0KJEluc3RhbGxEaXIgID0gJHRhcmdldC5EaXINCiRJc0luc3RhbGxlZCA9ICR0YXJnZXQuSXNJbnN0YWxsZWQNCg0KIyBTYWZldHk6IG5ldmVyIHRyZWF0IGEgZHJpdmUgcm9vdCBvciBhIHVzZXIvc3lzdGVtIGZvbGRlciBhcyB0aGUgYXBwbGljYXRpb24gZm9sZGVyDQpmdW5jdGlvbiBUZXN0LVNhZmVBcHBEaXIoW3N0cmluZ10kZGlyKSB7DQogICAgaWYgKC1ub3QgJGRpcikgeyByZXR1cm4gJGZhbHNlIH0NCiAgICAkcm9vdCA9IFtTeXN0ZW0uSU8uUGF0aF06OkdldFBhdGhSb290KCRkaXIpDQogICAgaWYgKC1ub3QgJHJvb3QgLW9yICRkaXIuTGVuZ3RoIC1sZSAkcm9vdC5UcmltRW5kKCdcJykuTGVuZ3RoKSB7IHJldHVybiAkZmFsc2UgfQ0KICAgICRwcm90ZWN0ZWQgPSBAKA0KICAgICAgICAkZW52OlVTRVJQUk9GSUxFLCAkZW52OkxPQ0FMQVBQREFUQSwgJGVudjpBUFBEQVRBLCAkZW52OlN5c3RlbVJvb3QsICRlbnY6UHJvZ3JhbUZpbGVzLCAke2VudjpQcm9ncmFtRmlsZXMoeDg2KX0sICRlbnY6VEVNUCwNCiAgICAgICAgW0Vudmlyb25tZW50XTo6R2V0Rm9sZGVyUGF0aCgiRGVza3RvcCIpLCBbRW52aXJvbm1lbnRdOjpHZXRGb2xkZXJQYXRoKCJNeURvY3VtZW50cyIpLA0KICAgICAgICAoSm9pbi1QYXRoICRlbnY6VVNFUlBST0ZJTEUgIkRvd25sb2FkcyIpDQogICAgKQ0KICAgIGZvcmVhY2ggKCRwZCBpbiAkcHJvdGVjdGVkKSB7DQogICAgICAgIGlmICgtbm90ICRwZCkgeyBjb250aW51ZSB9DQogICAgICAgIHRyeSB7IGlmICgkZGlyIC1pZXEgW1N5c3RlbS5JTy5QYXRoXTo6R2V0RnVsbFBhdGgoJHBkKS5UcmltRW5kKCdcJykpIHsgcmV0dXJuICRmYWxzZSB9IH0gY2F0Y2ggeyAkbnVsbCA9ICRfIH0NCiAgICB9DQogICAgcmV0dXJuIChUZXN0LVBhdGggLUxpdGVyYWxQYXRoIChKb2luLVBhdGggJGRpciAiYWRiX21vbml0b3IucHMxIikpDQp9DQokYXBwRGlyT2sgPSBUZXN0LVNhZmVBcHBEaXIgJEluc3RhbGxEaXINCg0KIyBNb3ZlIHdvcmtpbmcgZGlyZWN0b3J5IG91dCBvZiAkSW5zdGFsbERpciBzbyBXaW5kb3dzIGRvZXMgbm90IGxvY2sgdGhlIGZvbGRlcg0KdHJ5IHsgU2V0LUxvY2F0aW9uIC1MaXRlcmFsUGF0aCAkZW52OlRFTVAgfSBjYXRjaCB7ICRudWxsID0gJF8gfQ0KDQojIFNldHRpbmdzIG9mIGFuIGluc3RhbGxlZCBjb3B5IChzaW5jZSAzLjAuMCkuIE9sZGVyIHZlcnNpb25zIGtlcHQgdGhlbSBpbiB0aGUgcHJvZ3JhbSBmb2xkZXIuDQokU2V0dGluZ3NEaXIgPSBKb2luLVBhdGggJGVudjpMT0NBTEFQUERBVEEgIkFEQiBNb25pdG9yIg0KDQojIERldGVjdCBsYW5ndWFnZSBmcm9tIGNvbmZpZyBvciBXaW5kb3dzIFVJDQokdWlMYW5nID0gW1N5c3RlbS5HbG9iYWxpemF0aW9uLkN1bHR1cmVJbmZvXTo6Q3VycmVudFVJQ3VsdHVyZS5Ud29MZXR0ZXJJU09MYW5ndWFnZU5hbWUuVG9VcHBlcigpDQokTGFuZyA9IGlmICgkdWlMYW5nIC1lcSAiUEwiKSB7ICJQTCIgfSBlbHNlIHsgIkVOIiB9DQpmb3JlYWNoICgkY2ZnRmlsZSBpbiBAKChKb2luLVBhdGggJEluc3RhbGxEaXIgImFkYl9tb25pdG9yX2NvbmZpZy50eHQiKSwgKEpvaW4tUGF0aCAkU2V0dGluZ3NEaXIgImFkYl9tb25pdG9yX2NvbmZpZy50eHQiKSkpIHsNCiAgICBpZiAoLW5vdCAoVGVzdC1QYXRoIC1MaXRlcmFsUGF0aCAkY2ZnRmlsZSkpIHsgY29udGludWUgfQ0KICAgIGZvcmVhY2ggKCRsbiBpbiAoR2V0LUNvbnRlbnQgLUxpdGVyYWxQYXRoICRjZmdGaWxlIC1FbmNvZGluZyBVVEY4IC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlKSkgew0KICAgICAgICBpZiAoJGxuIC1tYXRjaCAnXlxzKkxhbmd1YWdlXHMqPVxzKihQTHxFTilccyokJykgeyAkTGFuZyA9ICRtYXRjaGVzWzFdLlRvVXBwZXIoKSB9DQogICAgfQ0KfQ0KDQpmdW5jdGlvbiBSZW1vdmUtT3duRmlsZXMoW3N0cmluZ10kZGlyLCBbc3RyaW5nW11dJG5hbWVzKSB7DQogICAgIyBPbmx5IGZpbGVzIGtub3duIGJ5IG5hbWU7IHRoZSBmb2xkZXIgaXRzZWxmIGdvZXMgb25seSB3aGVuIG5vdGhpbmcgZWxzZSBpcyBsZWZ0IGluIGl0Lg0KICAgIGlmICgtbm90IChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRkaXIpKSB7IHJldHVybiB9DQogICAgZm9yZWFjaCAoJG5hbWUgaW4gJG5hbWVzKSB7DQogICAgICAgICRwYXRoID0gSm9pbi1QYXRoICRkaXIgJG5hbWUNCiAgICAgICAgaWYgKFRlc3QtUGF0aCAtTGl0ZXJhbFBhdGggJHBhdGggLVBhdGhUeXBlIExlYWYpIHsgUmVtb3ZlLUl0ZW0gLUxpdGVyYWxQYXRoICRwYXRoIC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSB9DQogICAgfQ0KfQ0KDQpmdW5jdGlvbiBSZW1vdmUtRW1wdHlGb2xkZXIoW3N0cmluZ10kZGlyKSB7DQogICAgaWYgKChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRkaXIpIC1hbmQgQChHZXQtQ2hpbGRJdGVtIC1MaXRlcmFsUGF0aCAkZGlyIC1Gb3JjZSAtRXJyb3JBY3Rpb24gU2lsZW50bHlDb250aW51ZSkuQ291bnQgLWVxIDApIHsNCiAgICAgICAgdHJ5IHsgW1N5c3RlbS5JTy5EaXJlY3RvcnldOjpEZWxldGUoJGRpciwgJGZhbHNlKSB9IGNhdGNoIHsgJG51bGwgPSAkXyB9DQogICAgfQ0KfQ0KDQpmdW5jdGlvbiBSZW1vdmUtU2hvcnRjdXRzKFtzdHJpbmddJGRlc2t0b3AsIFtzdHJpbmddJHN0YXJ0dXAsIFtzdHJpbmddJHByb2dyYW1zKSB7DQogICAgUmVtb3ZlLU93bkZpbGVzICRkZXNrdG9wIEAoIkFEQiBNb25pdG9yLmxuayIpDQogICAgUmVtb3ZlLU93bkZpbGVzICRzdGFydHVwIEAoIkFEQiBNb25pdG9yLmxuayIpDQogICAgJHN0YXJ0TWVudURpciA9IEpvaW4tUGF0aCAkcHJvZ3JhbXMgIkFEQiBNb25pdG9yIg0KICAgIFJlbW92ZS1Pd25GaWxlcyAkc3RhcnRNZW51RGlyIEAoIkFEQiBNb25pdG9yLmxuayIsICJPZGluc3RhbHVqIEFEQiBNb25pdG9yLmxuayIsICJVbmluc3RhbGwgQURCIE1vbml0b3IubG5rIikNCiAgICBSZW1vdmUtRW1wdHlGb2xkZXIgJHN0YXJ0TWVudURpcg0KfQ0KDQokVCA9IGlmICgkTGFuZyAtZXEgIlBMIikgew0KICAgIEB7DQogICAgICAgIFRpdGxlICAgICAgID0gIkRlaW5zdGFsYXRvciBBREIgTW9uaXRvciB2My4wLjAiDQogICAgICAgIENvbmZpcm0gICAgID0gIkN6eSBuYSBwZXdubyBjaGNlc3ogb2RpbnN0YWxvd2HEhyBBREIgTW9uaXRvciB6IGZvbGRlcnU6YHJgbiRJbnN0YWxsRGlyYHJgbmByYG5ab3N0YW7EhSB1c3VuacSZdGUgc2tyw7N0eSAoTWVudSBTdGFydCwgUHVscGl0LCBBdXRvc3RhcnQpLCBwbGlraSBwcm9ncmFtdSwgb3JheiB3cGlzIHcgcHJvZ3JhbWFjaCBXaW5kb3dzLiBOYXJ6xJlkemlhIHpld27EmXRyem5lIHBvem9zdGFuxIUgbmEgZHlza3UuIg0KICAgICAgICBLZWVwQ2ZnICAgICA9ICJDenkgdXN1bsSFxIcgdGFrxbxlIHVzdGF3aWVuaWEgcHJvZ3JhbXUgKGrEmXp5aywgbGltaXQgxYJhZG93YW5pYSwgxZtjaWXFvGtpIG5hcnrEmWR6aSk/YHJgbmByYG5UQUsgPSB1c3XFhCBwcm9ncmFtIGkgdXN0YXdpZW5pYWByYG5OSUUgPSB6YWNob3dhaiB1c3Rhd2llbmlhIG5hIHByenlzesWCb8WbxIciDQogICAgICAgIENvbmZpcm1Db3B5ID0gIlVzdW7EhcSHIHTEmSBrb3BpxJkgQURCIE1vbml0b3I/YHJgbiRJbnN0YWxsRGlyYHJgbmByYG5aYWluc3RhbG93YW55IHByb2dyYW0sIGplZ28gc2tyw7N0eSBpIHVzdGF3aWVuaWEgem9zdGFuxIUgYmV6IHptaWFuLiBOYXJ6xJlkemlhIHpld27EmXRyem5lIHBvem9zdGFuxIUgbmEgZHlza3UuIg0KICAgICAgICBTdGlsbE9mZiAgICA9ICJXZWTFgnVnIHphcGlzdSBwcm9ncmFtdSDFgmFkb3dhbmllIHRlbGVmb251IGplc3QgbmFkYWwgd3N0cnp5bWFuZS5gcmBuYHJgbk5hamxlcGllaiB1cnVjaG9tIEFEQiBNb25pdG9yIGkgd3liaWVyejogcGFuZWwgLSBCYXRlcmlhIC0gV3puw7N3IMWCYWRvd2FuaWUuYHJgbmByYG5DenkgbWltbyB0byBvZGluc3RhbG93YcSHIHByb2dyYW0gdGVyYXo/Ig0KICAgICAgICBOb3RBcHBEaXIgICA9ICJGb2xkZXI6YHJgbiRJbnN0YWxsRGlyYHJgbm5pZSB3eWdsxIVkYSBuYSBmb2xkZXIgQURCIE1vbml0b3IgKGJyYWsgYWRiX21vbml0b3IucHMxIGx1YiBmb2xkZXIgc3lzdGVtb3d5IC8gZ8WCw7N3bnkgZHlza3UpLmByYG5gcmBuWm9zdGFuxIUgdXN1bmnEmXRlIHR5bGtvIHNrcsOzdHkgaSB3cGlzIHcgcHJvZ3JhbWFjaCBXaW5kb3dzIC0gxbxhZG5lIHBsaWtpIG5pZSB6b3N0YW7EhSBza2Fzb3dhbmUuYHJgbmByYG5Lb250eW51b3dhxIc/Ig0KICAgICAgICBEb25lICAgICAgICA9ICJBREIgTW9uaXRvciB6b3N0YcWCIHBvbXnFm2xuaWUgb2RpbnN0YWxvd2FueS4iDQogICAgICAgIExlZnRvdmVyICAgID0gImByYG5gcmBuRm9sZGVyIHphd2llcmEgaW5uZSBwbGlraSwgd2nEmWMgbmllIHpvc3RhxYIgdXN1bmnEmXR5OmByYG4kSW5zdGFsbERpciINCiAgICB9DQp9IGVsc2Ugew0KICAgIEB7DQogICAgICAgIFRpdGxlICAgICAgID0gIkFEQiBNb25pdG9yIHYzLjAuMCBVbmluc3RhbGxlciINCiAgICAgICAgQ29uZmlybSAgICAgPSAiQXJlIHlvdSBzdXJlIHlvdSB3YW50IHRvIHVuaW5zdGFsbCBBREIgTW9uaXRvciBmcm9tOmByYG4kSW5zdGFsbERpcmByYG5gcmBuVGhpcyB3aWxsIHJlbW92ZSBTdGFydCBNZW51LCBEZXNrdG9wLCBTdGFydHVwIHNob3J0Y3V0cywgdGhlIHByb2dyYW0gZmlsZXMsIGFuZCB0aGUgV2luZG93cyBBcHBzIGVudHJ5LiBFeHRlcm5hbCB0b29scyB3aWxsIGJlIHByZXNlcnZlZC4iDQogICAgICAgIEtlZXBDZmcgICAgID0gIkRvIHlvdSBhbHNvIHdhbnQgdG8gZGVsZXRlIHRoZSBzZXR0aW5ncyAobGFuZ3VhZ2UsIGNoYXJnZSBsaW1pdCwgdG9vbCBwYXRocyk/YHJgbmByYG5ZRVMgPSBkZWxldGUgdGhlIHByb2dyYW0gYW5kIGl0cyBzZXR0aW5nc2ByYG5OTyA9IGtlZXAgdGhlIHNldHRpbmdzIGZvciBsYXRlciINCiAgICAgICAgQ29uZmlybUNvcHkgPSAiUmVtb3ZlIHRoaXMgY29weSBvZiBBREIgTW9uaXRvcj9gcmBuJEluc3RhbGxEaXJgcmBuYHJgblRoZSBpbnN0YWxsZWQgcHJvZ3JhbSwgaXRzIHNob3J0Y3V0cyBhbmQgaXRzIHNldHRpbmdzIHN0YXkgYXMgdGhleSBhcmUuIEV4dGVybmFsIHRvb2xzIHdpbGwgYmUgcHJlc2VydmVkLiINCiAgICAgICAgU3RpbGxPZmYgICAgPSAiQWNjb3JkaW5nIHRvIHRoZSBwcm9ncmFtLCBjaGFyZ2luZyBvZiB0aGUgcGhvbmUgaXMgc3RpbGwgcGF1c2VkLmByYG5gcmBuQmV0dGVyIHN0YXJ0IEFEQiBNb25pdG9yIGFuZCBjaG9vc2U6IHBhbmVsIC0gQmF0dGVyeSAtIFJlc3VtZSBjaGFyZ2luZy5gcmBuYHJgblVuaW5zdGFsbCB0aGUgcHJvZ3JhbSBub3cgYW55d2F5PyINCiAgICAgICAgTm90QXBwRGlyICAgPSAiVGhlIGZvbGRlcjpgcmBuJEluc3RhbGxEaXJgcmBuZG9lcyBub3QgbG9vayBsaWtlIGFuIEFEQiBNb25pdG9yIGZvbGRlciAobm8gYWRiX21vbml0b3IucHMxLCBvciBhIHN5c3RlbSAvIGRyaXZlIHJvb3QgZm9sZGVyKS5gcmBuYHJgbk9ubHkgc2hvcnRjdXRzIGFuZCB0aGUgV2luZG93cyBBcHBzIGVudHJ5IHdpbGwgYmUgcmVtb3ZlZCAtIG5vIGZpbGVzIHdpbGwgYmUgZGVsZXRlZC5gcmBuYHJgbkNvbnRpbnVlPyINCiAgICAgICAgRG9uZSAgICAgICAgPSAiQURCIE1vbml0b3IgaGFzIGJlZW4gdW5pbnN0YWxsZWQgc3VjY2Vzc2Z1bGx5LiINCiAgICAgICAgTGVmdG92ZXIgICAgPSAiYHJgbmByYG5UaGUgZm9sZGVyIGNvbnRhaW5zIG90aGVyIGZpbGVzLCBzbyBpdCB3YXMga2VwdDpgcmBuJEluc3RhbGxEaXIiDQogICAgfQ0KfQ0KDQokeWVzTm8gPSBbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveEJ1dHRvbnNdOjpZZXNObw0KJHFJY29uID0gW1N5c3RlbS5XaW5kb3dzLkZvcm1zLk1lc3NhZ2VCb3hJY29uXTo6UXVlc3Rpb24NCmlmICgkYXBwRGlyT2spIHsNCiAgICAkYW5zID0gW1N5c3RlbS5XaW5kb3dzLkZvcm1zLk1lc3NhZ2VCb3hdOjpTaG93KCQoaWYgKCRJc0luc3RhbGxlZCkgeyAkVC5Db25maXJtIH0gZWxzZSB7ICRULkNvbmZpcm1Db3B5IH0pLCAkVC5UaXRsZSwgJHllc05vLCAkcUljb24pDQp9IGVsc2Ugew0KICAgICRhbnMgPSBbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveF06OlNob3coJFQuTm90QXBwRGlyLCAkVC5UaXRsZSwgJHllc05vLCBbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveEljb25dOjpXYXJuaW5nKQ0KfQ0KaWYgKCRhbnMgLW5lIFtTeXN0ZW0uV2luZG93cy5Gb3Jtcy5EaWFsb2dSZXN1bHRdOjpZZXMpIHsgZXhpdCAwIH0NCg0KJHJlbW92ZUFsbCA9ICRmYWxzZQ0KaWYgKCRhcHBEaXJPaykgew0KICAgICRkZWxDZmcgPSBbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveF06OlNob3coJFQuS2VlcENmZywgJFQuVGl0bGUsICR5ZXNObywgJHFJY29uKQ0KICAgICRyZW1vdmVBbGwgPSAoJGRlbENmZyAtZXEgW1N5c3RlbS5XaW5kb3dzLkZvcm1zLkRpYWxvZ1Jlc3VsdF06OlllcykNCn0NCg0KIyBOZXZlciBraWxsIGEgcnVubmluZyBtb25pdG9yIG9yIGRpc2NhcmQgYSBwZW5kaW5nIHBvd2VyIHJlY292ZXJ5Lg0KaWYgKCRhcHBEaXJPaykgew0KICAgICRydW5uaW5nID0gJG51bGwNCiAgICBpZiAoW1RocmVhZGluZy5NdXRleF06OlRyeU9wZW5FeGlzdGluZygnTG9jYWxcQURCTW9uaXRvclRyYXlBcHAnLFtyZWZdJHJ1bm5pbmcpKSB7DQogICAgICAgICRydW5uaW5nLkRpc3Bvc2UoKQ0KICAgICAgICAkbXNnID0gaWYgKCRMYW5nIC1lcSAnUEwnKSB7ICdaYW1rbmlqIEFEQiBNb25pdG9yIHogbWVudSB6YXNvYm5pa2EgaSBzcHLDs2J1aiBwb25vd25pZS4nIH0gZWxzZSB7ICdFeGl0IEFEQiBNb25pdG9yIGZyb20gdGhlIHRyYXkgYW5kIHJldHJ5LicgfQ0KICAgICAgICBbdm9pZF1bV2luZG93cy5Gb3Jtcy5NZXNzYWdlQm94XTo6U2hvdygkbXNnLCdBREIgTW9uaXRvcicpDQogICAgICAgIGV4aXQgMQ0KICAgIH0NCiAgICBmb3JlYWNoICgkZGlyIGluICQoJEluc3RhbGxEaXI7IGlmICgkSXNJbnN0YWxsZWQpIHsgJFNldHRpbmdzRGlyIH0pKSB7DQogICAgICAgICRyZWNvdmVyeSA9IEpvaW4tUGF0aCAkZGlyICdjaGFyZ2luZy1yZWNvdmVyeS5qc29uJw0KICAgICAgICBpZiAoLW5vdCBbSU8uRmlsZV06OkV4aXN0cygkcmVjb3ZlcnkpIC1vciBbSU8uRmlsZV06OlJlYWRBbGxUZXh0KCRyZWNvdmVyeSkuVHJpbSgpIC1lcSAnW10nKSB7IGNvbnRpbnVlIH0NCiAgICAgICAgIyAiTm8iIGlzIHRoZSBkZWZhdWx0IGFuc3dlcjsgIlllcyIgaXMgdGhlIHdheSBvdXQgd2hlbiB0aGUgbm90ZSBpcyB3cm9uZy4NCiAgICAgICAgJHN0aWxsID0gW1dpbmRvd3MuRm9ybXMuTWVzc2FnZUJveF06OlNob3coJFQuU3RpbGxPZmYsICRULlRpdGxlLCAkeWVzTm8sIFtXaW5kb3dzLkZvcm1zLk1lc3NhZ2VCb3hJY29uXTo6V2FybmluZywgW1dpbmRvd3MuRm9ybXMuTWVzc2FnZUJveERlZmF1bHRCdXR0b25dOjpCdXR0b24yKQ0KICAgICAgICBpZiAoJHN0aWxsIC1uZSBbV2luZG93cy5Gb3Jtcy5EaWFsb2dSZXN1bHRdOjpZZXMpIHsgZXhpdCAxIH0NCiAgICAgICAgYnJlYWsNCiAgICB9DQp9DQoNCiMgMi4gU2hvcnRjdXRzLCB0aGUgZW50cnkgaW4gdGhlIFdpbmRvd3MgcHJvZ3JhbSBsaXN0IGFuZCB0aGUgbmFtZSB1c2VkIGZvciBub3RpZmljYXRpb25zDQppZiAoJElzSW5zdGFsbGVkKSB7DQogICAgUmVtb3ZlLVNob3J0Y3V0cyAoW0Vudmlyb25tZW50XTo6R2V0Rm9sZGVyUGF0aCgiRGVza3RvcCIpKSAoW0Vudmlyb25tZW50XTo6R2V0Rm9sZGVyUGF0aCgiU3RhcnR1cCIpKSAoW0Vudmlyb25tZW50XTo6R2V0Rm9sZGVyUGF0aCgiUHJvZ3JhbXMiKSkNCiAgICBmb3JlYWNoICgka2V5IGluICRyZWdQYXRoLCAiSEtDVTpcU29mdHdhcmVcQ2xhc3Nlc1xBcHBVc2VyTW9kZWxJZFxBREJNb25pdG9yLlRyYXkiKSB7DQogICAgICAgIGlmIChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRrZXkpIHsgUmVtb3ZlLUl0ZW0gLUxpdGVyYWxQYXRoICRrZXkgLVJlY3Vyc2UgLUZvcmNlIC1FcnJvckFjdGlvbiBTaWxlbnRseUNvbnRpbnVlIH0NCiAgICB9DQp9DQoNCiMgMy4gU2V0dGluZ3MgYW5kIHByb2dyYW0gZGF0YSBvdXRzaWRlIHRoZSBwcm9ncmFtIGZvbGRlciAoQURCTW9uaXRvcl9kYXRhOiB1cCB0byAyLjguMCwgcmVhZC1vbmx5IHByb2dyYW0gZm9sZGVyKQ0KJGRhdGFGaWxlcyA9IEAoInVhZF9saXN0cy5qc29uIiwgImFwcF9uYW1lcy5qc29uIiwgImFkYl9tb25pdG9yX2RlYnVnLmxvZyIsICJhZGJfbW9uaXRvcl9kZWJ1Zy5sb2cuMSIpDQokc2V0dGluZ3NGaWxlcyA9IEAoImFkYl9tb25pdG9yX2NvbmZpZy50eHQiLCAiYWRiX21vbml0b3JfY29uZmlnLnR4dC5kYW1hZ2VkIiwgImFkYl9wYXRoLnR4dCIsICJzY3JjcHlfcGF0aC50eHQiLCAiZmZtcGVnX3BhdGgudHh0IiwNCiAgICAgICAgICAgICAgICAgICAiZ25pcmVodGV0X3BhdGgudHh0IiwgImFhcHQyX3BhdGgudHh0IiwgImJ1bmRsZXRvb2xfcGF0aC50eHQiLCAiY2hhcmdpbmctcmVjb3ZlcnkuanNvbiIpDQpmb3JlYWNoICgkZGlyIGluICQoaWYgKCRJc0luc3RhbGxlZCkgeyAkU2V0dGluZ3NEaXI7IEpvaW4tUGF0aCAkZW52OkxPQ0FMQVBQREFUQSAiQURCTW9uaXRvcl9kYXRhIiB9KSkgew0KICAgIFJlbW92ZS1Pd25GaWxlcyAkZGlyICRkYXRhRmlsZXMNCiAgICBpZiAoJHJlbW92ZUFsbCkgeyBSZW1vdmUtT3duRmlsZXMgJGRpciAkc2V0dGluZ3NGaWxlcyB9DQogICAgUmVtb3ZlLUVtcHR5Rm9sZGVyICRkaXINCn0NCg0KIyA0LiBSZW1vdmUgT05MWSBmaWxlcyB0aGF0IGJlbG9uZyB0byBBREIgTW9uaXRvciAobm8gYmxpbmQgInJtZGlyIC9zIiBvZiB0aGUgd2hvbGUgZm9sZGVyKQ0KJGRlbGF5ZWRDbWQgPSAkbnVsbA0KJGxlZnRvdmVyID0gJGZhbHNlDQppZiAoJGFwcERpck9rKSB7DQogICAgJGl0ZW1zID0gQCgiYWRiX21vbml0b3IucHMxIiwgIkFEQl9Nb25pdG9yLmV4ZSIsICJjaGFyZ2luZy1yZWNvdmVyeS5qc29uIiwgIklOU1RSVUtDSkEudHh0IiwgIlJFQURNRV9FTi50eHQiLCAiQ0hBTkdFTE9HLm1kIiwgIlN0YXJ0X0FEQl9Nb25pdG9yLmJhdCIpICsgJGRhdGFGaWxlcw0KICAgIGlmICgkcmVtb3ZlQWxsKSB7ICRpdGVtcyArPSAkc2V0dGluZ3NGaWxlcyB9DQogICAgJGljb25zRGlyID0gSm9pbi1QYXRoICRJbnN0YWxsRGlyICdpY29ucycNCiAgICBpZiAoW0lPLkRpcmVjdG9yeV06OkV4aXN0cygkaWNvbnNEaXIpIC1hbmQgLW5vdCAoW0lPLkZpbGVdOjpHZXRBdHRyaWJ1dGVzKCRpY29uc0RpcikgLWJhbmQgW0lPLkZpbGVBdHRyaWJ1dGVzXTo6UmVwYXJzZVBvaW50KSkgew0KICAgICAgICBmb3JlYWNoICgkbmFtZSBpbiAnY29ubmVjdGVkLWVycm9yLmljbycsJ3VzYi1jb25uZWN0ZWQtMjU2LmljbycsJ3VzYi1kaXNjb25uZWN0ZWQtMjU2LmljbycsJ3VzYi1kaXNjb25uZWN0ZWQtMjU2XzIuaWNvJykgew0KICAgICAgICAgICAgJGl0ZW1zICs9ICJpY29uc1wkbmFtZSINCiAgICAgICAgfQ0KICAgIH0NCiAgICBSZW1vdmUtT3duRmlsZXMgJEluc3RhbGxEaXIgKCRpdGVtcyArICJ0b29sc1xSRUFETUVfVE9PTFMudHh0IikNCiAgICBSZW1vdmUtRW1wdHlGb2xkZXIgJGljb25zRGlyDQogICAgUmVtb3ZlLUVtcHR5Rm9sZGVyIChKb2luLVBhdGggJEluc3RhbGxEaXIgJ3Rvb2xzJykNCiAgICAkc2VsZlVuaW5zdCA9IEpvaW4tUGF0aCAkSW5zdGFsbERpciAiVW5pbnN0YWxsX0FEQl9Nb25pdG9yLmJhdCINCiAgICAkb3RoZXJzID0gQChHZXQtQ2hpbGRJdGVtIC1MaXRlcmFsUGF0aCAkSW5zdGFsbERpciAtRm9yY2UgLUVycm9yQWN0aW9uIFNpbGVudGx5Q29udGludWUgfCBXaGVyZS1PYmplY3QgeyAkXy5OYW1lIC1uZSAiVW5pbnN0YWxsX0FEQl9Nb25pdG9yLmJhdCIgfSkNCiAgICBpZiAoJG90aGVycy5Db3VudCAtZ3QgMCAtYW5kICRyZW1vdmVBbGwpIHsgJGxlZnRvdmVyID0gJHRydWUgfQ0KICAgIGlmIChUZXN0LVBhdGggLUxpdGVyYWxQYXRoICRzZWxmVW5pbnN0KSB7DQogICAgICAgICMgInJkIiBXSVRIT1VUIC9zIHJlbW92ZXMgdGhlIGZvbGRlciBvbmx5IGlmIGl0IGlzIGVtcHR5IGFmdGVyIGRlbGV0aW5nIHRoaXMgLmJhdA0KICAgICAgICAkZGVsYXllZENtZCA9ICIvZCAvcyAvYyBgInBpbmcgLW4gMyAxMjcuMC4wLjEgPm51bCAmIGRlbCAvZiAvcSBgIiRzZWxmVW5pbnN0YCIgJiByZCBgIiRJbnN0YWxsRGlyYCIgMj5udWxgIiINCiAgICB9IGVsc2VpZiAoJG90aGVycy5Db3VudCAtZXEgMCkgew0KICAgICAgICB0cnkgeyBbU3lzdGVtLklPLkRpcmVjdG9yeV06OkRlbGV0ZSgkSW5zdGFsbERpciwgJGZhbHNlKSB9IGNhdGNoIHsgJG51bGwgPSAkXyB9DQogICAgfQ0KfQ0KDQokZG9uZVRleHQgPSAkVC5Eb25lDQppZiAoJGxlZnRvdmVyKSB7ICRkb25lVGV4dCArPSAkVC5MZWZ0b3ZlciB9DQpbU3lzdGVtLldpbmRvd3MuRm9ybXMuTWVzc2FnZUJveF06OlNob3coJGRvbmVUZXh0LCAkVC5UaXRsZSwgW1N5c3RlbS5XaW5kb3dzLkZvcm1zLk1lc3NhZ2VCb3hCdXR0b25zXTo6T0ssIFtTeXN0ZW0uV2luZG93cy5Gb3Jtcy5NZXNzYWdlQm94SWNvbl06OkluZm9ybWF0aW9uKSB8IE91dC1OdWxsDQoNCiMgU2NoZWR1bGUgZGVsYXllZCBzZWxmLXJlbW92YWwgQUZURVIgdGhlIE1lc3NhZ2VCb3ggY2xvc2VzIHNvIG5vIGhhbmRsZSBsb2NrcyAkSW5zdGFsbERpcg0KaWYgKCRkZWxheWVkQ21kKSB7DQogICAgU3RhcnQtUHJvY2VzcyAiY21kLmV4ZSIgLVdvcmtpbmdEaXJlY3RvcnkgJGVudjpURU1QIC1Bcmd1bWVudExpc3QgJGRlbGF5ZWRDbWQgLVdpbmRvd1N0eWxlIEhpZGRlbg0KfQ0K"
$ShortcutIcoBase64   = "AAABAAQAEBAAAAAAIAAJAgAARgAAACAgAAAAACAAZAQAAE8CAAAwMAAAAAAgAJsGAACzBgAAQEAAAAAAIADDCAAATg0AAIlQTkcNChoKAAAADUlIRFIAAAAQAAAAEAgGAAAAH/P/YQAAAdBJREFUeJxl0ztrVEEUB/DfzL27iXmQJkX8CvopJIkRxE7EQlFBBLETwULiujZWdvaJIIiCYCGowdLSVg0K6VQQDDEb87p751rkZrObDEwxw/m/zpwJ4KXMBaV5pwx5r9IQUdU7okSusOOCttf7mFz/yjWVkmjWP2sy46KgsK5hDG9VhvohcYAgaUjWBGumzIi+2/XZlBmZjmRVlA9qDhJkok2l8ybdteqHYZsmPfLHJLaEQdFBgqgSTAie+umjyic7Sj+dwzfBFWkAcYiAdQyZtyz42nf/BrQ1JX/7AQG0RF8EJz2Ru6Frue5Pv15X7qTCM1xH0paCllxbV8tF457bUGrIerCq9tlARzIm6rimbVFLHv2qXXBCKaFSKBWSXYVMZduSjquiJEk4cdC2gzBl7xxqB7mga9uOS0q/RZkkqpRHCaqek6CyiWhErnDLhF0Nr2qHhF7toUHay5spzOGGjg8eWrDlhaZjku4B9GiEqiZJmu6pLHhg1n03jZqzrduLtl97iCATJV2FEWfwTstp0WM7Ul1b2Xva3vzkjtdsyYooCpo2VJqmMa1r7ycGJEEmYOVAd9/QbcMmLMqcVdZWq1679uCZUmnJqMvu2BT4D/1yolAKYqwYAAAAAElFTkSuQmCCiVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEK0lEQVR4nKXXTYhbVRQH8N+9L8l8tZ1SEWxF8QMRP7CIIIIgFAXdiG7qXhDqRlwoiopN0kJFl7oQRcWNmypCFwriwoUoblwpitVFF2JRBD87k+Tl3euiLzPJTGYmU0945OXm3HP+59x7/vfcYJq0NXQNdbxg3nN6yql6O8mcpr73dBxbs7lBGtsaCOZES2Bxl85XEXeeuT2ALAvgdxe8jiQLglxrpPo7TsyLkuyY4JCsunQAI9PZH7qO76g7Lh0PKxwaA3uJAEYwnrJkvwN6Whqypr7Sr6DpcoUFPQxVrvaL84pZDO+0BBcXIMj2yCofmXeDiNJXuo6AttdFDyhknPeLW1HVs/8HgM2AWmjV782x8aaw9ru1G5Nx23/DhhiCZQuiBRH7xsb3WhDNi4L9/p0l9osy2xLA37Jlb1lxsIb905jmB1acVcr40x7lJvCXBGBkJAuGko4Xp+p1vbpprCNuv/93BhCML1Ffoa3lnGif7IDsu7rG7xN9W+uOj68HsWU2pgM4L7hIQ/16avKmlS2hvj+FbG6RBCQDZIemg5gGIHjD0JsIbjBAcFDbx4JqYl9sJ9m1BoiuclThmJI6sAlnG523BbQEp7U8aCAJ4u6KizrupCmqfOYfD1l0QUceZ8fJMmwrdCXBs/Z60MCQejP1VDs+faWevr6hLCMqDS05YskJXcn7kz7DhvesrSH4XtN19SG8PVeMJMsaghb6qNasJwUqv8mu17VibCnimIGRLMqWJXHm9SZpCSpnrTgp+1dRgyJIIvZqWt7ga2p0kdlqeA16kGWV7FFdxyX3C4Ybttx6WXfWA5ue3hlZrJbKvELfKV1f1pBuEhXUpTiyWm62u7kM5wW9LQEkxoglq8xpWPG16IS2iGs0vKpCFncKZbYNNnLeEOt+KNfmLxJN4VFdla6EtzQsqqRZMjk7gDnR0FlJqSFIhhYUSm3HfYPsuCctOqJvKMzWkMwCIGli4EPZYdFRwcAeTRd8gVdkwQk3anpJX8VszmcDkNdS/Z6unrYz+h5R+RmP6cg6guRtDQv1qTDzJp4lA1EpaXpH213gpDN+c1jXD4Isecaiu3eT+q0B9Ca5WhDq7m5Z00dedAfY52/Qdps5Xau7S/3WABgx2LoEQanCAS2faLtT19BpUfCuqFXfELZLfdbcTG+beWBBtjpBICMQhYGk5TKFT3U87jv3mHe7VdUMqc91y7bB7OR79oQ5l/lRw5X1TW4yS1lW1D1wwqC+K23tNteH0Z96rvWyv8ZvV3FC9bTCa/r41LwoGVKTzugJgiTpGypVWzhf189KC4LgMy/7y1HF1v3A0frul73ggu8taYlCzX+jj3qkISjWiHnyCWvzFrWsOqf0tCy4efuOyFp62q7QdEp2r2RR0hTEqXM2Jz0Jhgqrgs+Vntd1bsPFFvwH3dZ9sjSArSUAAAAASUVORK5CYIKJUE5HDQoaCgAAAA1JSERSAAAAMAAAADAIBgAAAFcC+YcAAAZiSURBVHicvdlNjBxHFQfwX3X37M46whEmh9gSEhLfNkERJEIQwoUvhRy4YMMZBwdFQUGKQJBg94xNIgIiIiQXrGCuyD5xwaeAECAiEvEhIisIIRIQ3hM4cWLP7sx0F4fuGe9652Png/xXo9H2VFXXv96/Xr1XL9gNcom2UsvPrPiorr4o3VXf3SIoJVKldW9yuwd1EBAndctmekn0Zql9AhKUc093O0L9naLUc3n4ZCpmIxD0laKoQGZlpt7jxqSLUqGUoD9L99kIVK8LgkR0VdezM/bfiSjiNom9w/FnwKwEEhGJROGfWj4+Y//RyP1G5g7F7F1nJbAViWMaPqH0a5l91222CwoH62cXBAdHbPoDoouKRRzCIgS4pHREwa7WbnybfLKnmYTFLHBOKXebVV+2qY9EEOtd8ojjXgaPeouuk4JGrflSU2bTT+WeUfm0N4RA2LJWAx/9Hjc4CkMhJNj0NDWBwl4N92nUPQrswaa/8cYS2IloU0ffpkKQIkoEyTZ3WOq5om+1tkChIxN1Fn394gSqVU+o/VP1HZQ73GGy5feqbZjNZY7C7kzXGgpnZ/tCJpNINWQSmVQmEbe0zQTB2vD3xIpMYgkLuAwJXdb1slJPKRVEhUS2RR6FnuivelYEUVTqaoguYfvO+j8T2GrywmGpxHnr3u19WyKji4KH9Dxc//8tF/3ILS4K9teTfUHiznqfxHmOsHkIxBGabSuxOeL59p736u1o89RMbx+JxSVUYbA5t+L6/3eSLy0kH2aPRq9NIgpulskF61ukMQtOC3JxpGV3id0SCPJ6+1170vfkCOnMg3yHvJI6iZq6KNMJVIFBtUFbGqAUcbOWJ7aRmhXXkqJ3KOrzg0TbVZQOS52bvMEnm66afJTbJ/Gk4LAorc9amnNPfTs2DYhEiVLwcxu+4hEvD9PZmQlEQUvQdKOeX1hzq9drSoMWu4tCd4N0OJcoukGw4SWFO7X8W0sYR2L8SXykZr7pcWtu9ZrudUd/UElwGZ+wZdTgdV1Nb1Nt84kSHW2Bgdke9nYrXlRlYjOne2NR+Z3C1pXfiUIm1fMhbb8ftx/GWaB63vAxqzKx9tjLwCCMa9YR0vi7jVhnD58EB0e/f1owd9OSpj2YUpSJoldtOCvqWJFM8GRB4qZJQ04jsKyTukJQyASlL2n5vL4P6/lj/ZZxlpg4h8kElnn7ViqsyWz4iZPOyTV925+VPqccSnSUJSbOcTKBJSQcNUorEhtewlflEgfqDRl8VmN4pI163wIEloNY52dB3z3aLluXulfPSe+VelSfbQnQDJim8WQJNqikc8UTTnlGLnNIab9E6WmrmjaG+fTMWI4FqoRklH5LDZmOF+31TbnEuuCIQvQ1az5iU3/eybMogVgn6E1pHTXFbb9WLaK+ezyoY13qtJ6TbtHQtjE8zObG/ASiKBUkgg3nRVc0hNqjUEkn1fU9p/zWMQ2XlHKZ0o+lVuuWC4l0fgLVvUNUOKrtMwp3i16tD6aeFZmOv7jkhMP1KlehwEP2uF13MeksRiAqrEr0fEPbGbmmU36l6y7RK1Y0lLqiL9ZJz0A6H9RwXGdx6SxGYHDkJA6AdYVjGk75na5PSb2i67vanndMA4XcitIZiWwZ0lmMAKlNpaYHnHDcaT37RWelTnnOaz7gRo8Oc91KOietef+ypDPA5HMgTkwYEx2FPU7KXdH2uFxWh+L/AG+tpXPcHRq+vkzp7I7AtCuPKLGh0PR9ub62H9YkKpxDbo/EmTosWV5OUWOxc6Dy/YmuQtMTTnhAu64T/FfDOYXoMWvepVc/nxVTLg2mWWB6zhvqCm9XYc0PtDS1PIa+4+6y6n4dffNLZ2IxdzKBYpdJ+zUSpVXfkXsn/iRo1WXZxLzSSSaXXadZ4IoplfItbaviUuWdjtZVmqrqO39YHpWuTmowmsCF4aT/oDesy+8WSR1dDoKN+SY/CMJ5HhwavZDjB88lDgle8Kw1t+noS5acYo5DVFiR6nlJdEhLZ3hrdB3Gr+yFYdh7n0LXqkwliLI+HwalosU/2/+KuopDcJ+2q46MvP2eQuCcQi5xynM67hb9S7MuJ2WCrI5El/EZjNcQNKX4j44vyJ2fdj86XZ+DAR6y3x73iz6tsA8N1R6qinfzXJFXbrpUWbYndRm/tOEpj/i7s9K6kD4W/wO44kpmm1kNdwAAAABJRU5ErkJggolQTkcNChoKAAAADUlIRFIAAABAAAAAQAgGAAAAqmlx3gAACIpJREFUeJzV21+MXFUdB/DPvXdmp9NCEcQoJPiA+EArwUR9QUVMqqgJISG0CQn4YCAYESESBSl2ZgCLxKgBDEmTvggxhG0ixpiYEGPkBTEmPoBAYhQi/4ryH6G7O3PvPT7cM9Nt98/M7t4p5dvsdvfO2d/53d/5nt/5/X7nnMRaESQSwU1OtsmjEluV8emxRymTKV2m4xGzMrsUaxHQ2EDnqeAMDVvgPXn9oHqDvk3rFbERA5AYKIT4LxGI36eHIdeqvkqFVLn+PjdmgCCRSpRIomLplLkQDF/eol7XjY0Z4GgEhdJbtco8EqXgJKlmXTxbvwFOlBqMrF9qygw8LfgCWJBo1TodUuQSB8zYYV5Rh+OtlwGJXNfrtco8Gnv06xRX9xRIhDgqF8hcswIDnhR0j/qsK7F9zIjuVOrW62PqNQCLV4HcI6u06y15svp06UjtEnTWr9pyqN8AQ3ScKbMFpSKOWiYgNe9Vex10OHoI9vqg3OlL2mcSfX3b/Wsaaq7fADOSRU5wiCR+BYn7ZD5rIJfIQCm3SVPpblynE5/35BZcoe3n5g0kUa9CGRfaZ/zZOZirO+JcvwH6YxUZqpoajnSIUUJY4W+TUZvh52kMvNN16zkGUxMcEWKYFI76eW3tpxhdTs8HVBiuCsno99WzhuSoNuPabxjrZ0Bz+sodC2zMB6w0lyEIRAqHEYWrZ8tROomfhVG0f7h9eD9OgcSMhlSxKD0qNTUQNJfVpSGVSUe8DDIN5FrTUrNuAxweveBKc05SxsWMqoLwtgZeAN1YvOgheMDb/op8tLymglwqM2erQZRbKxvWboDuKBsfLlHLo+fxsbIW/3XPS3hpxbad6axY05sCO2OQsxy2CXrKI54FiV0rvOS296MPODB2zT8SFRtWrudNiQHrF7o0DH5fYv0MaEjkSyLzRCfKPChxWs0FkY7yeMkFEg2ZfMnzXG+Zp3ViuYJIKRMkDqxd3HoMMCxNvTF6ksSonQ/r+PY6ZI5HNfIlzlJwBBNSb0mEmF2uaV9gbXTqSPWUbrDFVh2p7yoWZXspZtYkce3os2j9KDUkSveZc6M7/MdOmQOTG2FyAwxf/hZna3nQjHPMLSpQV1jdk9eBqkSSLPo9aEvkXjBwhZ4/jXSdAJMZoBIY3Oajgkc1nR4LF8uFtO8Fcg0NvGvgfD1/m9QIa1sGB/ZrHXcvDw25XGqLxP06NsWi69gBHm+AWZmeUseXbLLDIcVx9vJDNMzLtW3D5Yuc4qqYnAGJK6TTrc6sgMkjykSiEPB1RqvGmD8Z/3mIYejjZmw3UJp+Ke0wmsQ8cHy/IbrI0utazvIDb4y281fAZC+yVQtbJ/OrteAw0wb+LghmpMKYFWaYp9L2jq0wbiNlMgO8LRvN+9WqQHUhKLUkSjfpOgfnyf1FW2YCWiMzYZA3jlKL2411KLUgKGySmfewW90Zl7PHPOF8fQ9oSo2LNUqp1mSDOxkD2hvfh58QVWQ38KbgqhHb9mk6oK/wfblCpffKjjFFv04DMOXq/AilplTuO3qecyAGMy+Nev6GGZkQj2SsjOqoxgQ4dt58HIJCW8OcA251v46GXQo7ZXpyHZ/UtNsgbpfVhMmywbmpT4FSQ2reQTOuictuNco7sUPTQfulZgwUdRpgMkELU94ECULM6r5lt1dsl8Toszr29oLd2j6lv2ijtSZMe2tsPILCZpl3/NJtfhOpny+i/qc13GxeYQor0TQNUKp2dbJVpk/l9OY9L3X9Eup/REtiv1RTEcsgNWNaTrCUSbU1ZKvG5MMN86v1vLmE+qfoaDvXQG5KcUj9BggKM1KFF8y5V+E1zWXC2MrrZxbs0/H7Zbz+eZpunBb1h6jbAKWWTOFpA+frukbmiwrPx/W7GLVrysx7xmbf05HqKkaBz0+1JfZLYv45RQdcpwFKmUTuWbmv+JFn3aVljycUdig8ryVTFVRDnBhXudH/PBUztm6s571lr7azI/WnGqvUa4CWxMDP9DznWi3XWdDR0PMPhR1y/9bQ0JLpu0vPH83Gl54dUf8CM66fNvWHqNMAqb5gxpU6TnWPhZjI5CMjHLJD6UULnsHNdsrsjIftnxTc6USJ/TBt6h9Wuk5ZfUHTuVIPucGW6NErI8zK/Ng/Lfi80sV6DtkWM4xuLLsd8hNtH9MfJTxTR71xQCo1L7fJ52z1ax0X6RogtUsRjfFsbF0tedUlh9wPfdWMq80ppMco9TapAT6gND9xPajhkNwWXzZnVtel8SBEOmIERj8/KbjDyfr2xcMPx3TTdTqRYKphTq7tYvMetMsus7Gmd2Stvpoee9xtizNixfmYjX6lwPRQGWGTS3zC7Ci3HzKgcoy5jku1XW6u5kQnm6x6MWk6XB1aXDs5h0y4xFMecq2dehZcq6Wrb+A0qXsVtVeahyfUxmKyTjdPLnAZNLwr13aRU/1OxynusSARzNhnxocM4pmjuhAm13d1BgxH/L9KJ8Z9/2QdjirVcEihbYc5j+l6UPAZTRdaUE5h3pcW6mTACQaGZZH1IpE5pNT0cW23aLlQv+aRr/qpbrOdYA6WXMw4CuM6D3Ht7guelx5xinPtSKVypTm5fj13fo5CiDq+bOA1jOXqJNZP4/ffxtx+o7XhVDX1prHclfEM88N6+mZlxug73gDdWImZd795r2qMqjbHG6pdwAUDqV+gups0BuMNkAhmpe7wisL1moZXJY8fI1ReP7dZpnCrPZ6OhZUN7w4fxvBi8h67bXG7AbFEvfi4ylJ5G53ly43h4i2aakc408Y79un55lrOCa1NvaHgrstkbpc5c8nh9nHKrwfL3Uwa/l/tFL6scIeOu0fHeSbsfe3jMzTCTU7WdpnE1xROV12jasQKf3Xfa3igeiM4HNSUEgXy+NWXekXiD+b8yl4vruVw1BD/Bw0q/uV5Gn0zAAAAAElFTkSuQmCC"
$ReadmeToolsBase64   = "77u/PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT0NCiAgQURCIE1PTklUT1IgMy4wLjAgLSBGT0xERVIgTkFSWsSYRFpJIC8gVE9PTFMgRk9MREVSICh0b29sc1wpDQo9PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PT09PQ0KDQpbUExdDQotLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLQ0KUHJvZ3JhbSBuYWpwaWVydyBzenVrYSBuYXJ6xJlkemkgdHV0YWosIGEgZG9waWVybyBwb3RlbSB3IHN5c3RlbWllLiBEemnEmWtpIHRlbXUNCndlcnNqYSBwcnplbm/Fm25hIG1hIHdzenlzdGtvIHcgamVkbnltIGZvbGRlcnplLiBXeW1hZ2FuZSBqZXN0IHR5bGtvIGFkYi5leGUuDQoNCiAgdG9vbHNcYWRiXCAgICAgICAgIGFkYi5leGUsIEFkYldpbkFwaS5kbGwsIEFkYldpblVzYkFwaS5kbGwNCiAgICAgICAgICAgICAgICAgICAgIGh0dHBzOi8vZGV2ZWxvcGVyLmFuZHJvaWQuY29tL3Rvb2xzL3JlbGVhc2VzL3BsYXRmb3JtLXRvb2xzDQogIHRvb2xzXHNjcmNweVwgICAgICBzY3JjcHkuZXhlLCBzY3JjcHktc2VydmVyIGkgcGxpa2kgLmRsbCB6IHBhY3praSBzY3JjcHksDQogICAgICAgICAgICAgICAgICAgICBiZXogYWRiLmV4ZSBpIEFkYldpbiouZGxsDQogICAgICAgICAgICAgICAgICAgICBodHRwczovL2dpdGh1Yi5jb20vR2VueW1vYmlsZS9zY3JjcHkvcmVsZWFzZXMNCiAgdG9vbHNcZmZtcGVnXCAgICAgIGZmbXBlZy5leGUgKG9yYXogLmRsbCwgamXFm2xpIHRvIHdlcnNqYSDigJ5zaGFyZWTigJ0pDQogICAgICAgICAgICAgICAgICAgICBodHRwczovL3d3dy5neWFuLmRldi9mZm1wZWcvYnVpbGRzLw0KICB0b29sc1xhYXB0MlwgICAgICAgYWFwdDIuZXhlLiBQcm9ncmFtIHpuYWpkemllIGdvIHRlxbwgdyBBbmRyb2lkIFNESy4NCiAgICAgICAgICAgICAgICAgICAgIEJleiBBbmRyb2lkIFN0dWRpbzogaHR0cHM6Ly9tYXZlbi5nb29nbGUuY29tL3dlYi9pbmRleC5odG1sLA0KICAgICAgICAgICAgICAgICAgICAgY29tLmFuZHJvaWQudG9vbHMuYnVpbGQgLT4gYWFwdDIgLT4gcGxpaw0KICAgICAgICAgICAgICAgICAgICAgYWFwdDItPHdlcnNqYT4td2luZG93cy5qYXIgcm96cGFrb3dhbnkgamFrIFpJUC4NCiAgdG9vbHNcYnVuZGxldG9vbFwgIGJ1bmRsZXRvb2wtYWxsLTx3ZXJzamE+LmphciAocGxpa2kgQUFCLCB3eW1hZ2EgSmF2eSAxMSspDQogICAgICAgICAgICAgICAgICAgICBodHRwczovL2dpdGh1Yi5jb20vZ29vZ2xlL2J1bmRsZXRvb2wvcmVsZWFzZXMNCiAgdG9vbHNcanJlXCAgICAgICAgIEphdmEgMTErIChiaW5camF2YS5leGUpLCBqZcWbbGkgbmllIGplc3QgemFpbnN0YWxvd2FuYQ0KICAgICAgICAgICAgICAgICAgICAgaHR0cHM6Ly9hZG9wdGl1bS5uZXQNCiAgdG9vbHNcZ25pcmVodGV0XCAgIGduaXJlaHRldC5leGUgaSBnbmlyZWh0ZXQuYXBrIHogcGxpa3UNCiAgICAgICAgICAgICAgICAgICAgIGduaXJlaHRldC1ydXN0LXdpbjY0LXYqLnppcA0KICAgICAgICAgICAgICAgICAgICAgaHR0cHM6Ly9naXRodWIuY29tL0dlbnltb2JpbGUvZ25pcmVodGV0L3JlbGVhc2VzDQoNCkRsYWN6ZWdvIGplZG5vIGFkYi5leGU/DQogIER3aWUgcsOzxbxuZSB3ZXJzamUgYWRiLmV4ZSBwcnplcnl3YWrEhSBzb2JpZSBuYXd6YWplbSBwb8WCxIVjemVuaWEuIEluc3RhbGF0b3INCiAgcG9yw7N3bnVqZSB3ZXJzamUgaSB6b3N0YXdpYSBub3dzesSFLiBzY3JjcHkgZG9zdGFqZSBqZWogYWRyZXMgb2QgcHJvZ3JhbXUuDQogIERvIHLEmWN6bmVnbyB1cnVjaGFtaWFuaWEgc2NyY3B5IHPFgnXFvHkgdG9vbHNcc2NyY3B5XHNjcmNweV9ydW4uYmF0Lg0KDQpMaXN0YSBvY2VuIGFwbGlrYWNqaSAoVW5pdmVyc2FsIEFuZHJvaWQgRGVibG9hdGVyLCBsaWNlbmNqYSBHUEwtMy4wKSBuaWUgamVzdA0KY3rEmcWbY2nEhSBwYWN6a2kuIFByb2dyYW0gcG9iaWVyYSBqxIUgbmEgxbx5Y3plbmllIGRvIGZvbGRlcnUgdXN0YXdpZcWELg0KDQoNCltFTl0NCi0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tLS0tDQpUaGUgcHJvZ3JhbSBsb29rcyBmb3IgdG9vbHMgaGVyZSBmaXJzdCBhbmQgb25seSB0aGVuIGluIHRoZSBzeXN0ZW0uIEEgcG9ydGFibGUNCmNvcHkgdGhlcmVmb3JlIGtlZXBzIGV2ZXJ5dGhpbmcgaW4gb25lIGZvbGRlci4gT25seSBhZGIuZXhlIGlzIHJlcXVpcmVkLg0KDQogIHRvb2xzXGFkYlwgICAgICAgICBhZGIuZXhlLCBBZGJXaW5BcGkuZGxsLCBBZGJXaW5Vc2JBcGkuZGxsDQogICAgICAgICAgICAgICAgICAgICBodHRwczovL2RldmVsb3Blci5hbmRyb2lkLmNvbS90b29scy9yZWxlYXNlcy9wbGF0Zm9ybS10b29scw0KICB0b29sc1xzY3JjcHlcICAgICAgc2NyY3B5LmV4ZSwgc2NyY3B5LXNlcnZlciBhbmQgdGhlIC5kbGwgZmlsZXMgb2YgdGhlIHNjcmNweQ0KICAgICAgICAgICAgICAgICAgICAgcGFja2FnZSwgd2l0aG91dCBhZGIuZXhlIGFuZCBBZGJXaW4qLmRsbA0KICAgICAgICAgICAgICAgICAgICAgaHR0cHM6Ly9naXRodWIuY29tL0dlbnltb2JpbGUvc2NyY3B5L3JlbGVhc2VzDQogIHRvb2xzXGZmbXBlZ1wgICAgICBmZm1wZWcuZXhlIChhbmQgdGhlIC5kbGwgZmlsZXMgb2YgYSAic2hhcmVkIiBidWlsZCkNCiAgICAgICAgICAgICAgICAgICAgIGh0dHBzOi8vd3d3Lmd5YW4uZGV2L2ZmbXBlZy9idWlsZHMvDQogIHRvb2xzXGFhcHQyXCAgICAgICBhYXB0Mi5leGUuIFRoZSBwcm9ncmFtIGFsc28gZmluZHMgaXQgaW4gdGhlIEFuZHJvaWQgU0RLLg0KICAgICAgICAgICAgICAgICAgICAgV2l0aG91dCBBbmRyb2lkIFN0dWRpbzogaHR0cHM6Ly9tYXZlbi5nb29nbGUuY29tL3dlYi9pbmRleC5odG1sLA0KICAgICAgICAgICAgICAgICAgICAgY29tLmFuZHJvaWQudG9vbHMuYnVpbGQgLT4gYWFwdDIgLT4gZmlsZQ0KICAgICAgICAgICAgICAgICAgICAgYWFwdDItPHZlcnNpb24+LXdpbmRvd3MuamFyIGV4dHJhY3RlZCBsaWtlIGEgWklQLg0KICB0b29sc1xidW5kbGV0b29sXCAgYnVuZGxldG9vbC1hbGwtPHZlcnNpb24+LmphciAoQUFCIGZpbGVzLCBuZWVkcyBKYXZhIDExKykNCiAgICAgICAgICAgICAgICAgICAgIGh0dHBzOi8vZ2l0aHViLmNvbS9nb29nbGUvYnVuZGxldG9vbC9yZWxlYXNlcw0KICB0b29sc1xqcmVcICAgICAgICAgSmF2YSAxMSsgKGJpblxqYXZhLmV4ZSkgaWYgaXQgaXMgbm90IGluc3RhbGxlZA0KICAgICAgICAgICAgICAgICAgICAgaHR0cHM6Ly9hZG9wdGl1bS5uZXQNCiAgdG9vbHNcZ25pcmVodGV0XCAgIGduaXJlaHRldC5leGUgYW5kIGduaXJlaHRldC5hcGsgZnJvbSB0aGUgZmlsZQ0KICAgICAgICAgICAgICAgICAgICAgZ25pcmVodGV0LXJ1c3Qtd2luNjQtdiouemlwDQogICAgICAgICAgICAgICAgICAgICBodHRwczovL2dpdGh1Yi5jb20vR2VueW1vYmlsZS9nbmlyZWh0ZXQvcmVsZWFzZXMNCg0KV2h5IGEgc2luZ2xlIGFkYi5leGU/DQogIFR3byBkaWZmZXJlbnQgdmVyc2lvbnMgb2YgYWRiLmV4ZSBrZWVwIGJyZWFraW5nIGVhY2ggb3RoZXIncyBjb25uZWN0aW9ucy4gVGhlDQogIGluc3RhbGxlciBjb21wYXJlcyB0aGUgdmVyc2lvbnMgYW5kIGtlZXBzIHRoZSBuZXdlciBvbmUuIHNjcmNweSBnZXRzIGl0cw0KICBwYXRoIGZyb20gdGhlIHByb2dyYW0uIFVzZSB0b29sc1xzY3JjcHlcc2NyY3B5X3J1bi5iYXQgdG8gc3RhcnQgc2NyY3B5IGJ5IGhhbmQuDQoNClRoZSBsaXN0IG9mIGFwcCByYXRpbmdzIChVbml2ZXJzYWwgQW5kcm9pZCBEZWJsb2F0ZXIsIEdQTC0zLjAgbGljZW5jZSkgaXMgbm90DQpwYXJ0IG9mIHRoZSBwYWNrYWdlLiBUaGUgcHJvZ3JhbSBkb3dubG9hZHMgaXQgb24gcmVxdWVzdCB0byB0aGUgc2V0dGluZ3MgZm9sZGVyLg0K"

$uiLang = [System.Globalization.CultureInfo]::CurrentUICulture.TwoLetterISOLanguageName.ToUpper()
$script:Lang = if ($uiLang -eq "PL") { "PL" } else { "EN" }

$script:S = @{
    PL = @{
        Title              = "Instalator ADB Monitor v3.0.0"
        Header             = "ADB Monitor v3.0.0 — Kreator instalacji"
        SubHeader          = "Telefon z Androidem w zasobniku Windows: bateria, pliki, aplikacje, logi"
        LblLang            = "Język / Language:"
        ChkPortable        = "Wersja przenośna (np. na pendrive, bez zmian w Windows)"
        LblDirStd          = "Folder programu (uprawnienia administratora nie są potrzebne):"
        LblDirPort         = "Folder wersji przenośnej (np. E:\ADB_Monitor_Portable na pendrive):"
        BtnBrowse          = "Przeglądaj..."
        BtnClear           = "Wyczyść"
        BtnTools           = "Narzędzia (opcjonalnie)"
        SumAdbFound        = "ADB: znaleziony ({0})"
        SumAdbDownload     = "ADB: zostanie pobrany ze strony Google (około 15 MB)"
        SumAdbNone         = "ADB: nie wskazano. Bez niego program nie zobaczy telefonu."
        SumOptional        = "Dodatkowe: {0}"
        SumOptionalNone    = "Dodatkowe: brak, można je wskazać później w Ustawieniach programu"
        AskStopAdb         = "ADB z folderu programu nadal działa:`r`n{0}`r`n`r`nZatrzymać go i kontynuować? Telefon połączy się ponownie po instalacji."
        ToolInUse          = "Zamknij najpierw ten program i spróbuj ponownie:`r`n{0}"
        CloseMonitor       = "ADB Monitor jest uruchomiony. Zamknij go (ikona przy zegarze, prawy przycisk, `„Zakończ`”) i spróbuj ponownie."
        GrpTools           = "Narzędzia zewnętrzne (instalator sam wybierze wymagane pliki DLL / scrcpy-server):"
        LblAdb             = "adb.exe (wymagane — Android Platform-Tools):"
        LblScrcpy          = "scrcpy.exe (opcjonalne — podgląd ekranu + wymagane pliki):"
        LblFfmpeg          = "ffmpeg.exe (opcjonalne — konwersja wideo MP4 -> GIF / lekki MP4):"
        AdbNotFound        = "(nie wykryto — zaznacz pobieranie poniżej lub wskaż ręcznie)"
        OptNotSelected     = "(nie wskazano — opcjonalne)"
        ChkDownloadAdb     = "Pobierz oficjalne Android Platform-Tools (adb.exe) z Google (~15 MB) do tools\adb\"
        ChkCopyToTools     = "Kopiuj wskazane narzędzia (+ wymagane DLL / scrcpy-server) do folderu tools\"
        LblOptions         = "Opcje:"
        ChkStartMenu       = "Skrót w Menu Start"
        ChkDesktop         = "Skrót na Pulpicie"
        ChkAutostart       = "Uruchamiaj ze startem Windows"
        ChkLaunch          = "Uruchom po instalacji"
        BtnInstallStd      = "Zainstaluj"
        BtnInstallPort     = "Utwórz kopię"
        BtnCancel          = "Anuluj"
        StatusReady        = "Gotowy do instalacji."
        StatusUpdate       = "Aktualizacja. Ustawienia programu zostaną zachowane."
        StatusReadyPort    = "Program, ustawienia i narzędzia będą w jednym folderze."
        StatusStopOld      = "Sprawdzanie uruchomionych aplikacji…"
        StatusCopy         = "Kopiowanie plików skryptu, instrukcji i ikon..."
        StatusCopyTools    = "Kopiowanie wybranych narzędzi do folderu tools\ ({0})..."
        StatusDlAdb        = "Pobieranie Android Platform-Tools z Google (proszę czekać)..."
        StatusExtractAdb   = "Rozpakowywanie Android Platform-Tools do tools\adb\..."
        StatusShortcuts    = "Tworzenie skrótów i rejestracja w Windows..."
        StatusPortableDone = "Tworzenie pliku startowego Start_ADB_Monitor.bat..."
        StatusDone         = "Gotowe!"
        SelectScriptMsg    = "Nie znaleziono pliku adb_monitor.ps1 obok instalatora. Najpierw rozpakuj cały plik ZIP.`r`n`r`nMożesz też wskazać plik adb_monitor.ps1 w następnym oknie."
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
        SuccessMsgStd      = "ADB Monitor v3.0.0 został pomyślnie zainstalowany w:`r`n{0}{1}`r`n`r`nIkona programu pojawi się w zasobniku systemowym (prawy dolny róg paska zadań)."
        SuccessMsgPort     = "Wersja przenośna (Portable) ADB Monitor v3.0.0 została utworzona w:`r`n{0}{1}`r`n`r`n• Aby uruchomić program na dowolnym komputerze Windows (niezależnie od litery dysku pendrive'a), kliknij: Start_ADB_Monitor.bat`r`n• Ustawienia oraz folder tools\ zapisują się wewnątrz tego folderu z relatywnymi ścieżkami.`r`n• System Windows nie został zmodyfikowany (brak skrótów i wpisów rejestru)."
        ErrMsg             = "Wystąpił błąd podczas instalacji:`r`n{0}"
        BadDirMsg          = "Nie można instalować bezpośrednio do tego folderu:`r`n{0}`r`n`r`nWybierz osobny (pusty) folder, np. ...\ADBMonitor."
        BusyCloseMsg       = "Instalacja jest w toku. Poczekaj na jej zakończenie."
        UninstallLabel     = "Odinstaluj ADB Monitor"
    }
    EN = @{
        Title              = "ADB Monitor v3.0.0 Setup"
        Header             = "ADB Monitor v3.0.0 — Installation Wizard"
        SubHeader          = "Your Android phone in the Windows tray: battery, files, apps, logs"
        LblLang            = "Language / Język:"
        ChkPortable        = "Portable copy (e.g. on a USB drive, no changes in Windows)"
        LblDirStd          = "Program folder (administrator rights are not needed):"
        LblDirPort         = "Portable folder (e.g., E:\ADB_Monitor_Portable on a USB flash drive):"
        BtnBrowse          = "Browse..."
        BtnClear           = "Clear"
        BtnTools           = "Tools (optional)"
        SumAdbFound        = "ADB: found ({0})"
        SumAdbDownload     = "ADB: will be downloaded from Google (about 15 MB)"
        SumAdbNone         = "ADB: not selected. Without it the program cannot see the phone."
        SumOptional        = "Extra: {0}"
        SumOptionalNone    = "Extra: none, you can add them later in the program settings"
        AskStopAdb         = "ADB from the program folder is still running:`r`n{0}`r`n`r`nStop it and continue? The phone reconnects after the installation."
        ToolInUse          = "Close this program first and try again:`r`n{0}"
        CloseMonitor       = "ADB Monitor is running. Close it (icon near the clock, right click, `"Exit`") and try again."
        GrpTools           = "External tools (installer automatically picks required DLLs / scrcpy-server):"
        LblAdb             = "adb.exe (required — Android Platform-Tools):"
        LblScrcpy          = "scrcpy.exe (optional — screen mirroring + required runtime files):"
        LblFfmpeg          = "ffmpeg.exe (optional — video conversion MP4 -> GIF / smaller MP4):"
        AdbNotFound        = "(not detected — check auto-download below or browse manually)"
        OptNotSelected     = "(not selected — optional)"
        ChkDownloadAdb     = "Download official Android Platform-Tools (adb.exe) from Google (~15 MB) into tools\adb\"
        ChkCopyToTools     = "Copy selected tools (+ required DLLs / scrcpy-server) into tools\ folder"
        LblOptions         = "Options:"
        ChkStartMenu       = "Start Menu shortcut"
        ChkDesktop         = "Desktop shortcut"
        ChkAutostart       = "Start with Windows"
        ChkLaunch          = "Launch after installation"
        BtnInstallStd      = "Install"
        BtnInstallPort     = "Create copy"
        BtnCancel          = "Cancel"
        StatusReady        = "Ready to install."
        StatusUpdate       = "Update. The program settings will be kept."
        StatusReadyPort    = "The program, its settings and the tools stay in one folder."
        StatusStopOld      = "Checking running apps…"
        StatusCopy         = "Copying script files, manuals, and icons..."
        StatusCopyTools    = "Copying selected tools into tools\ folder ({0})..."
        StatusDlAdb        = "Downloading Android Platform-Tools from Google (please wait)..."
        StatusExtractAdb   = "Extracting Android Platform-Tools into tools\adb\..."
        StatusShortcuts    = "Creating shortcuts and registering app..."
        StatusPortableDone = "Creating Start_ADB_Monitor.bat launcher..."
        StatusDone         = "Done!"
        SelectScriptMsg    = "adb_monitor.ps1 was not found next to the installer. Extract the whole ZIP file first.`r`n`r`nYou can also select adb_monitor.ps1 in the next window."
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
        SuccessMsgStd      = "ADB Monitor v3.0.0 has been installed successfully to:`r`n{0}{1}`r`n`r`nThe app icon will appear in the Windows system tray (bottom-right taskbar)."
        SuccessMsgPort     = "Portable ADB Monitor v3.0.0 has been created in:`r`n{0}{1}`r`n`r`n• To launch on any Windows PC (regardless of USB drive letter), double-click: Start_ADB_Monitor.bat`r`n• Settings and the tools\ folder stay inside this folder with relative paths.`r`n• No Windows shortcuts or registry entries were modified."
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
    } catch { $null = $_ }
    return (Join-Path ([Environment]::GetFolderPath("Desktop")) "ADB_Monitor_Portable")
}

function Find-SourceScript {
    foreach ($name in @("adb_monitor.ps1")) {
        $p = Join-Path $InstallerDir $name
        if (Test-Path -LiteralPath $p) { return $p }
    }
    $found = Get-ChildItem -LiteralPath $InstallerDir -Filter "adb_monitor*.ps1" -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($found) { return $found.FullName }
    return $null
}

# Never end another application's adb server or a user's recording.
function Assert-ToolsIdle([string]$dirPath) {
    if (-not $dirPath -or -not (Test-Path -LiteralPath $dirPath)) { return }
    $prefix = [IO.Path]::GetFullPath($dirPath).TrimEnd('\') + '\'
    foreach ($proc in Get-Process -Name adb,scrcpy,ffmpeg,ffprobe,gnirehtet -ErrorAction SilentlyContinue) {
        if ($proc.Path -and $proc.Path.StartsWith($prefix,[StringComparison]::OrdinalIgnoreCase)) { throw (L 'ToolInUse' @($proc.Path)) }
    }
}

function Confirm-StopAdb([string]$exe) {
    return ([System.Windows.Forms.MessageBox]::Show((L 'AskStopAdb' @($exe)), (L 'Title'), 'YesNo', 'Question') -eq 'Yes')
}

# The ADB server started from tools\adb keeps running after ADB Monitor closes and locks adb.exe.
# Only processes started from this very file are stopped, after a question.
function Stop-OwnAdb([string]$exe) {
    $all = @(Get-Process -Name adb -ErrorAction SilentlyContinue)
    $own = @($all | Where-Object { $_.Path -eq $exe })
    if (-not $own.Count) { return }
    if (-not (Confirm-StopAdb $exe)) { throw (L 'ToolInUse' @($exe)) }
    if ($own.Count -eq $all.Count) {
        # "kill-server" stops whichever server is running, so it is used only when no other adb.exe works.
        $stop = Start-Process -FilePath $exe -ArgumentList 'kill-server' -WindowStyle Hidden -PassThru
        try { [void]$stop.WaitForExit(5000) } finally { $stop.Dispose() }
    }
    foreach ($proc in $own) {
        if (-not $proc.WaitForExit(2000)) { $proc.Kill(); [void]$proc.WaitForExit(3000) }
    }
}

# --- Settings and shortcuts of an earlier installation ---
$script:SettingsFiles = @('adb_monitor_config.txt', 'adb_path.txt', 'scrcpy_path.txt', 'ffmpeg_path.txt',
    'aapt2_path.txt', 'bundletool_path.txt', 'gnirehtet_path.txt', 'charging-recovery.json')

function Get-SettingsDir([string]$installDir, [bool]$portable) {
    # The same rule as in the program: a portable copy keeps its settings next to itself.
    if ($portable) { return $installDir }
    return (Join-Path $env:LOCALAPPDATA 'ADB Monitor')
}

function Get-SavedToolPath([string]$installDir, [string]$settingsDir, [string]$cfgName) {
    # The program the user has chosen earlier. It goes before any other copy found on this computer.
    foreach ($dir in $settingsDir, $installDir) {
        $file = Join-Path $dir $cfgName
        if (-not (Test-Path -LiteralPath $file)) { continue }
        $saved = ([string](Get-Content -LiteralPath $file -First 1 -Encoding UTF8)).Trim()
        if (-not $saved) { continue }
        if (-not [System.IO.Path]::IsPathRooted($saved)) { $saved = Join-Path $installDir $saved }
        if (Test-Path -LiteralPath $saved -PathType Leaf) { return $saved }
    }
    return ''
}

function Save-InstallerSettings([string]$installDir, [string]$settingsDir, [string]$language) {
    [void][System.IO.Directory]::CreateDirectory($settingsDir)
    $config = Join-Path $settingsDir 'adb_monitor_config.txt'
    if ($settingsDir -ne $installDir -and -not (Test-Path -LiteralPath $config)) {
        # Versions up to 2.8.0 kept the settings in the program folder. The old files stay as a backup.
        foreach ($name in $script:SettingsFiles) {
            $old = Join-Path $installDir $name
            $new = Join-Path $settingsDir $name
            if ((Test-Path -LiteralPath $old) -and -not (Test-Path -LiteralPath $new)) { Copy-Item -LiteralPath $old -Destination $new }
        }
        # A note about switched-off charging may exist only once: the uninstaller looks for it in both folders.
        $note = Join-Path $installDir 'charging-recovery.json'
        if ((Test-Path -LiteralPath $note) -and (Test-Path -LiteralPath (Join-Path $settingsDir 'charging-recovery.json'))) { Remove-Item -LiteralPath $note -Force }
    }
    $values = [ordered]@{}
    if (Test-Path -LiteralPath $config) {
        foreach ($ln in (Get-Content -LiteralPath $config -Encoding UTF8)) {
            if ($ln -match '^\s*([^=]+)=(.*)$') { $values[$matches[1].Trim()] = $matches[2].Trim() }
        }
    }
    if ($values.Count -eq 0) { $values['ConfigVersion'] = '3'; $values['FirstRun'] = '1' }
    $values['Language'] = $language
    Set-Content -LiteralPath $config -Value @(foreach ($k in $values.Keys) { "$k=$($values[$k])" }) -Force -Encoding UTF8
}

function Get-ShortcutPaths {
    return @{
        StartMenu = Join-Path ([Environment]::GetFolderPath('Programs')) 'ADB Monitor\ADB Monitor.lnk'
        Desktop   = Join-Path ([Environment]::GetFolderPath('Desktop')) 'ADB Monitor.lnk'
        Autostart = Join-Path ([Environment]::GetFolderPath('Startup')) 'ADB Monitor.lnk'
    }
}

function Get-PreviousInstallDir {
    $key = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\ADBMonitor'
    $dir = [string](Get-ItemProperty -LiteralPath $key -ErrorAction SilentlyContinue).InstallLocation
    foreach ($d in @($dir, (Join-Path $env:LOCALAPPDATA 'ADBMonitor'))) {
        if ($d -and (Test-Path -LiteralPath (Join-Path $d 'adb_monitor.ps1'))) { return $d }
    }
    return ''
}

function Get-InitialShortcuts([bool]$isUpgrade, $paths) {
    # New installation: all three. Update: only the shortcuts that exist, so a removed one does not come back.
    $wanted = @{}
    foreach ($name in $paths.Keys) { $wanted[$name] = ((-not $isUpgrade) -or (Test-Path -LiteralPath $paths[$name])) }
    return $wanted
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
    } catch { $null = $_ }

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
            try { $p.Kill() } catch { $null = $_ }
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
            try { $primary = [version](($parts[0..3]) -join '.') } catch { $null = $_ }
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
            try { $bridge = [version](($bParts[0..3]) -join '.') } catch { $null = $_ }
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
    } catch { $null = $_ }
    finally {
        if ($p) { try { $p.Dispose() } catch { $null = $_ } }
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

function Save-ToolPathFile([string]$installDir, [string]$settingsDir, [string]$cfgName, [string]$exeFullPath) {
    if (-not $exeFullPath) { return }
    $fullInst = [System.IO.Path]::GetFullPath($installDir).TrimEnd('\') + '\'
    $fullExe  = [System.IO.Path]::GetFullPath($exeFullPath)
    $valToWrite = if ($fullExe.StartsWith($fullInst, [System.StringComparison]::OrdinalIgnoreCase)) {
        $fullExe.Substring($fullInst.Length)
    } else {
        $fullExe
    }
    Set-Content -LiteralPath (Join-Path $settingsDir $cfgName) -Value $valToWrite -Force -Encoding UTF8
}

# --- Build WinForms GUI ---
$form = New-Object System.Windows.Forms.Form
$form.ClientSize = New-Object System.Drawing.Size(604, 390)
$form.StartPosition = [System.Windows.Forms.FormStartPosition]::CenterScreen
$form.FormBorderStyle = [System.Windows.Forms.FormBorderStyle]::FixedDialog
$form.MaximizeBox = $false
$form.MinimizeBox = $false
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9)

try {
    $icoBytes = [Convert]::FromBase64String($ShortcutIcoBase64)
    $icoMs = New-Object System.IO.MemoryStream(,$icoBytes)
    try { $form.Icon = New-Object System.Drawing.Icon($icoMs) } finally { $icoMs.Dispose() }
} catch { $null = $_ }

# Header panel
$pnlHeader = New-Object System.Windows.Forms.Panel
$pnlHeader.Location = New-Object System.Drawing.Point(0, 0)
$pnlHeader.Dock = 'Top'
$pnlHeader.Height = 66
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

$previousDir        = Get-PreviousInstallDir
$defaultInstallDir  = if ($previousDir) { $previousDir } else { Join-Path $env:LOCALAPPDATA "ADBMonitor" }
$defaultPortableDir = Get-SuggestedPortableDir
$previousSettings   = Get-SettingsDir $defaultInstallDir (Test-Path -LiteralPath (Join-Path $defaultInstallDir 'Start_ADB_Monitor.bat'))
$tbDir = New-Object System.Windows.Forms.TextBox
$tbDir.Location = New-Object System.Drawing.Point(18, 155)
$tbDir.Size = New-Object System.Drawing.Size(474, 23)
$tbDir.Text = $defaultInstallDir
$form.Controls.Add($tbDir)

$btnBrowseDir = New-Object System.Windows.Forms.Button
$btnBrowseDir.Location = New-Object System.Drawing.Point(498, 154)
$btnBrowseDir.Size = New-Object System.Drawing.Size(88, 25)
$form.Controls.Add($btnBrowseDir)

# --- External tools: one summary line, details after a click ---
$btnTools = New-Object System.Windows.Forms.Button
$btnTools.Location = New-Object System.Drawing.Point(18, 190)
$btnTools.Size = New-Object System.Drawing.Size(210, 27)
$btnTools.TextAlign = 'MiddleLeft'
$form.Controls.Add($btnTools)

$lblTools = New-Object System.Windows.Forms.Label
$lblTools.Location = New-Object System.Drawing.Point(18, 222)
$lblTools.Size = New-Object System.Drawing.Size(568, 36)
$lblTools.ForeColor = [System.Drawing.Color]::FromArgb(80, 80, 80)
$form.Controls.Add($lblTools)

$grpTools = New-Object System.Windows.Forms.GroupBox
$grpTools.Location = New-Object System.Drawing.Point(18, 222)
$grpTools.Size = New-Object System.Drawing.Size(568, 326)
$grpTools.Visible = $false
$form.Controls.Add($grpTools)

# Row 1: ADB
$lblAdb = New-Object System.Windows.Forms.Label
$lblAdb.Location = New-Object System.Drawing.Point(12, 20)
$lblAdb.Size = New-Object System.Drawing.Size(540, 18)
$grpTools.Controls.Add($lblAdb)

$detectedAdb = Get-SavedToolPath $defaultInstallDir $previousSettings 'adb_path.txt'
if (-not $detectedAdb) { $detectedAdb = Detect-ExistingAdb $defaultInstallDir }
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

$detectedScrcpy = Get-SavedToolPath $defaultInstallDir $previousSettings 'scrcpy_path.txt'
if (-not $detectedScrcpy) { $detectedScrcpy = Detect-ExistingScrcpy $defaultInstallDir }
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

$detectedFfmpeg = Get-SavedToolPath $defaultInstallDir $previousSettings 'ffmpeg_path.txt'
if (-not $detectedFfmpeg) { $detectedFfmpeg = Detect-ExistingFfmpeg $defaultInstallDir }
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
    $tbO.Text = Get-SavedToolPath $defaultInstallDir $previousSettings "${optKind}_path.txt"
    if (-not $tbO.Text) { $tbO.Text = Detect-ExistingOptional $defaultInstallDir $optKind }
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

# --- Installation options, progress and buttons: one panel that moves below the tools ---
$pnlBottom = New-Object System.Windows.Forms.Panel
$pnlBottom.Location = New-Object System.Drawing.Point(0, 260)
$pnlBottom.Size = New-Object System.Drawing.Size(604, 130)
$form.Controls.Add($pnlBottom)

$lblOptions = New-Object System.Windows.Forms.Label
$lblOptions.Location = New-Object System.Drawing.Point(18, 2)
$lblOptions.Size = New-Object System.Drawing.Size(560, 19)
$lblOptions.Font = New-Object System.Drawing.Font("Segoe UI", 9, [System.Drawing.FontStyle]::Bold)
$pnlBottom.Controls.Add($lblOptions)

$firstShortcuts = Get-InitialShortcuts ([bool]$previousDir) (Get-ShortcutPaths)
$chkStartMenu = New-Object System.Windows.Forms.CheckBox
$chkStartMenu.Location = New-Object System.Drawing.Point(24, 24)
$chkStartMenu.Size = New-Object System.Drawing.Size(284, 21)
$chkStartMenu.Checked = $firstShortcuts.StartMenu
$pnlBottom.Controls.Add($chkStartMenu)

$chkDesktop = New-Object System.Windows.Forms.CheckBox
$chkDesktop.Location = New-Object System.Drawing.Point(312, 24)
$chkDesktop.Size = New-Object System.Drawing.Size(274, 21)
$chkDesktop.Checked = $firstShortcuts.Desktop
$pnlBottom.Controls.Add($chkDesktop)

$chkAutostart = New-Object System.Windows.Forms.CheckBox
$chkAutostart.Location = New-Object System.Drawing.Point(24, 47)
$chkAutostart.Size = New-Object System.Drawing.Size(284, 21)
$chkAutostart.Checked = $firstShortcuts.Autostart
$pnlBottom.Controls.Add($chkAutostart)

$chkLaunch = New-Object System.Windows.Forms.CheckBox
$chkLaunch.Location = New-Object System.Drawing.Point(312, 47)
$chkLaunch.Size = New-Object System.Drawing.Size(274, 21)
$chkLaunch.Checked = $true
$pnlBottom.Controls.Add($chkLaunch)

# Progress & status
$lblStatus = New-Object System.Windows.Forms.Label
$lblStatus.Location = New-Object System.Drawing.Point(18, 74)
$lblStatus.Size = New-Object System.Drawing.Size(568, 20)
$lblStatus.ForeColor = [System.Drawing.Color]::DimGray
$pnlBottom.Controls.Add($lblStatus)

$progress = New-Object System.Windows.Forms.ProgressBar
$progress.Location = New-Object System.Drawing.Point(18, 98)
$progress.Size = New-Object System.Drawing.Size(348, 22)
$progress.Minimum = 0
$progress.Maximum = 100
$pnlBottom.Controls.Add($progress)

$btnInstall = New-Object System.Windows.Forms.Button
$btnInstall.Location = New-Object System.Drawing.Point(374, 95)
$btnInstall.Size = New-Object System.Drawing.Size(120, 28)
$pnlBottom.Controls.Add($btnInstall)

$btnCancel = New-Object System.Windows.Forms.Button
$btnCancel.Location = New-Object System.Drawing.Point(500, 95)
$btnCancel.Size = New-Object System.Drawing.Size(86, 28)
$pnlBottom.Controls.Add($btnCancel)

$script:SavedOptStartMenu   = $firstShortcuts.StartMenu
$script:SavedOptDesktop     = $firstShortcuts.Desktop
$script:SavedOptAutostart   = $firstShortcuts.Autostart
$script:SavedOptCopyToTools = $true

function Test-IsPlaceholderText([string]$txt) {
    $t = if ($txt) { $txt.Trim() } else { "" }
    return (
        -not $t -or
        $t -eq $script:S["PL"]["AdbNotFound"] -or $t -eq $script:S["EN"]["AdbNotFound"] -or
        $t -eq $script:S["PL"]["OptNotSelected"] -or $t -eq $script:S["EN"]["OptNotSelected"]
    )
}

function Get-ToolsSummary {
    $adb = if ($chkDlAdb.Checked) { L 'SumAdbDownload' } elseif (Test-IsPlaceholderText $tbAdb.Text) { L 'SumAdbNone' } else { L 'SumAdbFound' @($tbAdb.Text.Trim()) }
    $extra = @()
    if (-not (Test-IsPlaceholderText $tbScrcpy.Text)) { $extra += 'scrcpy' }
    if (-not (Test-IsPlaceholderText $tbFfmpeg.Text)) { $extra += 'ffmpeg' }
    foreach ($kind in 'gnirehtet', 'aapt2', 'bundletool') { if (-not (Test-IsPlaceholderText $script:OptRows[$kind].Text.Text)) { $extra += $kind } }
    $more = if ($extra.Count) { L 'SumOptional' @($extra -join ', ') } else { L 'SumOptionalNone' }
    return "$adb`r`n$more"
}

function Set-ToolsExpanded([bool]$open) {
    $script:ToolsOpen = $open
    $btnTools.Text = "$([char]$(if ($open) { 0x25BE } else { 0x25B8 }))  $(L 'BtnTools')"
    $grpTools.Visible = $open
    $lblTools.Visible = -not $open
    $lblTools.Text = Get-ToolsSummary
    $form.AutoScrollPosition = New-Object System.Drawing.Point(0, 0)
    $pnlBottom.Top = if ($open) { $grpTools.Bottom + 8 } else { $lblTools.Bottom + 2 }
    # Small screens with the tools open: the window stays inside the screen and can be scrolled.
    $area = [System.Windows.Forms.Screen]::FromControl($form).WorkingArea
    $needed = $pnlBottom.Bottom + ($form.Height - $form.ClientSize.Height)
    $form.AutoScroll = ($needed -gt $area.Height)
    $form.Height = [Math]::Min($needed, $area.Height)
    $form.Width = $script:FormWidth + $(if ($form.AutoScroll) { [System.Windows.Forms.SystemInformation]::VerticalScrollBarWidth } else { 0 })
    if ($form.Bottom -gt $area.Bottom) { $form.Top = [Math]::Max($area.Top, $area.Bottom - $form.Height) }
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
    $lblStatus.Text         = if ($isPort) { L "StatusReadyPort" } elseif ($previousDir) { L "StatusUpdate" } else { L "StatusReady" }

    if (Test-IsPlaceholderText $tbAdb.Text)    { $tbAdb.Text    = L "AdbNotFound" }
    if (Test-IsPlaceholderText $tbScrcpy.Text) { $tbScrcpy.Text = L "OptNotSelected" }
    if (Test-IsPlaceholderText $tbFfmpeg.Text) { $tbFfmpeg.Text = L "OptNotSelected" }
    # Names read by a screen reader
    $cmbLang.AccessibleName   = L "LblLang"
    $tbDir.AccessibleName     = $lblDir.Text
    $tbAdb.AccessibleName     = L "LblAdb"
    $tbScrcpy.AccessibleName  = L "LblScrcpy"
    $tbFfmpeg.AccessibleName  = L "LblFfmpeg"
    foreach ($ok in $script:OptRows.Keys) { $script:OptRows[$ok].Text.AccessibleName = $ok }
    Set-ToolsExpanded $script:ToolsOpen
}

$script:ToolsOpen = $false
$script:FormWidth = $form.Width
$form.AcceptButton = $btnInstall
$form.CancelButton = $btnCancel
Apply-InstallerLang
$btnTools.Add_Click({ Set-ToolsExpanded (-not $script:ToolsOpen) })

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
        param($s, $e)
        $kind = [string]$s.Tag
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
        param($s, $e)
        $script:OptRows[[string]$s.Tag].Text.Text = L "OptNotSelected"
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
    param($s, $e)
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
        Set-Step (L "StatusStopOld") 10
        $running = $null
        if ([Threading.Mutex]::TryOpenExisting('Local\ADBMonitorTrayApp',[ref]$running)) {
            $running.Dispose()
            throw (L 'CloseMonitor')
        }
        Stop-OwnAdb (Join-Path $installDir 'tools\adb\adb.exe')
        Stop-OwnAdb (Join-Path $installDir 'platform-tools\adb.exe')
        Assert-ToolsIdle (Join-Path $installDir 'tools')
        Assert-ToolsIdle (Join-Path $installDir 'platform-tools')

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

        foreach ($docName in @("INSTRUKCJA.txt", "README_EN.txt", "CHANGELOG.md", "ADB_Monitor.exe")) {
            $sp = Join-Path $InstallerDir $docName
            $dp = Join-Path $installDir $docName
            if ((Test-Path -LiteralPath $sp) -and ([System.IO.Path]::GetFullPath($sp) -ne [System.IO.Path]::GetFullPath($dp))) {
                Copy-Item -LiteralPath $sp -Destination $dp -Force
            }
        }

        $toolsRoot = Join-Path $installDir "tools"
        if (-not (Test-Path -LiteralPath $toolsRoot)) { New-Item -ItemType Directory -Path $toolsRoot -Force | Out-Null }
        [System.IO.File]::WriteAllBytes((Join-Path $toolsRoot "README_TOOLS.txt"), [Convert]::FromBase64String($ReadmeToolsBase64))

        # A folder that used to be a portable copy: without this file the program knows it is installed
        if (-not $isPortable) { Remove-Item -LiteralPath (Join-Path $installDir 'Start_ADB_Monitor.bat') -Force -ErrorAction SilentlyContinue }
        $settingsDir = Get-SettingsDir $installDir $isPortable
        Save-InstallerSettings $installDir $settingsDir $script:Lang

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
                    try { $dlTask.Wait(5000) | Out-Null } catch { $null = $_ }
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
            Assert-ToolsIdle $adbDst
            Assert-ToolsIdle (Join-Path $installDir "platform-tools")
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
        Save-ToolPathFile $installDir $settingsDir "adb_path.txt" $finalAdb

        # 3B. scrcpy (optional — copied WITHOUT duplicate adb.exe + creates scrcpy_run.bat)
        $finalScrcpy = ""
        if ($enteredScrcpy -and (Test-Path -LiteralPath $enteredScrcpy)) { $finalScrcpy = $enteredScrcpy }
        if ($finalScrcpy) {
            if ($copyToTools) {
                Set-Step (L "StatusCopyTools" @("scrcpy")) 70
                $scDst = Join-Path $toolsRoot "scrcpy"
                Assert-ToolsIdle $scDst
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
            Save-ToolPathFile $installDir $settingsDir "scrcpy_path.txt" $finalScrcpy
        }

        # 3C. ffmpeg (optional)
        $finalFfmpeg = ""
        $enteredFfmpeg = if (Test-IsPlaceholderText $tbFfmpeg.Text) { "" } else { $tbFfmpeg.Text.Trim() }
        if ($enteredFfmpeg -and (Test-Path -LiteralPath $enteredFfmpeg)) { $finalFfmpeg = $enteredFfmpeg }
        if ($finalFfmpeg) {
            if ($copyToTools) {
                Set-Step (L "StatusCopyTools" @("ffmpeg")) 78
                $ffDst = Join-Path $toolsRoot "ffmpeg"
                Assert-ToolsIdle $ffDst
                $cpFf = Copy-ToolSelective "ffmpeg" $finalFfmpeg $ffDst
                if ($cpFf.ExePath) {
                    $finalFfmpeg = $cpFf.ExePath
                    $toolsSummary.Add("  - " + (L "SummaryFilesFmt" @("tools\ffmpeg\", $cpFf.Count)))
                }
            }
            Save-ToolPathFile $installDir $settingsDir "ffmpeg_path.txt" $finalFfmpeg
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
                Assert-ToolsIdle $optDst
                $cpO = Copy-ToolSelective $optKind $optSrc $optDst
                if ($cpO.ExePath) {
                    $optFinal = $cpO.ExePath
                    $toolsSummary.Add("  - " + (L "SummaryFilesFmt" @("tools\$optKind\", $cpO.Count)))
                }
                if ($cpO.Warn) { $extraWarnings.Add($cpO.Warn) }
            }
            $cfgName = switch ($optKind) { "gnirehtet" { "gnirehtet_path.txt" } "aapt2" { "aapt2_path.txt" } default { "bundletool_path.txt" } }
            Save-ToolPathFile $installDir $settingsDir $cfgName $optFinal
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

            $links = Get-ShortcutPaths
            $smDir = Split-Path -Parent $links.StartMenu
            foreach ($name in 'Odinstaluj ADB Monitor.lnk', 'Uninstall ADB Monitor.lnk') { Remove-Item -LiteralPath (Join-Path $smDir $name) -Force -ErrorAction SilentlyContinue }
            if ($chkStartMenu.Checked) {
                [void][System.IO.Directory]::CreateDirectory($smDir)
                New-Lnk (Join-Path $smDir "$(L 'UninstallLabel').lnk") $uninstBatPath "" $installDir "$env:SystemRoot\System32\shell32.dll,131" (L "UninstallLabel")
            }
            foreach ($item in @(@{ Path = $links.StartMenu; On = $chkStartMenu.Checked }, @{ Path = $links.Desktop; On = $chkDesktop.Checked }, @{ Path = $links.Autostart; On = $chkAutostart.Checked })) {
                if ($item.On) { New-Lnk $item.Path $psExe $psArgs $installDir $shortcutIcoPath "ADB Monitor v$AppVersion" }
                elseif (Test-Path -LiteralPath $item.Path) { Remove-Item -LiteralPath $item.Path -Force -ErrorAction SilentlyContinue }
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
            } catch { $null = $_ }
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
