# Gera Sounds\<nome>.mp3 para cada nome da tabela SPELLS do Voice.lua. Rode com: powershell -File gerar-sons.ps1
# (Windows PowerShell 5.1: usa a voz do Windows e o conversor de mídia do sistema.)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Speech, System.Runtime.WindowsRuntime
$sounds = Join-Path $PSScriptRoot 'Sounds'
$names = Select-String -Path (Join-Path $PSScriptRoot 'Voice.lua') -Pattern '\[\d+\] = "([^"]+)"' |
    ForEach-Object { $_.Matches[0].Groups[1].Value } | Sort-Object -Unique

$ext = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
$asOp = ($ext | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
$asAction = ($ext | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncActionWithProgress`1' })[0]
function Wait-Op($op, [type]$type) { $task = $asOp.MakeGenericMethod($type).Invoke($null, @($op)); $task.Wait(); $task.Result }
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Transcoding.MediaTranscoder, Windows.Media, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media, ContentType = WindowsRuntime]

$voice = New-Object System.Speech.Synthesis.SpeechSynthesizer
$voice.Rate = 2
$folder = Wait-Op ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($sounds)) ([Windows.Storage.StorageFolder])
$mp3 = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp3([Windows.Media.MediaProperties.AudioEncodingQuality]::Medium)
foreach ($name in $names) {
    $file = $name -replace '[^A-Za-z]', ''
    $wav = Join-Path $sounds "$file.wav"
    $voice.SetOutputToWaveFile($wav); $voice.Speak($name); $voice.SetOutputToNull()
    $in = Wait-Op ([Windows.Storage.StorageFile]::GetFileFromPathAsync($wav)) ([Windows.Storage.StorageFile])
    $out = Wait-Op ($folder.CreateFileAsync("$file.mp3", [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
    $job = Wait-Op ((New-Object Windows.Media.Transcoding.MediaTranscoder).PrepareFileTranscodeAsync($in, $out, $mp3)) ([Windows.Media.Transcoding.PrepareTranscodeResult])
    $asAction.MakeGenericMethod([double]).Invoke($null, @($job.TranscodeAsync())).Wait()
    Remove-Item $wav
}
$voice.Dispose()
"$($names.Count) sons gerados em $sounds"
