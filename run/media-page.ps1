# The page the unit "what is playing" plays in Edge: a tone made on the spot, with title, artist and cover given
# to Windows as a player page does. Keys: n next song, k a hundred songs, e no artist nor cover. Dot-sourced.
$Edge = "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe"
New-Item -ItemType Directory -Force C:\media | Out-Null
Set-Content C:\media\play.html -Encoding UTF8 @'
<!doctype html><meta charset="utf-8"><title>Loom media</title>
<body style="font:20px sans-serif;background:#222;color:#eee"><p id="p">loading</p><audio id="a" loop></audio>
<canvas id="c" width="320" height="180"></canvas>
<script>
const q = new URLSearchParams(location.search), who = q.get('who') || 'one'
const rate = 8000, secs = 200, n = rate * secs, b = new ArrayBuffer(44 + n * 2), v = new DataView(b)
const put = (at, s) => [...s].forEach((ch, i) => v.setUint8(at + i, ch.charCodeAt(0)))
put(0, 'RIFF'); v.setUint32(4, 36 + n * 2, true); put(8, 'WAVEfmt '); v.setUint32(16, 16, true); v.setUint16(20, 1, true); v.setUint16(22, 1, true)
v.setUint32(24, rate, true); v.setUint32(28, rate * 2, true); v.setUint16(32, 2, true); v.setUint16(34, 16, true); put(36, 'data'); v.setUint32(40, n * 2, true)
for (let i = 0; i < n; i++) v.setInt16(44 + i * 2, Math.sin(i / 3) * 3000, true)
a.src = URL.createObjectURL(new Blob([b], { type: 'audio/wav' }))
const colours = ['#d8432a', '#1f8f5f', '#2f6fe0', '#b93bc4']
const names = ['Weaver of the long and quiet night shift', 'Warp and weft', 'Shuttle', 'Selvedge']
let song = who === 'one' ? 0 : 2, bare = false
function cover(i) {
  const x = c.getContext('2d'); x.fillStyle = colours[i % 4]; x.fillRect(0, 0, 320, 180)
  x.fillStyle = 'white'; x.beginPath(); x.arc(160, 90, 50, 0, 7); x.fill(); x.fillStyle = 'black'; x.font = '40px sans-serif'; x.fillText('' + i, 148, 104)
  return c.toDataURL('image/png')
}
function tell() {
  navigator.mediaSession.metadata = new MediaMetadata(bare ? { title: 'Only a title' } : { title: names[song % 4] + (song > 3 ? ' ' + song : ''), artist: 'The Looms of ' + who, artwork: [{ src: cover(song), sizes: '320x180', type: 'image/png' }] })
  p.textContent = who + ' song ' + song + (a.paused ? ' paused' : ' playing')
  document.title = 'Loom ' + p.textContent
}
const h = navigator.mediaSession
h.setActionHandler('nexttrack', () => { song++; tell() })
h.setActionHandler('previoustrack', () => { song--; tell() })
h.setActionHandler('play', () => { a.play() })
h.setActionHandler('pause', () => { a.pause() })
a.onplay = a.onpause = tell
a.play().then(tell, e => { p.textContent = 'refused ' + e })
onkeydown = ev => {
  if (ev.key === 'n') { song++; tell() }
  if (ev.key === 'e') { bare = !bare; tell() }
  if (ev.key === 'k') { let i = 0; const t = setInterval(() => { song++; tell(); if (++i === 200) { clearInterval(t); p.textContent = 'done 200' } }, 150) }
}
</script>
'@
function Play-Page([string]$who = 'one') {
  Start-Process $Edge -ArgumentList "--user-data-dir=C:\media\prof-$who", '--no-first-run', '--no-default-browser-check', '--disable-sync', '--autoplay-policy=no-user-gesture-required', '--new-window', "file:///C:/media/play.html?who=$who"
  Start-Sleep 6
}
