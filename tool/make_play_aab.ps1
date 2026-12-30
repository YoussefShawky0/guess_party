[CmdletBinding()]
param(
    [long]$BuildNumber,
    [switch]$CheckOnly
)

$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

function Read-JsonObject($Path, $Name) {
    try {
        $data = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        if ($data -isnot [pscustomobject]) { throw 'Expected a JSON object.' }
        return $data
    } catch {
        throw "ملف $Name لازم يكون JSON صحيح. راجع الملف وجرب تاني."
    }
}

function Get-SigningSetting($Text, $Name) {
    # Match the final definition, as java.util.Properties does.
    $entries = [regex]::Matches($Text, "(?m)^[ \t\f]*$Name(?=[ \t\f:=]|\r?$)[ \t\f]*[:=]?[ \t\f]*([^\r\n]*)")
    if ($entries.Count -gt 0) {
        return $entries[$entries.Count - 1].Groups[1].Value
    }
    return ''
}

function Find-JarSigner {
    if ($env:JAVA_HOME) {
        $candidate = Join-Path $env:JAVA_HOME 'bin/jarsigner.exe'
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
    $command = Get-Command jarsigner.exe -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if ($command) { return $command.Source }
    foreach ($folder in @($env:ProgramFiles, $env:LOCALAPPDATA)) {
        if (!$folder) { continue }
        $candidate = Join-Path $folder 'Android/Android Studio/jbr/bin/jarsigner.exe'
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
        $candidate = Join-Path $folder 'Programs/Android Studio/jbr/bin/jarsigner.exe'
        if (Test-Path -LiteralPath $candidate -PathType Leaf) { return $candidate }
    }
    throw 'برنامج jarsigner مش موجود. ثبّت Android Studio أو اضبط JAVA_HOME على مكان الـ JDK.'
}

function Invoke-QuietNative($Command, $Arguments, $LogFile) {
    # Native stderr can become a PowerShell error on Windows PowerShell 5.1.
    $ErrorActionPreference = 'Continue'
    if ($LogFile) {
        $lines = & $Command @Arguments 2>&1 | ForEach-Object { "$_" }
        $code = $LASTEXITCODE
        [IO.File]::WriteAllLines($LogFile, [string[]]@($lines), [Text.UTF8Encoding]::new($false))
        return $code
    }
    & $Command @Arguments 2>&1 | Out-Null
    return $LASTEXITCODE
}

$root = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..'))
$originalTemp = $env:TEMP
$originalTmp = $env:TMP
$originalNoAds = $env:GUESS_PARTY_NO_ADS
$originalAppId = $env:GUESS_PARTY_ADMOB_APP_ID
$tempDefines = $null
$buildLock = $null
$exitCode = 0
$unexpectedError = 'حصل خطأ أثناء تجهيز النسخة. اتأكد إن عندك مساحة كفاية وصلاحية للملفات وجرب تاني.'
$failure = $unexpectedError
Push-Location -LiteralPath $root
try {
    $flutter = Get-Command flutter.bat -CommandType Application -ErrorAction SilentlyContinue |
        Select-Object -First 1
    if (!$flutter) { throw 'Flutter مش موجود. ضيف مجلد flutter\bin لمسار PATH وافتح الملف تاني.' }
    $dart = Join-Path (Split-Path -Parent $flutter.Source) 'dart.bat'
    if (!(Test-Path -LiteralPath $dart -PathType Leaf)) {
        throw 'Dart مش موجود جنب Flutter. راجع تثبيت Flutter وجرب تاني.'
    }

    if (!(Test-Path -LiteralPath 'android/key.properties' -PathType Leaf)) {
        throw 'ملف android/key.properties مش موجود. انسخ ملف التوقيع من نسخة المشروع اللي بتبني منها.'
    }
    if (!(Test-Path -LiteralPath 'config/production.local.json' -PathType Leaf)) {
        throw 'ملف config/production.local.json مش موجود. انسخه من نسخة المشروع اللي بتبني منها.'
    }

    $failure = 'راجع إعدادات التوقيع في android/key.properties.'
    $signing = Get-Content -LiteralPath 'android/key.properties' -Raw -Encoding UTF8
    # Join continued property lines before reading the signing fields.
    $signing = [regex]::Replace([string]$signing, '(?<!\\)((?:\\\\)*)\\\r?\n[ \t\f]*', '$1')
    foreach ($setting in @('storeFile', 'storePassword', 'keyAlias', 'keyPassword')) {
        if ([string]::IsNullOrWhiteSpace((Get-SigningSetting $signing $setting))) {
            throw "إعداد $setting ناقص في android/key.properties. راجع ملف التوقيع."
        }
    }
    $storeFile = [regex]::Replace((Get-SigningSetting $signing 'storeFile'), '\\(?:u([0-9a-fA-F]{4})|(.))', {
        param($match)
        if ($match.Groups[1].Success) { return [char][Convert]::ToInt32($match.Groups[1].Value, 16) }
        return $match.Groups[2].Value
    })
    if (![IO.Path]::IsPathRooted($storeFile)) {
        $storeFile = Join-Path (Join-Path $root 'android/app') $storeFile
    }
    if (!(Test-Path -LiteralPath $storeFile -PathType Leaf)) {
        throw 'ملف مفتاح التوقيع مش موجود. راجع storeFile في android/key.properties.'
    }
    $failure = $unexpectedError

    $defines = @{}
    $production = Read-JsonObject 'config/production.local.json' 'config/production.local.json'
    foreach ($property in $production.PSObject.Properties) {
        $defines[$property.Name] = $property.Value
    }
    if ($defines.APP_ENVIRONMENT -ine 'production' -or $defines.APP_DISTRIBUTION -ine 'play') {
        throw 'في config/production.local.json خلّي APP_ENVIRONMENT = production و APP_DISTRIBUTION = play.'
    }

    $play = $null
    if (Test-Path -LiteralPath 'config/play.local.json' -PathType Leaf) {
        $play = Read-JsonObject 'config/play.local.json' 'config/play.local.json'
    }
    $adKeys = @('ADMOB_APP_ID', 'ADMOB_INTERSTITIAL_ID', 'ADMOB_REWARDED_ID')
    foreach ($key in ($adKeys + 'SENTRY_DSN')) {
        $value = $null
        if ($play) { $value = $play.$key }
        if ($null -ne $value -and $value -isnot [string]) {
            throw "قيمة $key في config/play.local.json لازم تكون نص."
        }
        $defines[$key] = ([string]$value).Trim()
    }
    $adCount = @($adKeys | Where-Object { $defines[$_] }).Count
    if ($adCount -ne 0 -and $adCount -ne $adKeys.Count) {
        throw 'في config/play.local.json اكتب قيم AdMob التلاتة مع بعض، أو سيب التلاتة فاضيين.'
    }
    $noAds = $adCount -eq 0
    $hasSentry = [bool]$defines.SENTRY_DSN
    if ($noAds -and ![string]::IsNullOrWhiteSpace((Get-SigningSetting $signing 'admobAppId'))) {
        throw 'عشان تبني من غير إعلانات، شيل سطر admobAppId من نسخة android/key.properties هنا أو كمّل قيم AdMob في config/play.local.json.'
    }
    if (!$noAds -and ($defines.ADMOB_APP_ID -cnotmatch '^ca-app-pub-[0-9]+~[0-9]+$' -or
            $defines.ADMOB_APP_ID.StartsWith('ca-app-pub-3940256099942544~'))) {
        throw 'راجع ADMOB_APP_ID في config/play.local.json وحط رقم التطبيق الحقيقي من AdMob.'
    }

    $jarsigner = Find-JarSigner
    $buildTemp = if (Test-Path -LiteralPath 'D:\' -PathType Container) { 'D:\gp-tmp' } else { 'C:\gp-tmp' }
    $kit = Join-Path $root 'release-kit'
    $outputDir = Join-Path $kit 'aab'
    $counter = Join-Path $root 'config/play-build-number.local.txt'
    if (!$CheckOnly) {
        [IO.Directory]::CreateDirectory($outputDir) | Out-Null
        try {
            $buildLock = [IO.File]::Open((Join-Path $kit 'build.lock'), 'OpenOrCreate', 'ReadWrite', 'None')
        } catch {
            throw 'مقدرناش نبدأ التجهيز. اتأكد إن مفيش نسخة تانية بتتبني وإن مجلد release-kit قابل للكتابة.'
        }
    }

    $versionLine = [regex]::Match((Get-Content -LiteralPath 'pubspec.yaml' -Raw),
        '(?m)^version:[ \t]*([0-9]+\.[0-9]+\.[0-9]+(?:-[0-9A-Za-z.-]+)?)\+([0-9]+)[ \t]*(?:#[^\r\n]*)?\r?$')
    if (!$versionLine.Success) { throw 'راجع رقم النسخة ورقم البناء في pubspec.yaml.' }
    $version = $versionLine.Groups[1].Value
    $pubspecNumber = [long]$versionLine.Groups[2].Value
    $lastNumber = 0L
    if (Test-Path -LiteralPath $counter -PathType Leaf) {
        $saved = (Get-Content -LiteralPath $counter -Raw)
        if ($saved -notmatch '^\s*[0-9]+\s*$' -or ![long]::TryParse($saved, [ref]$lastNumber)) {
            throw 'راجع آخر رقم بناء في config/play-build-number.local.txt.'
        }
    }
    $minimum = [Math]::Max($pubspecNumber, $lastNumber)
    if (!$PSBoundParameters.ContainsKey('BuildNumber') -and $minimum -lt 2100000000) {
        $BuildNumber = $minimum + 1
    }
    if ($BuildNumber -le $minimum -or $BuildNumber -gt 2100000000) {
        throw "رقم البناء لازم يكون أكبر من $minimum وما يزيدش عن 2100000000."
    }
    $suffix = if ($noAds) { '-no-ads' } else { '' }
    $fileName = "guess-party-$version-$BuildNumber$suffix.aab"
    $output = Join-Path $outputDir $fileName
    if ((Test-Path -LiteralPath $output) -or (Test-Path -LiteralPath "$output.sha256")) {
        throw 'فيه نسخة بنفس الاسم في release-kit\aab. اختار رقم بناء أعلى.'
    }

    if (!$CheckOnly) {
        $failure = 'مقدرناش نجهّز مجلد الملفات المؤقتة القصير. راجع صلاحية الكتابة على القرص.'
        [IO.Directory]::CreateDirectory($buildTemp) | Out-Null
        $env:TEMP = $buildTemp
        $env:TMP = $buildTemp
        $failure = $unexpectedError
    }
    $defines.SENTRY_RELEASE = "guess-party@$version"
    $defines.SENTRY_DIST = "$BuildNumber"
    # Use a unique temp file, even when two check-only runs overlap.
    $tempDefines = Join-Path ([IO.Path]::GetTempPath()) ("guess-party-" + [guid]::NewGuid() + '.json')
    if ($tempDefines.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'اختار مجلد TEMP برّه المشروع وجرب تاني.'
    }
    $json = $defines | ConvertTo-Json -Depth 20
    [IO.File]::WriteAllText($tempDefines, $json, [Text.UTF8Encoding]::new($false))
    if (!(Test-Path -LiteralPath '.dart_tool/package_config.json' -PathType Leaf)) {
        Write-Host 'بنجهّز ملفات Flutter من الكاش.'
        if ((Invoke-QuietNative $flutter.Source @('pub', 'get', '--offline')) -ne 0) {
            throw 'ملفات Flutter ناقصة في الكاش. جهّز مكتبات المشروع وبعدين شغّل الملف تاني.'
        }
    }
    $validationArgs = @('--packages=.dart_tool/package_config.json', 'tool/validate_dart_defines.dart', $tempDefines)
    if ($hasSentry) { $validationArgs += '--require-play-release' }
    if ((Invoke-QuietNative $dart $validationArgs) -ne 0) {
        throw 'إعدادات النسخة مش صحيحة. راجع config/production.local.json و config/play.local.json.'
    }

    $adsStatus = if ($noAds) { 'من غير إعلانات' } else { 'بالإعلانات' }
    $sentryStatus = if ($hasSentry) { 'مع تقارير الأعطال' } else { 'من غير تقارير أعطال' }
    Write-Host "النسخة $version، رقم البناء $BuildNumber، $adsStatus، $sentryStatus."
    if ($CheckOnly) {
        Write-Host "الفحص تم. ملف النسخة هيكون في release-kit\aab\$fileName."
        Write-Host "مجلد الملفات المؤقتة وقت البناء: $buildTemp"
        Write-Host 'عشان تبني النسخة، افتح make-play-aab.cmd.'
        return
    }

    $env:GUESS_PARTY_NO_ADS = if ($noAds) { 'true' } else { 'false' }
    $env:GUESS_PARTY_ADMOB_APP_ID = $defines.ADMOB_APP_ID

    $failure = 'مقدرناش ننضّف ملفات البناء القديمة. اقفل أي بناء شغّال وجرب تاني.'
    foreach ($folder in @('merged_jni_libs', 'stripped_native_libs')) {
        $target = [IO.Path]::GetFullPath((Join-Path $root "build/app/intermediates/$folder/productionRelease"))
        if (!$target.StartsWith($root + [IO.Path]::DirectorySeparatorChar, [StringComparison]::OrdinalIgnoreCase)) {
            throw $failure
        }
        # Never follow junctions or symlinks out of this checkout.
        $directory = $target
        while ($directory -ne $root) {
            if ((Test-Path -LiteralPath $directory) -and
                ((Get-Item -LiteralPath $directory -Force).Attributes -band [IO.FileAttributes]::ReparsePoint)) {
                throw $failure
            }
            $directory = Split-Path -Parent $directory
        }
        if (Test-Path -LiteralPath $target -PathType Container) {
            Remove-Item -LiteralPath $target -Recurse -Force
        }
    }

    $buildLog = Join-Path $kit 'build-log.txt'
    $failure = 'البناء وقف. السبب مكتوب في release-kit\build-log.txt.'
    Write-Host 'بنبني النسخة. استنى شوية لحد ما الفحص يخلص.'
    $buildArgs = @('build', 'appbundle', '--release', '--flavor', 'production',
        "--dart-define-from-file=$tempDefines", '--build-number', "$BuildNumber")
    if ((Invoke-QuietNative $flutter.Source $buildArgs $buildLog) -ne 0) { throw $failure }

    $bundle = Join-Path $root 'build/app/outputs/bundle/productionRelease/app-production-release.aab'
    if (!(Test-Path -LiteralPath $bundle -PathType Leaf)) { throw 'ملف AAB مش موجود بعد البناء.' }
    $failure = 'توقيع ملف AAB مش سليم. راجع مفتاح التوقيع وإعداداته.'
    $oldPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $verification = & $jarsigner '-J-Duser.language=en' '-J-Duser.country=US' '-verify' $bundle 2>&1 | Out-String
        $verifyCode = $LASTEXITCODE
    } finally {
        $ErrorActionPreference = $oldPreference
    }
    # jarsigner can exit successfully for unsigned archives.
    if ($verifyCode -ne 0 -or $verification -notmatch '(?m)^jar verified\.[ \t]*\r?$' -or
        $verification -match 'unsigned entries') {
        throw $failure
    }

    $failure = 'مقدرناش نحفظ ملف النسخة أو رقم البناء. راجع مساحة القرص وصلاحية الكتابة.'
    [IO.File]::WriteAllText($counter, "$BuildNumber", [Text.Encoding]::ASCII)
    Copy-Item -LiteralPath $bundle -Destination $output
    $hash = (Get-FileHash -LiteralPath $output -Algorithm SHA256).Hash.ToLowerInvariant()
    [IO.File]::WriteAllText("$output.sha256", "$hash  $fileName" + [Environment]::NewLine, [Text.Encoding]::ASCII)
    Write-Host "ملف النسخة الموقّع وملف SHA-256 في release-kit\aab\$fileName"
    Write-Host 'الخطوة الجاية: ارفع ملف AAB على Google Play Console.'
} catch {
    $message = $failure
    if ($_.Exception.Message -match '^\p{IsArabic}') { $message = $_.Exception.Message }
    Write-Host $message -ForegroundColor Red
    $exitCode = 1
} finally {
    try {
        if ($tempDefines -and [IO.File]::Exists($tempDefines)) {
            [IO.File]::Delete($tempDefines)
        }
    } catch {
        Write-Host 'مقدرناش نمسح ملف الإعدادات المؤقت. راجع مجلد TEMP.' -ForegroundColor Red
        $exitCode = 1
    } finally {
        if ($buildLock) { $buildLock.Dispose() }
        $env:TEMP = $originalTemp
        $env:TMP = $originalTmp
        $env:GUESS_PARTY_NO_ADS = $originalNoAds
        $env:GUESS_PARTY_ADMOB_APP_ID = $originalAppId
        Pop-Location
    }
}
exit $exitCode
