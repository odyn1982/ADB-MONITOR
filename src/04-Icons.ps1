# --- System tray icons (embedded USB icons: green / gray / red / orange + external .ico support) ---
$script:IconConnectedBase64    = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEIklEQVR42q3XS4hcRRQG4K/qdvdMTx4jEUEjig9EfGAQQQRBCAq6Ed3EvSDEjbhQBA1Jdyeg6DIuxBDFjZsoggtFceFCFDeuFMXoIgsxKILPzExP33vLRapnuufR0x2t4dJzi1Pn/uc/5/xVFWw1Ohp6Sl1HzHveioFLGXOa+t7WdXjN54bRmOggmBPtAgszfnwZceeVkwEkSQC/ueA11JIgSNmizr9xbF1USw4L9kuqSwcwdJ38rufYTAx0PaqwfwTsJQIYwnjGLpfZZ0VLQ9LUN/ALaLpCoW0Fpcq1fnZeMY3jnVIQci0kuyWVD8y7ScTAl3oO5qJ9TfSQQsJ5P7sdVV7t/2BgCKiFVv6/OTLfFNbeW7O4jDt0QdjwvqgtaovYOzK/R1s0Lwou8880sc+SAvhLsui0JVdl2D+OWL5ryVkDCX/YbbAJ/CUBGDpJglKt6+iWdj0nt+iCOLn+dwYQxlLUV+hoOSfaK9kn+Tb3+AOib7Lt6Px6EGE2AOeFLEP9vLR2ytK2UN/ZQmxuUwuorSLZvzWIxpaRv650CsFNVhFcpeNDQTVWF5Pr53qriK5xSOGwQWYibaR5/L0joCU4o+Vhq2pBnK25yHHXmqLKp/72iAUXdKVRdSy22AUrBx2xx2HLyjWbUqWUJj6VSqnMCQl5VyjtdqOkrecjtym8sw4gbGAj6WgIvtN0Q96E45SUJw1BC31Ua95rBSq/Sm7UszSaijjiYDgWJItqcep8U2sJKmctOSH5R5FBEdQi9mha3PCtLaOLTNfDI3KVJJXkcT3H1B4UlBtKbr2tu+uBxakkePKozCv0vajniwzpFlFBbsWh18Fmv5vbcF6wsi2AOkcyVMjKnIYlX4mO64i4TsNJFZK4UyhxhkhrDTGfh1J2f1FoCo/rqfTUOK1hQaWehsnpAcyJSmfVBhqCWqmtMNBxzNdIjnnagoP6SmG6A0mcKvImVr0nOSA6JFi1W9MFn+MVSXDczZpe0ldt0pf/BCCtUf22nhUd7+t7TOUnPKEr6Qpqb2hoj4iQ/4uBaKDW9KaOe8AJ7/vVAT3fC5LacxbcOwv12wNYGddqQcinu0VNHzjqLrDXX1m+7zCnZ3k26iczkDbIUBAMVNin5WMdd+spnREFb4la+YYQJiazuVneNutAW7I8JiBDEIVVtZbLFT7R9aRv3WfenZZVU1Cf8pHNdtvxReF8ypzL/aDh6nyTi5vYKfIZuMZqvitNKuKLm9EfVlzvZX+O3q7imOkZhVf18Yn5vJXKojN8gqBW6ysNVNt8fN0+GWgLgk+97E+HFKM1Nh7doXz3S4644Du7tEQh69/wT55pCIo1YR5/wtq6BS3Lzhl4VhLcOvlEZI2ejis1vSi5X21BrSmIU/R4ktSCUmFZ8JmBF/Sc23CxBf8CqJB7ouIHQqQAAAAASUVORK5CYII="
$script:IconDisconnectedBase64 = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAFeUlEQVR42q1XzYscRRR/71XXTH/sZjcrgs4hB8VLVvHkzYsmQQWDHtyIige99EkQ4gcqblWZjZKjySHsIMSLoFnNLSAKevDiH7BEEA97SUZFUJNMd3VXdz0P6ZbOZHZ3NklB09XVVa9+9T5+7xXClKaUCowxldb6gzAM37PWOriN1u/3ZVEUX2it01bm5JxgJwGI2CeiBAAgjuM9bZ7nORARAMCOC3cEwMyMiAAAf43H47MA4G8MITdTfPOm7joi8sycIuKAmevbBtAIA2b+2xizuhcNaK2fF0IMOmBvD0CL4/jx48ni4uKStbYXBAFLKQvn3B8AAFLKe4UQkbUWqqqqDxw4cGU0GolZBO9mAmx8gefm5riu64thGD5EROCc+9kY80TjtGeJ6GkhBAPA6MqVKw8DQN2YD+6GBlpAPQDoNX3ZGZeI2H739iKTdokCnPheiKKIoigiANjXGZ+PoojCMCREXLx+/TrOCmAmEwAAXL16lRcWFj7Lsuz+Jrx+60z9OsuyX51zDAD/zM3NOZxF/zPwALZAqqryWusPp80zxpyeEgXEzHcEALsmKopCKKV6W1tbtG/fPl5aWuJLly7VAACHDx+mzc1NAgDojncOgXsCMBqNsOGholGCHw6H2XZCNjY2biGb5eVlj4jgvS8BgAeDAW53ylvGmBkQkbXWX4Rh+LK19joz/4SIddcvdmmPR1G0UBTFt5ubm882IBEAeCcAqJRCAOgh4vler3e0LEuPiNTr7Sm6oCxLYGYvpaS6rn+8du3ac3Ecj7XW3GVHmsiCwhjjEfHd+fn5o2VZVgBAzAzW2tpaWxdFUbX9yaf7j294IDnnqiRJnkiS5CNjjN/Y2KDtNIAAwEqpABF/kVI+4Jy7CWQjFJoTTHKI7zBnV64XQkBd138y84PGmKxriq7wthsz84L3nrr2ZmYQQqCUEqWU1MmEAABeSklSSgyCACfCD733BADzUsqFib2mMiG1au9uEAQBAMDfzrmnyrI8lyQJAUAFAC6OYyrL8hvn3CHv/e9SSpgAeFNYa61xRyqeQsGAiJVz7hljzHfGmNezLDsXRVEQRZHMsuyb0Wj0kjHmB+fck8ycT3Nw5xzumgvCMMTJUGu0IYjoCADA+vq6VEq9bq39Ms/zi8x8rJ0rhDhCRHIy3O64Hqjr2sdxfEJrzWmanlRKkVLqpQ5vuNXV1TeiKPrUWst3JRlNaIGstVW/31/TWsfMrJRSLe+DUurdfr//SVEUNTPTrMmI9kIu3nsWQgAzPzoYDHAwGIi28kHER6SU4L33s26+VwA+SRKZZdkFrfXR/fv3+zRN3XA4dMvLy6i1fmU8Hn+eJImcEgF3bAIvpcQ8zy8w84tpmgbD4dAppd4BgLljx46trq+vyzRNX9Nak5TyVeecn+WAtwCw1vKUShb9jfZ2e7lYXV19IwzDU0QEWusiTdOTTeFyfHFxcQURQ56hIAi2uw9MDiGiEEJ8uba29lxVVS+EYXi6KIqKmSGKorUmiQ0R8SsiiqqqajXQymIpJe8KIIoizvPcT/gROeeg3+8/VpblJhEtFUXB3nuBiGit9UEQnKiq6s1er3dPURSAiJPq56Zkm+6E7YaXL1+2iGgR0XdNgYhQlqUnoiXvfXNp+r9ko6qqWAhxT5O+byIxRGRmLq214yZsp6ZjPn/+vDhz5kwBAN+HYUje+6pRYfuQ995vQ9/Q/KPuGmZ2URQhIv546tSpf1dWVsS29cDKyopnZmTmD8bj8S9JkvSICIkImwaISJ1+98HmHyAituviOO7leb7lnHuLmfHgwYM7VkTQXj6VUvdJKT9m5kPe+9h7Lxu74u6kyR4RKyFEjog/OefeN8ZsTVxsAQDgP1u3EdadYwhBAAAAAElFTkSuQmCC"
$script:IconUsbNoAdbBase64     = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAADIklEQVR42q2Xv2sVQRDHP3v3EjUSE3+S+KOIYCEoltYiQUsr/wCbVGlFjT9A0FawSSOGFHZJI2gjmMJG/QMsVNDKqESjYKLmvbuxuFkyrHv37vLewrL3dmdnvzs78515jkgTaDnoCMwAV4E2W2sDwCMHU15nKNDqomAbsJPe2lDVYjcAouMKMAvkgDPzuY5JsC8HpoCDQNYLAN9WHdxscm2BCwpA+gEgkeIp9gCDqvQv8EXX9wM79DsDPgFpHcXdADjzFAI8AY7p3EsHZ3RxFjivMsvAiW6mb2oB3wa1ew+33j5gZGq3uhbwbcQ43C4zP2zmRyP7+gJAgAfAuP5+b9YWgLcq80N5w/UTgANyBzdKhO5HoiDpCYAUh1olqRTvmxinzAwPJMZS1gGdVFijDIBzIFKEGnr79YqLZJELeJLaUF2uFgAV9JztQ25c4KkeVNfBJnQ8IpA6aIterIq9nBSks13gsRTIMx230v3e5wLDqttVAWjpeEs3to2yjva2+Q67XcsDHfdUd1rldAi0BN4p+vD2ufas5La5OdjOZwLLopnRWiEpSZ+ecFwkLH105EH2S8x6uCdRshr5L8nEEk9JegVYBc4BcyrTUdJJgEXgLPA52BMCIerI5glGBb4Zk3sztgVOG/mHxswLorlA4LjAutnrx3WBwyFJtUrYL+apKTAJvBIYcHBJihQ8DFw06XdSE5M0yQnWArsFvgfobUjN2FuIYTqB6cBZu1qgCQAbUnc0WhLTr5hwzYPIKQWQNKwHPIudUvOmxvQnjfM5aK657hMsqtlTszfVcS7Cnn15Ak8yi2p67/GXBW7rt5+bD8iqMYBYGOb6tkeN/LS55YyZ32fCMN8qgJWIBUTgtRSZcdo4pXfM6wIHBJaCPV7HmsChOgBGBL6WRIEE1gkBrkTkvcwvKf4ndI2CP9rzyJ+KXP8bSEBYvkraG6FgHz0bwFoQTZsAtGpJXVEFPTNcL6YnJQeEScnu8QXqkoOfeoZUFSROYEzgTQ+FSNg/CEz4gqeq7kc268Ex4K5muCHl96QGyYhaogP8Bl4A1xx8jJVk/wBxmn/o7+g0jgAAAABJRU5ErkJggg=="
$script:IconWarningBase64      = "iVBORw0KGgoAAAANSUhEUgAAACAAAAAgCAYAAABzenr0AAAEZ0lEQVR42q3XT4hkVxUG8N+9r/703+lhguCMBJOoETeGGBBBEBoXrqJuMgunUQaEcZdNUEwwMxMhAXdmk03UYGey6IiQRQTJohcSd650DI4iAUNAEZxJqqu7qt57x0W97q7pru6uTubBpXi37j33O+d+55zvJVOe2NRKq8pY94xlP9YzctonYUFb3410yZW4qpWuKw8ua51gpCtblLB8SgA9ZISF45a1TjATEsJ/feAlSS0kSTT/181vPrCvxhXZBVQfBwAF+F9a8+xpAhCv+rbChQmwHxFA42H82qK2cwY6loSegU/7N3jPJ8ybN0CobHl/D/pJhmegEknYFmpvmvcX3NT2alpVplWl7CX8VXYTm85ro2p2uxcR2GVEB53mrT0x35b23junMZlP8P+gDysWZYsyzkysW96bT866PYvvs0QgJgz1hCUv6znfwP7HBIDf+NAtI4Hb5oyMZgPRmokDIWmp0yU/mbroO16ckgX5eP6fACDGh+9f0ZwiNnTclJ0Tzou9HH9I9nazdnd+uI8vHB2N6QCWpUREMmi21umK/jGOHCo2cUPd7B0mIi5MB9Ga6vljTc1OPmcw9ivW/U5W3cWL4/nzoB1k98eGIl00ipDSgcJ0l7EIyTXJAzq6NnQ9blsty+aYndvYQaU2Jxva1Pct/7LlmpgEcXcaXlOk62ptP3LW47aVUkOmvsrWCaNvZMvAlrLpGtmO0opVc55L19Vev/vMNBn6RMSmlve9o+Ohhkh5xpCHlmQO2w0rGv5oofQfyz6Tvqk/eRV58vKbur4grKjkU9x3bU5SuqXnp0JPqwEVklrGsjtWTq6EpSzN6PV+uQqhUruc1jwr+QbKA/DH6mJ81eloAGcPVMCTj68sKWx7Pn3XH8HIF7QUYk8vjG0ODts9XAf60pQeMCk00kSFrMxr6fmT+z0XV2UPe0DhxSaR873rhqHWkZU0DB+brwyFy1ZViYh1L1uwoKeSFeL4gjwrw1mQDd0SRlqSWmlJYeBqWvPn5vAnnbFqSynfG0Ey9ryLHb818ojwhGxoRduH3rbmZxFSrPu8thf0VbOqoVkjEAqM3EiX7aQ1b9h2UeU9fB/hmiT7hY75Jv/TvQSQDdXm/TLWfQXS97zhnx5xyd9SEj7rh5Z8VV8pze79dAALTfmYVEVjcbGi6814xWPgSz4QxGu+qOu6LdVpDz86AgeldJYMVThn3u/jhi+nVaXXZeEVhU6T8ekYaRO6hzPicBqOZVU9xUBhqNZ1n8Jb8ZofGPmaRY/qzeR9KA8DONyMfq7rPn/X8anmizAfKEXjptNtYO4030rHNakCtdvaHkwX3ZnajBIRG4r0pAHesiirlQ0f9keW1GrbSjuqIw7fXx9GliRspovuxIbiaD3whDpCMvKMO95xRkchNe1pPMaFOEtasmKvMO+O3HBmdyzr6HtX5akIyc1jFNGuKkpJxK980oLnha+rLai1G3GSTtDRIdSSUmFb9gdbnk6XvTtNkv0fecutj49VUfQAAAAASUVORK5CYII="

