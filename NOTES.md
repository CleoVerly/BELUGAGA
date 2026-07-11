# Catatan Proyek Belugaga

> Semua pekerjaan tetap di dalam folder proyek ini (lihat `.agents/AGENTS.md`).
> Jangan menginstal/menulis ke luar folder (mis. `C:\msys64`) tanpa izin user.

## 🔜 Tertunda: Packaging / Distribusi (self-contained)

**Tujuan:** aplikasi final seperti DaVinci/Premiere — user tinggal jalankan, tanpa
perlu MSYS2 atau Qt terinstal. Semua DLL dibundel ke dalam folder app.

Rencana saat dikerjakan nanti (buat `scripts/package.ps1` → hasil ke `dist/`):

- [ ] Jalankan `windeployqt.exe` pada `Belugaga.exe` → salin DLL Qt + modul QML.
- [ ] Salin core MLT: `libmlt-7.dll`, `libmlt++-7.dll`, folder `lib/mlt/` (plugin),
      dan `share/mlt/` (data + profiles) ke `dist/`.
- [ ] Salin runtime MinGW: `libgcc_s_seh-1.dll`, `libstdc++-6.dll`, `libwinpthread-1.dll`,
      plus dependency lain (ffmpeg, SDL2, dst).
- [ ] Bungkus installer (Inno Setup / NSIS) atau zip.

**Blocker yang harus dibereskan sebelum bisa portable:**

- [x] ~~`src/engine/MltEngine.cpp` — path plugin MLT di-hardcode.~~ **Selesai (10 Jul 2026,
      diperbaiki 11 Jul):** pakai `<appdir>/lib/mlt` jika ada (rilis), else teruskan
      `$MLT_REPOSITORY` **eksplisit** ke `Factory::init` (env tidak dibaca otomatis oleh
      MLT 7.x — lihat "Fix penting"), else default MLT. Packaging tinggal salin ke `dist/lib/mlt`.
- [ ] `run.ps1` — `MLT_REPOSITORY` / `MLT_DATA` / `MLT_PROFILES_PATH` menunjuk ke
      `C:\msys64\...`. Untuk rilis harus relatif ke folder app.

> Catatan: bundling = **menyalin** DLL ke dalam `dist/` (folder proyek). Ini patuh
> aturan "dependency isolation", karena tidak memodifikasi sistem global.

## ℹ️ Plugin MLT opsional yang gagal load (bukan error fatal)

Saat run muncul `mlt_repository_init: failed to dlopen ...`. Penyebabnya **dependency
library-nya belum terpasang** di MSYS2 (file plugin-nya sendiri ADA):

| Plugin           | Butuh DLL                         | Fungsi                        |
|------------------|-----------------------------------|-------------------------------|
| `libmltsox`      | `libsox-3.dll`                    | filter audio (sox)            |
| `libmltrubberband`| `librubberband-2.dll`            | time-stretch / pitch audio    |
| `libmltqt6`      | `Qt6Core5Compat.dll`              | producer berbasis Qt (title)  |
| `libmltplus`     | `libebur128.dll`, `libfftw3-3.dll`| normalisasi loudness, FFT     |
| `libmltresample` | `libsamplerate-0.dll`             | resample audio                |
| `libmltrtaudio`  | `librtaudio-7.dll`                | output audio realtime         |

Tidak mempengaruhi load/preview video. Kalau nanti butuh (edit audio, title, dsb),
bundel DLL-nya secara **lokal** ke folder proyek — **jangan** `pacman` ke sistem global.

## 🚧 Roadmap editor

Fondasi playback (MltEngine → VideoPlayer → monitor + transport) sudah ada.
Urutan menuju editor sesungguhnya:

- [x] **Refactor engine ke multitrack** — *Selesai (10 Jul 2026).* Lihat bagian bawah.
- [x] **Model data timeline → QML** — *Selesai (11 Jul 2026).* `TimelineModel`
      (`QAbstractListModel`) expose klip V1 sebagai roles: `resource`, `name`,
      `startFrame`, `durationFrames`, `inFrame`, `outFrame`, `startMs`, `durationMs`.
      Sumber data via `Timeline::clipInfo(index)` (struct `ClipInfo`, MLT tetap di .cpp).
      Diexpose ke QML lewat `videoPlayer.timelineModel`; `refresh()` dipanggil di
      `open()`/`appendClip()`. `TimelinePanel.qml` menggambar ruler + track + playhead.
