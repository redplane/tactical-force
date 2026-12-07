# gen-flash-ring.ps1 - P15ag: generates the flashbang tinnitus ring as 16-bit PCM mono WAVE (our own sound; nothing third-party).
# Used by scripts\import-dev-assets.bat (the :genring row); the destination comes from the environment (TF_RING_DST), never the command line.
# A 3.8 kHz sine with a faint 3.2 kHz and 5.1 kHz partial and a slow wobble, 6 s at 22050 Hz: the game fades it with the effect (the volume steps down to 0 over strength x 5 s),
# so the file itself only needs to be longer than the longest effect. Exit codes: 0 ok, 2 TF_RING_DST is not set.
$ErrorActionPreference = 'Stop'
if (-not $env:TF_RING_DST) { exit 2 }
$rate = 22050
$secs = 6.0
$n = [int]($rate * $secs)
$out = New-Object byte[] (44 + $n * 2)
[Text.Encoding]::ASCII.GetBytes('RIFF').CopyTo($out, 0)
[BitConverter]::GetBytes([uint32](36 + $n * 2)).CopyTo($out, 4)
[Text.Encoding]::ASCII.GetBytes('WAVEfmt ').CopyTo($out, 8)
[BitConverter]::GetBytes([uint32]16).CopyTo($out, 16)
[BitConverter]::GetBytes([uint16]1).CopyTo($out, 20)
[BitConverter]::GetBytes([uint16]1).CopyTo($out, 22)
[BitConverter]::GetBytes([uint32]$rate).CopyTo($out, 24)
[BitConverter]::GetBytes([uint32]($rate * 2)).CopyTo($out, 28)
[BitConverter]::GetBytes([uint16]2).CopyTo($out, 32)
[BitConverter]::GetBytes([uint16]16).CopyTo($out, 34)
[Text.Encoding]::ASCII.GetBytes('data').CopyTo($out, 36)
[BitConverter]::GetBytes([uint32]($n * 2)).CopyTo($out, 40)
for ($i = 0; $i -lt $n; $i++) {
  $t = $i / $rate
  $wob = 1.0 + 0.06 * [Math]::Sin(2 * [Math]::PI * 5.5 * $t)
  $v = 0.70 * [Math]::Sin(2 * [Math]::PI * 3800 * $t) + 0.18 * [Math]::Sin(2 * [Math]::PI * 3200 * $t) + 0.12 * [Math]::Sin(2 * [Math]::PI * 5100 * $t)
  $v = $v * $wob * 0.5
  $att = [Math]::Min(1.0, $t / 0.02)	# 20 ms attack, no click
  $s = [int16][Math]::Round($v * $att * 32767)
  [BitConverter]::GetBytes($s).CopyTo($out, 44 + $i * 2)
}
[IO.File]::WriteAllBytes($env:TF_RING_DST, $out)
exit 0