# Icon.FromHandle() does not own the HICON: clone it into a managed icon and destroy the native handle
function ConvertTo-OwnedIcon([System.Drawing.Bitmap]$bmp) {
    $hIcon = $bmp.GetHicon()
    try {
        $tmp = [System.Drawing.Icon]::FromHandle($hIcon)
        $owned = $tmp.Clone()
        $tmp.Dispose()
        return $owned
    } finally {
        try { [void][AdbMonitor.Native]::DestroyIcon($hIcon) } catch { Write-AppLog 'Release icon' $_ }
    }
}

function New-DotIcon([System.Drawing.Color]$color) {
    $bmp = New-Object System.Drawing.Bitmap(16, 16)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
    $brush = New-Object System.Drawing.SolidBrush($color)
    $g.FillEllipse($brush, 2, 2, 12, 12)
    $pen = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 1)
    $g.DrawEllipse($pen, 2, 2, 12, 12)
    $ico = ConvertTo-OwnedIcon $bmp
    $g.Dispose(); $brush.Dispose(); $pen.Dispose(); $bmp.Dispose()
    return $ico
}

function Load-TrayIcon([string[]]$fileNames, [string]$fallbackBase64, [System.Drawing.Color]$dotFallbackColor) {
    foreach ($fn in $fileNames) {
        foreach ($dir in @($PSScriptRoot, (Join-Path $PSScriptRoot "icons"))) {
            if (-not $dir) { continue }
            $p = Join-Path $dir $fn
            if (Test-Path -LiteralPath $p) {
                try { return (New-Object System.Drawing.Icon($p, 32, 32)) } catch { Write-AppLog 'Load icon' $_ }
            }
        }
    }
    if ($fallbackBase64) {
        try {
            $bytes = [Convert]::FromBase64String($fallbackBase64)
            $ms = New-Object System.IO.MemoryStream(,$bytes)
            $bmp = New-Object System.Drawing.Bitmap($ms)
            $ico = ConvertTo-OwnedIcon $bmp
            $bmp.Dispose()
            $ms.Dispose()
            return $ico
        } catch { Write-AppLog 'Load icon' $_ }
    }
    return (New-DotIcon $dotFallbackColor)
}