- [x] **UI Timeline** — *Selesai (11 Jul 2026).* `TimelinePanel.qml` multi-lane:
      ruler per-detik, satu lane per track, klip, playhead tersinkron, zoom ±.
      Interaksi: klik klip = seleksi, klik lane/ruler = scrub, **Split** (tombol/`S`)
      memotong klip di bawah playhead, **Delete** (tombol/`Del`) menghapus seleksi.
      **Berikutnya (opsional):** drag-move & trim handle antar-posisi.
- [x] **Media bin / import** — *Selesai (11 Jul 2026).* `MediaModel`
      (`QAbstractListModel`) + `MediaPool.qml`. Import multi-file (FileDialog),
      metadata (resolusi/durasi) diprobe via MLT producer sekali. Double-click /
      tombol `+` = `appendClip` ke V1. `mediaLibrary` diexpose sebagai context property.
- [x] **Fix scrub** — *Selesai (11 Jul 2026).* `seek()` saat tidak playing kini
      memanggil `renderCurrentFrame()` (consumer `set("refresh", 1)` + start jika
      perlu) → monitor mengikuti scrub. Transport dirapikan: `speed` yang menentukan
      play/pause, consumer tetap hidup saat paused, `play()` resume dari playhead
      (tidak lagi paksa `seek(0)`). `open()`/`appendClip()` klip pertama langsung
      menampilkan frame 0. **Fix lanjutan (11 Jul):** consumer SDL default
      `terminate_on_pause=1` → mati saat `open()` menampilkan frame pada `speed=0`,
      membuat `play()` kena race dan video tak jalan. Kini di-set `terminate_on_pause=0`
      di `setupConsumer()` (consumer tetap hidup saat paused; `stop()` menghentikan
      eksplisit).
- [x] **Playback self-clocked (11 Jul 2026, revisi besar).** Consumer `sdl2_audio`
      dibuang total — timing-nya bergantung perangkat audio SDL, dan saat itu gagal
      (video+audio dua-duanya diam). Diganti: `QTimer` pada laju fps menarik frame
      dari tractor (`Mlt::Producer::get_frame` → `FrameBridge::toQImage` →
      `QVideoSink`), audio via `QAudioSink` Qt (push mode, best-effort — video tetap
      jalan walau audio device tak ada). Terverifikasi real-time (~1000ms/detik).
      Play/pause = start/stop timer + suspend/resume audio; scrub = `renderCurrentFrame()`
      (speed 0, satu frame tanpa maju).
- [x] Bersihkan `FrameBridge::toQVideoFrame()` — *Selesai (11 Jul 2026).* Dihapus
      (VideoPlayer sudah konversi sendiri di `onNewFrame`); header tak lagi include
      `<QVideoFrame>`.

## 🐛 Fix penting: plugin MLT tak termuat (11 Jul 2026)

`Mlt::Factory::init(nullptr)` di MLT 7.36.1 **tidak** membaca `$MLT_REPOSITORY`; ia
menghitung default relatif ke exe (`<exe>/../lib/mlt`) yang kosong → **tidak ada
producer/transition yang termuat** (semua load media gagal). `MltEngine::initialize()`
kini meneruskan `qgetenv("MLT_REPOSITORY")` secara eksplisit ke `Factory::init` saat
bundle tidak ada. Terverifikasi: klip load, compositing + mix transition termuat.

## 🧱 Arsitektur multitrack (refactor 10–11 Jul 2026)

- `src/engine/Timeline.{h,cpp}` — membungkus `Mlt::Tractor` (root/output) dengan
  **3 track**: `V1` (video, bawah), `V2` (video, atas) di-composite via
  `frei0r.cairoblend` (fallback `qtblend`/`composite`), dan `A1` (audio) di-mix via
  transition `mix`. Planting transition dijaga non-fatal. API track-aware:
  `appendClip(path, track)`, `removeClip(track, i)`, `splitAt(track, frame)`,
  `clipInfo(track, i)`, `clipCount(track)`, `trackCount/Name/Type()`.
- `TimelineModel` sekarang `QObject` track-aware (bukan lagi satu list flat):
  `trackCount`, `revision`, `trackName/Type(i)`, `clipsForTrack(i)` (QVariantList).
  QML rebind lewat trik `(revision, clipsForTrack(i))`.
- `VideoPlayer` memutar tractor; invokable baru: `appendClipToTrack(url, track)`,
  `splitAtPlayhead(track)`, `removeClip(track, i)`.
- **Berikutnya (opsional):** drag/trim di UI, tambah/hapus track dinamis,
  keyframe/efek, transition antar-klip (dissolve).
