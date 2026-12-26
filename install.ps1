<#
.SYNOPSIS
    Install Civyk Recall CLI (`civyk-recall.exe`, `civyk-recall-daemon.exe`, and optional `brain.exe` alias) on Windows.
.DESCRIPTION
    Downloads the release archive and SHA256SUMS, verifies SHA-256 (and optionally Sigstore Cosign),
    extracts safely with path-traversal protection, creates the `brain.exe` alias if absent or already
    owned by Civyk Recall, updates user PATH, and hands off to `civyk-recall onboard`.
#>
[CmdletBinding()]
param(
    [Alias("Tag")]
    [string]$Version = "",
    [string]$InstallDir = "",
    [string]$BaseUrl = "",
    [string]$Repo = "civyk-official/civyk-recall",
    [switch]$VerifyCosign,
    [switch]$NoOnboard,
    [switch]$NoAlias,
    [switch]$NoPath
)

function Invoke-CivykRecallInstall {
    [CmdletBinding()]
    param(
        [string]$Version = "",
        [string]$InstallDir = "",
        [string]$BaseUrl = "",
        [string]$Repo = "civyk-official/civyk-recall",
        [switch]$VerifyCosign,
        [switch]$NoOnboard,
        [switch]$NoAlias,
        [switch]$NoPath
    )

    Set-StrictMode -Version Latest
    $ErrorActionPreference = "Stop"

    # Ensure TLS 1.2+ on Windows PowerShell 5.1.
    try {
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
    } catch {
        # PowerShell Core / restricted hosts already default to modern TLS.
    }

    function Test-LoopbackHost {
        param([string]$HostName)
        if ([string]::IsNullOrWhiteSpace($HostName)) { return $false }
        $h = $HostName.Trim('[', ']').ToLowerInvariant()
        return ($h -eq "localhost" -or $h -eq "127.0.0.1" -or $h -eq "::1")
    }

    function Assert-DownloadUrl {
        param([string]$Url)
        $uri = $null
        if (-not [Uri]::TryCreate($Url, [UriKind]::Absolute, [ref]$uri)) {
            throw "Invalid download URL: $Url"
        }
        if ($uri.Scheme -eq "https") {
            return
        }
        if ($uri.Scheme -eq "http" -and (Test-LoopbackHost -HostName $uri.Host)) {
            return
        }
        throw "Refusing download URL '$Url': must use https:// (plain http:// is allowed only for loopback)"
    }

    function Normalize-Tag {
        param([string]$Raw)
        $t = $Raw.Trim()
        if ([string]::IsNullOrEmpty($t)) {
            throw "Release version/tag must not be empty"
        }
        if ($t.StartsWith("V")) {
            $t = "v" + $t.Substring(1)
        } elseif (-not $t.StartsWith("v")) {
            $t = "v" + $t
        }
        if ($t.Contains("..") -or $t -notmatch '^v[0-9A-Za-z._-]+$') {
            throw "Invalid release tag: $Raw"
        }
        return $t
    }

    function Invoke-DownloadFile {
        param(
            [string]$Url,
            [string]$Destination
        )
        Assert-DownloadUrl -Url $Url
        $params = @{
            Uri             = $Url
            OutFile         = $Destination
            UseBasicParsing = $true
            UserAgent       = "civyk-recall-installer"
            ErrorAction     = "Stop"
        }
        if ($PSVersionTable.PSVersion.Major -ge 7) {
            $params["MaximumRedirection"] = 10
        }
        Invoke-WebRequest @params | Out-Null
        if (-not (Test-Path -LiteralPath $Destination -PathType Leaf)) {
            throw "Download did not create file: $Destination"
        }
    }

    function Resolve-GitHubLatestRedirect {
        param([string]$RepoValue)
        $redirectUrl = "https://github.com/$RepoValue/releases/latest"
        Assert-DownloadUrl -Url $redirectUrl
        $req = [System.Net.HttpWebRequest]::Create($redirectUrl)
        $req.Method = "HEAD"
        $req.AllowAutoRedirect = $false
        $req.UserAgent = "civyk-recall-installer"
        $req.Timeout = 30000
        $resp = $null
        try {
            try {
                $resp = $req.GetResponse()
            } catch [System.Net.WebException] {
                $resp = $_.Exception.Response
                if ($null -eq $resp) {
                    throw
                }
            }
            $location = [string]$resp.Headers["Location"]
            if ([string]::IsNullOrWhiteSpace($location)) {
                $statusCode = 0
                try { $statusCode = [int]$resp.StatusCode } catch {}
                throw "HTTP $statusCode from $redirectUrl did not include a Location header"
            }
            $location = $location.Trim()
            if ($location -match '/releases/tag/([^/?#]+)$') {
                $rawTag = [Uri]::UnescapeDataString($Matches[1])
                return (Normalize-Tag -Raw $rawTag)
            }
            throw "Unexpected redirect Location '$location' from $redirectUrl"
        } finally {
            if ($null -ne $resp) {
                $resp.Dispose()
            }
        }
    }

    function Resolve-LatestTag {
        param(
            [string]$BaseUrlValue,
            [string]$RepoValue,
            [string]$StagingDir
        )
        $errors = @()
        $candidates = @()
        if (-not [string]::IsNullOrWhiteSpace($BaseUrlValue)) {
            $trimmed = $BaseUrlValue.TrimEnd('/')
            $candidates = @(
                "$trimmed/latest.json",
                "$trimmed/releases/latest"
            )
        } else {
            # Prefer GitHub's HTML redirect to avoid unauthenticated API rate limits.
            try {
                return (Resolve-GitHubLatestRedirect -RepoValue $RepoValue)
            } catch {
                $errors += "redirect lookup: $($_.Exception.Message)"
            }
            $candidates = @("https://api.github.com/repos/$RepoValue/releases/latest")
        }
        $metaPath = Join-Path $StagingDir "latest.json"
        foreach ($url in $candidates) {
            try {
                Invoke-DownloadFile -Url $url -Destination $metaPath
                $json = Get-Content -LiteralPath $metaPath -Raw | ConvertFrom-Json
                if ($null -eq $json.tag_name -or [string]::IsNullOrWhiteSpace([string]$json.tag_name)) {
                    throw "Metadata from $url is missing tag_name"
                }
                return (Normalize-Tag -Raw ([string]$json.tag_name))
            } catch {
                $errors += "${url}: $($_.Exception.Message)"
            }
        }
        $detail = if ($errors.Count -gt 0) { $errors -join "; " } else { "no metadata endpoint tried" }
        throw "Could not resolve latest Civyk Recall release tag: $detail"
    }

    function Get-AssetUrl {
        param(
            [string]$BaseUrlValue,
            [string]$RepoValue,
            [string]$TagValue,
            [string]$FileName
        )
        if (-not [string]::IsNullOrWhiteSpace($BaseUrlValue)) {
            $url = "$($BaseUrlValue.TrimEnd('/'))/$TagValue/$FileName"
        } else {
            $url = "https://github.com/$RepoValue/releases/download/$TagValue/$FileName"
        }
        Assert-DownloadUrl -Url $url
        return $url
    }

    function Get-ExpectedSha256 {
        param(
            [string]$SumsPath,
            [string]$AssetName
        )
        $lines = Get-Content -LiteralPath $SumsPath
        foreach ($line in $lines) {
            $trimmed = $line.Trim()
            if ([string]::IsNullOrEmpty($trimmed) -or $trimmed.StartsWith("#")) {
                continue
            }
            if ($trimmed -match '^([0-9a-fA-F]{64})\s+\*?(.+)$') {
                $hash = $Matches[1].ToLowerInvariant()
                $name = $Matches[2].Trim()
                if ($name -eq $AssetName) {
                    return $hash
                }
            }
        }
        throw "SHA256SUMS is missing an entry for '$AssetName'"
    }

    function Test-ExistingBrainOurs {
        param(
            [string]$BrainPath,
            [string]$RecallPath
        )
        if (-not (Test-Path -LiteralPath $BrainPath)) {
            return $true
        }
        try {
            if (Test-Path -LiteralPath $RecallPath -PathType Leaf) {
                $bh = (Get-FileHash -LiteralPath $BrainPath -Algorithm SHA256).Hash.ToLowerInvariant()
                $rh = (Get-FileHash -LiteralPath $RecallPath -Algorithm SHA256).Hash.ToLowerInvariant()
                if ($bh -eq $rh) {
                    return $true
                }
            }
        } catch {
            # Fall through to --version probe.
        }
        try {
            $verOut = & $BrainPath --version 2>$null
            $first = ($verOut | Select-Object -First 1)
            if ($null -ne $first -and ([string]$first).StartsWith("civyk-recall ")) {
                return $true
            }
        } catch {
            return $false
        }
        return $false
    }

    function Expand-ReleaseZipSafe {
        param(
            [string]$ZipPath,
            [string]$ExtractDir,
            [string[]]$ExpectedNames
        )
        Add-Type -AssemblyName System.IO.Compression.FileSystem
        $archive = [System.IO.Compression.ZipFile]::OpenRead($ZipPath)
        try {
            $found = @{}
            foreach ($entry in $archive.Entries) {
                $rawName = $entry.FullName
                if ([string]::IsNullOrEmpty($rawName) -or $rawName.EndsWith("/") -or $rawName.EndsWith("\")) {
                    continue
                }
                if ($rawName.Contains("/") -or $rawName.Contains("\") -or $rawName.Contains("..") -or [System.IO.Path]::IsPathRooted($rawName)) {
                    throw "Refusing unsafe archive entry path: $rawName"
                }
                if ($ExpectedNames -contains $rawName) {
                    $dest = Join-Path $ExtractDir $rawName
                    [System.IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $dest, $true)
                    $found[$rawName] = $true
                }
            }
            foreach ($name in $ExpectedNames) {
                if (-not $found.ContainsKey($name)) {
                    throw "Release archive is missing expected binary '$name'"
                }
            }
        } finally {
            $archive.Dispose()
        }
    }

    function Move-IntoPlaceWithRollback {
        param(
            [array]$Items
        )
        $stamp = (Get-Date).ToUniversalTime().ToString("yyyyMMddHHmmssfff")
        $movedOld = @()
        $placedNew = @()
        try {
            foreach ($it in $Items) {
                $dst = $it.Dst
                $tmpNew = $it.TmpNew
                if (Test-Path -LiteralPath $dst) {
                    $oldPath = "$dst.old-$stamp"
                    Move-Item -LiteralPath $dst -Destination $oldPath -Force -ErrorAction Stop
                    $movedOld += [pscustomobject]@{ Dst = $dst; Old = $oldPath }
                }
                Move-Item -LiteralPath $tmpNew -Destination $dst -Force -ErrorAction Stop
                $placedNew += $dst
            }
            # Best-effort cleanup of retired `.old-*` files (a still-open exe stays until next run).
            foreach ($m in $movedOld) {
                Remove-Item -LiteralPath $m.Old -Force -ErrorAction SilentlyContinue
            }
        } catch {
            $swapErr = $_.Exception.Message
            foreach ($p in $placedNew) {
                Remove-Item -LiteralPath $p -Force -ErrorAction SilentlyContinue
            }
            for ($i = $movedOld.Count - 1; $i -ge 0; $i--) {
                $m = $movedOld[$i]
                if (Test-Path -LiteralPath $m.Old) {
                    Move-Item -LiteralPath $m.Old -Destination $m.Dst -Force -ErrorAction SilentlyContinue
                }
            }
            throw "Failed to replace installed binaries cleanly (rolled back): $swapErr"
        }
    }

    if ([string]::IsNullOrWhiteSpace($InstallDir)) {
        if ([string]::IsNullOrWhiteSpace($env:LOCALAPPDATA)) {
            throw "LOCALAPPDATA is not set; pass -InstallDir explicitly"
        }
        $InstallDir = Join-Path $env:LOCALAPPDATA "civyk-recall\bin"
    }

    if ($Repo -notmatch '^[A-Za-z0-9._-]+/[A-Za-z0-9._-]+$') {
        throw "Invalid repository name: $Repo"
    }

    $resolvedInstallDir = $InstallDir
    $staging = Join-Path ([System.IO.Path]::GetTempPath()) ("civyk-recall-install-" + [Guid]::NewGuid().ToString("N"))
    New-Item -ItemType Directory -Path $staging -Force | Out-Null

    try {
        $tag = if ([string]::IsNullOrWhiteSpace($Version)) {
            Resolve-LatestTag -BaseUrlValue $BaseUrl -RepoValue $Repo -StagingDir $staging
        } else {
            Normalize-Tag -Raw $Version
        }
        $ver = $tag.Substring(1)
        $archiveName = "civyk-recall-v$ver-x86_64-pc-windows-gnu.zip"

        Write-Host "Installing Civyk Recall $tag (x86_64-pc-windows-gnu) into $InstallDir"

        $sumsPath = Join-Path $staging "SHA256SUMS"
        $sumsUrl = Get-AssetUrl -BaseUrlValue $BaseUrl -RepoValue $Repo -TagValue $tag -FileName "SHA256SUMS"
        Invoke-DownloadFile -Url $sumsUrl -Destination $sumsPath

        if ($VerifyCosign) {
            $cosign = Get-Command "cosign" -ErrorAction SilentlyContinue
            if ($null -eq $cosign) {
                throw "cosign not found on PATH; cannot satisfy -VerifyCosign"
            }
            $bundlePath = Join-Path $staging "SHA256SUMS.sigstore.json"
            $bundleUrl = Get-AssetUrl -BaseUrlValue $BaseUrl -RepoValue $Repo -TagValue $tag -FileName "SHA256SUMS.sigstore.json"
            Invoke-DownloadFile -Url $bundleUrl -Destination $bundlePath
            $escapedRepo = [regex]::Escape($Repo)
            $identityRe = "^https://github\.com/$escapedRepo/"
            & $cosign.Source verify-blob `
                --bundle $bundlePath `
                --certificate-identity-regexp $identityRe `
                --certificate-oidc-issuer "https://token.actions.githubusercontent.com" `
                $sumsPath
            if ($LASTEXITCODE -ne 0) {
                throw "Cosign verification failed for SHA256SUMS (exit $LASTEXITCODE)"
            }
            Write-Host "Verified Cosign signature on SHA256SUMS."
        }

        $expectedHash = Get-ExpectedSha256 -SumsPath $sumsPath -AssetName $archiveName
        $archivePath = Join-Path $staging $archiveName
        $archiveUrl = Get-AssetUrl -BaseUrlValue $BaseUrl -RepoValue $Repo -TagValue $tag -FileName $archiveName
        Invoke-DownloadFile -Url $archiveUrl -Destination $archivePath

        $actualHash = (Get-FileHash -LiteralPath $archivePath -Algorithm SHA256).Hash.ToLowerInvariant()
        if ($actualHash -ne $expectedHash) {
            throw "SHA-256 mismatch for $archiveName (expected $expectedHash, got $actualHash)"
        }
        Write-Host "Verified SHA-256 for $archiveName."

        $extractDir = Join-Path $staging "extract"
        New-Item -ItemType Directory -Path $extractDir -Force | Out-Null
        Expand-ReleaseZipSafe -ZipPath $archivePath -ExtractDir $extractDir -ExpectedNames @("civyk-recall.exe", "civyk-recall-daemon.exe")

        New-Item -ItemType Directory -Path $InstallDir -Force | Out-Null
        $resolvedInstallDir = (Resolve-Path -LiteralPath $InstallDir).Path

        $recallDst = Join-Path $resolvedInstallDir "civyk-recall.exe"
        $daemonDst = Join-Path $resolvedInstallDir "civyk-recall-daemon.exe"

        # Decide before overwriting whether an existing brain.exe belongs to Civyk Recall.
        $brainDst = Join-Path $resolvedInstallDir "brain.exe"
        $brainOurs = (-not $NoAlias) -and (Test-ExistingBrainOurs -BrainPath $brainDst -RecallPath $recallDst)

        # Best-effort cleanup of any stale `.old-*` backups from prior upgrades.
        Get-ChildItem -LiteralPath $resolvedInstallDir -Filter "*.old-*" -File -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^(civyk-recall|civyk-recall-daemon|brain)\.exe\.old-' } |
            ForEach-Object { Remove-Item -LiteralPath $_.FullName -Force -ErrorAction SilentlyContinue }

        $stagedItems = @()
        foreach ($binName in @("civyk-recall.exe", "civyk-recall-daemon.exe")) {
            $src = Join-Path $extractDir $binName
            $dst = Join-Path $resolvedInstallDir $binName
            $tmpDst = "$dst.new"
            Copy-Item -LiteralPath $src -Destination $tmpDst -Force
            $stagedItems += [pscustomobject]@{ Dst = $dst; TmpNew = $tmpDst }
        }
        Move-IntoPlaceWithRollback -Items $stagedItems

        if (-not $NoAlias) {
            if ($brainOurs) {
                $tmpBrain = "$brainDst.new"
                if (Test-Path -LiteralPath $tmpBrain) {
                    Remove-Item -LiteralPath $tmpBrain -Force
                }
                try {
                    New-Item -ItemType HardLink -Path $tmpBrain -Target $recallDst -ErrorAction Stop | Out-Null
                } catch {
                    Copy-Item -LiteralPath $recallDst -Destination $tmpBrain -Force
                }
                Move-IntoPlaceWithRollback -Items @([pscustomobject]@{ Dst = $brainDst; TmpNew = $tmpBrain })
            } else {
                Write-Warning "Leaving existing unrelated $brainDst untouched."
            }
        }

        if (-not $NoPath) {
            $normTarget = $resolvedInstallDir.TrimEnd('\').ToLowerInvariant()
            $envKey = $null
            try {
                # Read and write unexpanded HKCU\Environment\Path as REG_EXPAND_SZ so entries like
                # %USERPROFILE%\bin are never flattened.
                $envKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("Environment", $true)
                if ($null -eq $envKey) {
                    $envKey = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey("Environment")
                }
                $rawUserPath = $envKey.GetValue("Path", "", [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
                $userPath = if ($null -eq $rawUserPath) { "" } else { [string]$rawUserPath }
                $segments = @($userPath -split ';' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
                $matchCount = 0
                $firstMatches = $false
                $deduped = @()
                for ($i = 0; $i -lt $segments.Count; $i++) {
                    $cleanSeg = $segments[$i].Trim()
                    $normSeg = $cleanSeg.TrimEnd('\').ToLowerInvariant()
                    $expandedNorm = [Environment]::ExpandEnvironmentVariables($cleanSeg).TrimEnd('\').ToLowerInvariant()
                    if ($normSeg -eq $normTarget -or $expandedNorm -eq $normTarget) {
                        $matchCount++
                        if ($i -eq 0) {
                            $firstMatches = $true
                        }
                        continue
                    }
                    $deduped += $cleanSeg
                }
                if (-not $firstMatches -or $matchCount -gt 1) {
                    $newUserPath = if ($deduped.Count -eq 0) { $resolvedInstallDir } else { (@($resolvedInstallDir) + $deduped) -join ';' }
                    $envKey.SetValue("Path", $newUserPath, [Microsoft.Win32.RegistryValueKind]::ExpandString)
                    try {
                        Add-Type -Namespace CivykWin32 -Name EnvBroadcast -MemberDefinition @'
[System.Runtime.InteropServices.DllImport("user32.dll", SetLastError = true, CharSet = System.Runtime.InteropServices.CharSet.Unicode)]
public static extern System.IntPtr SendMessageTimeout(System.IntPtr hWnd, uint Msg, System.UIntPtr wParam, string lParam, uint fuFlags, uint uTimeout, out System.UIntPtr lpdwResult);
'@ -ErrorAction SilentlyContinue
                        $bcastRes = [System.UIntPtr]::Zero
                        [void][CivykWin32.EnvBroadcast]::SendMessageTimeout([System.IntPtr]0xffff, 0x001A, [System.UIntPtr]::Zero, 'Environment', 2, 1000, [ref]$bcastRes)
                    } catch {}
                    if ($matchCount -eq 0) {
                        Write-Host "Added $resolvedInstallDir to the front of your user PATH."
                    } else {
                        Write-Host "Moved $resolvedInstallDir to the front of your user PATH."
                    }
                }
            } finally {
                if ($null -ne $envKey) {
                    $envKey.Dispose()
                }
            }

            $procSegments = @($env:Path -split ';' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
            $procMatchCount = 0
            $procFirstMatches = $false
            $procDeduped = @()
            for ($i = 0; $i -lt $procSegments.Count; $i++) {
                $cleanSeg = $procSegments[$i].Trim()
                if ($cleanSeg.TrimEnd('\').ToLowerInvariant() -eq $normTarget) {
                    $procMatchCount++
                    if ($i -eq 0) {
                        $procFirstMatches = $true
                    }
                    continue
                }
                $procDeduped += $cleanSeg
            }
            if (-not $procFirstMatches -or $procMatchCount -gt 1) {
                $env:Path = if ($procDeduped.Count -eq 0) { $resolvedInstallDir } else { (@($resolvedInstallDir) + $procDeduped) -join ';' }
            }
        }

        Write-Host "Installed civyk-recall $tag to $resolvedInstallDir"
    } finally {
        if (Test-Path -LiteralPath $staging) {
            Remove-Item -LiteralPath $staging -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    $installedRecall = Join-Path $resolvedInstallDir "civyk-recall.exe"
    if (-not $NoOnboard) {
        $interactive = $false
        try {
            $interactive = [Environment]::UserInteractive -and (-not [Console]::IsInputRedirected)
        } catch {
            $interactive = $false
        }
        if ($interactive) {
            & $installedRecall onboard
            if ($LASTEXITCODE -ne 0) {
                Write-Warning "civyk-recall onboard exited with code $LASTEXITCODE"
            }
            return
        }
        Write-Host "Next step: run 'civyk-recall onboard' to finish setup."
    }
}

Invoke-CivykRecallInstall `
    -Version $Version `
    -InstallDir $InstallDir `
    -BaseUrl $BaseUrl `
    -Repo $Repo `
    -VerifyCosign:$VerifyCosign `
    -NoOnboard:$NoOnboard `
    -NoAlias:$NoAlias `
    -NoPath:$NoPath