# Every state has its own shape, so it can be read without telling colours apart:
# connected = check mark, waiting for the phone = padlock, problem = exclamation mark, no phone = plain outline.
function Add-IconBadge([System.Drawing.Icon]$icon, [string]$shape) {
    $bmp = New-Object System.Drawing.Bitmap(32, 32)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    try {
        $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
        $g.DrawIcon($icon, (New-Object System.Drawing.Rectangle(0, 0, 32, 32)))
        Add-BadgeShape $g $shape
        return (ConvertTo-OwnedIcon $bmp)
    } finally { $g.Dispose(); $bmp.Dispose() }
}

function Add-BadgeShape($g, [string]$shape) {
    $hex = @{ connected = '#1E7A3C'; waiting = '#8A5A00'; problem = '#B3261E' }[$shape]
    if (-not $hex) { return }
    $fill = New-Object System.Drawing.SolidBrush([System.Drawing.ColorTranslator]::FromHtml($hex))
    $white = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)
    $line = New-Object System.Drawing.Pen([System.Drawing.Color]::White, 3)
    try {
        $g.FillEllipse($white, 11, 11, 21, 21)
        $g.FillEllipse($fill, 12, 12, 19, 19)
        switch ($shape) {
            'connected' { $g.DrawLines($line, [System.Drawing.PointF[]]@([System.Drawing.PointF]::new(16.5, 21.5), [System.Drawing.PointF]::new(20, 25), [System.Drawing.PointF]::new(26.5, 18))) }
            'waiting'   { $g.FillRectangle($white, 17, 21, 9, 6); $line.Width = 2; $g.DrawArc($line, 18.5, 16, 6, 8, 180, 180) }
            'problem'   { $g.FillRectangle($white, 20, 15, 3, 9); $g.FillRectangle($white, 20, 25.5, 3, 3) }
        }
    } finally { $fill.Dispose(); $white.Dispose(); $line.Dispose() }
}

function Initialize-TrayIcons {
    $gray = Load-TrayIcon @("usb-disconnected-256_2.ico", "usb-disconnected-gray.ico", "disconnected-gray.ico", "disconnected.ico") $script:IconDisconnectedBase64 ([System.Drawing.Color]::Gray)
    $green = Load-TrayIcon @("usb-connected-256.ico", "connected.ico") $script:IconConnectedBase64 ([System.Drawing.Color]::LimeGreen)
    $orange = Load-TrayIcon @("connected-error.ico", "usb-warning-256.ico", "warning.ico") $script:IconWarningBase64 ([System.Drawing.Color]::Orange)
    $red = Load-TrayIcon @("usb-disconnected-256.ico", "usb-no-adb.ico", "error.ico") $script:IconUsbNoAdbBase64 ([System.Drawing.Color]::Crimson)
    $script:AppWindowIcon = $green
    $script:TrayIcons = @{
        none      = $gray
        connected = Add-IconBadge $green 'connected'
        waiting   = Add-IconBadge $orange 'waiting'
        problem   = Add-IconBadge $red 'problem'
    }
    $orange.Dispose()
    $red.Dispose()
}
