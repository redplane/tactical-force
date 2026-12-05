# convert-wav-pcm16.ps1 - P15ac: converts a WAVE file to 16-bit PCM mono for the engine (GoldSrc / Xash load only PCM 8 / 16 bit).
# Used by scripts\import-dev-assets.bat (the :convert row); paths come from the environment, never the command line: TF_CONV_SRC, TF_CONV_DST.
# Input: format tag 3 (IEEE float, 32 bit) or tag 1 (PCM 16 bit), any channel count; the channels are averaged to mono (a 3D sound is
# attenuated by distance only when it is mono) and the sample rate is kept. A multi-channel source is scaled so the mono peak matches its loudest sample (at most 0.98 of full scale): averaging must not make it quieter. A mono source is unchanged.
# Exit codes: 0 ok, 3 not a RIFF/WAVE file, 4 an unsupported format, 5 the data chunk is missing.
$ErrorActionPreference = 'Stop'
$b = [IO.File]::ReadAllBytes($env:TF_CONV_SRC)
if ($b.Length -lt 44 -or [Text.Encoding]::ASCII.GetString($b, 0, 4) -ne 'RIFF' -or [Text.Encoding]::ASCII.GetString($b, 8, 4) -ne 'WAVE') { exit 3 }
$tag = 0; $ch = 0; $rate = 0; $bits = 0; $dataOff = -1; $dataLen = 0
$p = 12
while ($p + 8 -le $b.Length) {
  $id = [Text.Encoding]::ASCII.GetString($b, $p, 4)
  $len = [BitConverter]::ToUInt32($b, $p + 4)
  if ($id -eq 'fmt ') {
    $tag = [BitConverter]::ToUInt16($b, $p + 8); $ch = [BitConverter]::ToUInt16($b, $p + 10)
    $rate = [BitConverter]::ToUInt32($b, $p + 12); $bits = [BitConverter]::ToUInt16($b, $p + 22)
  } elseif ($id -eq 'data') {
    $dataOff = $p + 8
    $dataLen = [Math]::Min([int64]$len, [int64]($b.Length - $dataOff))
    break
  }
  $p += 8 + $len + ($len -band 1)
}
if ($dataOff -lt 0) { exit 5 }
$isFloat = ($tag -eq 3 -and $bits -eq 32)
$isPcm16 = ($tag -eq 1 -and $bits -eq 16)
if (-not ($isFloat -or $isPcm16) -or $ch -lt 1) { exit 4 }
$bytes = [int]($bits / 8)
$frames = [int][Math]::Floor($dataLen / ($bytes * $ch))
$out = New-Object byte[] (44 + $frames * 2)
[Text.Encoding]::ASCII.GetBytes('RIFF').CopyTo($out, 0)
[BitConverter]::GetBytes([uint32](36 + $frames * 2)).CopyTo($out, 4)
[Text.Encoding]::ASCII.GetBytes('WAVEfmt ').CopyTo($out, 8)
[BitConverter]::GetBytes([uint32]16).CopyTo($out, 16)
[BitConverter]::GetBytes([uint16]1).CopyTo($out, 20)
[BitConverter]::GetBytes([uint16]1).CopyTo($out, 22)
[BitConverter]::GetBytes([uint32]$rate).CopyTo($out, 24)
[BitConverter]::GetBytes([uint32]($rate * 2)).CopyTo($out, 28)
[BitConverter]::GetBytes([uint16]2).CopyTo($out, 32)
[BitConverter]::GetBytes([uint16]16).CopyTo($out, 34)
[Text.Encoding]::ASCII.GetBytes('data').CopyTo($out, 36)
[BitConverter]::GetBytes([uint32]($frames * 2)).CopyTo($out, 40)
$srcPeak = 0.0
for ($i = 0; $i -lt $frames * $ch; $i++) {
  $o = $dataOff + $i * $bytes
  $s = if ($isFloat) { [Math]::Abs([BitConverter]::ToSingle($b, $o)) } else { [Math]::Abs([BitConverter]::ToInt16($b, $o) / 32768.0) }
  if ($s -gt $srcPeak) { $srcPeak = $s }
}
$mono = New-Object double[] $frames
$peak = 0.0
for ($i = 0; $i -lt $frames; $i++) {
  $sum = 0.0
  for ($c = 0; $c -lt $ch; $c++) {
    $o = $dataOff + ($i * $ch + $c) * $bytes
    if ($isFloat) { $sum += [BitConverter]::ToSingle($b, $o) } else { $sum += [BitConverter]::ToInt16($b, $o) / 32768.0 }
  }
  $mono[$i] = $sum / $ch
  if ([Math]::Abs($mono[$i]) -gt $peak) { $peak = [Math]::Abs($mono[$i]) }
}
# Averaging two different channels lowers the peak: a multi-channel source is scaled so the mono peak equals the source's loudest channel sample (at most 0.98 of full scale), so it stays as loud.
$gain = 1.0
if ($ch -gt 1 -and $peak -gt 0.0) { $gain = [Math]::Min(0.98, $srcPeak) / $peak; if ($gain -lt 1.0) { $gain = 1.0 } }
for ($i = 0; $i -lt $frames; $i++) {
  $v = [Math]::Round($mono[$i] * $gain * 32767.0)
  if ($v -gt 32767) { $v = 32767 } elseif ($v -lt -32768) { $v = -32768 }
  [BitConverter]::GetBytes([int16]$v).CopyTo($out, 44 + $i * 2)
}
[IO.File]::WriteAllBytes($env:TF_CONV_DST, $out)
exit 0
