# Panduan agen untuk Morphe Patches

## Ruang lingkup dan referensi

Aturan ini berlaku untuk seluruh repository. Kerjakan perubahan sesuai permintaan dan ikuti pola kode terdekat; hindari refactor, perubahan versi dependency, atau perubahan identitas penulis yang tidak diminta.

- Repository project: https://github.com/HamzahSk/morphe-patches (dikonfirmasi dari remote `origin`).
- Dokumentasi utama: https://github.com/MorpheApp/morphe-patcher/tree/main/docs
- Baca halaman `2_1_setup.md`, `2_2_patch_anatomy.md`, `2_2_1_fingerprinting.md`, `3_structure_and_conventions.md`, `4_apis.md`, dan `5_patcher_changes.md` sebelum membuat atau mengubah patch.
- Dokumentasi `main` bergerak lebih cepat daripada project. Saat panduan ini dibuat, project memakai Morphe Patcher **2.6.0** (`gradle/libs.versions.toml`) dan plugin **2.1.2** (`settings.gradle.kts`). Periksa kembali file tersebut sebelum bekerja. Dokumentasi upstream sudah mencakup 2.7.0; jangan memakai API seperti `addMethod()` yang diperkenalkan di 2.7.0 tanpa perubahan dependency yang memang diminta.
- Gunakan bahasa Indonesia untuk penjelasan kepada pengguna kecuali diminta lain. Pertahankan bahasa Inggris pada identifier, nama patch, dan deskripsi patch mengikuti project.

## Peta project

- `patches/src/main/kotlin/app/morphe/patches/<app>/`: implementasi Kotlin patch per aplikasi; saat ini ada Busuu dan DeepSeek.
- `patches/src/main/kotlin/app/morphe/patches/compatibility/Constants.kt`: metadata `Compatibility` dan `AppTarget` bersama.
- `patches/src/main/resources/`: resource statis yang dibundel bersama patch (mis. font atau XML yang ditulis ke APK target).
- `extensions/<app>/`: modul Android berisi helper yang berjalan di aplikasi hasil patch, bukan saat build patch.
- `patches/src/main/kotlin/util/PatchListGenerator.kt`: generator `patches-list.json` dari bundle.
- `.github/scripts/generate_patches_readme.py`: generator blok daftar patch pada README.
- `.github/workflows/` dan `.releaserc`: build, publikasi, semantic release, serta pembaruan metadata otomatis.

## Alur membuat patch

1. Periksa patch terdekat dan metadata aplikasi. Analisis APK target dengan JADX dan Smali; catat package, versi, signature method, serta lokasi injeksi berdasarkan APK nyata. Jangan mengarang class obfuscated, register, atau nomor versi.
2. Buat `<Feature>Patch.kt` di package aplikasi yang sesuai. Taruh fingerprint di `Fingerprints.kt` bila berguna; beri nama object berdasarkan perilaku method dan akhiri dengan `Fingerprint`.
3. Deklarasikan patch sebagai top-level `val` dengan `app.morphe.patcher.patch.patch`, nama yang menjelaskan tindakan, serta deskripsi present tense orang ketiga yang diakhiri titik. Gunakan `@Suppress("unused")` untuk deklarasi yang ditemukan loader. Tetapkan pilihan default dengan sengaja.
4. Pakai `compatibleWith(...)` dan deklarasi bersama di `Constants.kt`. Tambahkan `AppTarget` berdasarkan hasil pemeriksaan dan pengujian; jangan memperluas dukungan ke semua versi (`version = null` atau targets kosong) tanpa bukti. Metadata kompatibilitas bukan pengganti validasi struktur target saat patch berjalan.
5. Lakukan perubahan APK di dalam `execute { ... }` atau helper yang dipanggil saat patch berjalan. Gunakan `dependsOn(...)` untuk urutan dan logika bersama. `finalize { ... }` berjalan setelah eksekusi semua patch, dengan urutan terbalik.
6. Jaga injeksi seminimal mungkin. Pindahkan logika runtime yang kompleks ke extension, tambahkan komentar tentang alasan hook dan asumsi bytecode yang tidak jelas.
7. Build, uji pada APK target, dan laporkan versi aplikasi, patch yang dipilih, hasil, serta keterbatasan pengujian secara jujur.

## Fingerprint dan keamanan bytecode

- Pilih karakteristik yang stabil: signature, string, pemanggilan method, akses field, dan filter opcode. Hindari nama class/method obfuscated dan pola terlalu spesifik yang mudah berubah. Gunakan pencarian class langsung hanya untuk nama stabil atau target versi spesifik dengan pemeriksaan yang jelas.
- Utamakan filter bawaan seperti `methodCall`, `fieldAccess`, `string`, `literal`, dan `opcode` daripada scanning manual atau kondisi `custom`. Pastikan API tersedia pada versi dependency project.
- Ambil lokasi dari `instructionMatches[index].index` dan register dari instruksi yang cocok. Jangan menyalin offset atau register hardcoded dari patch aplikasi lain.
- `strings = listOf("...")` memakai pencocokan exact pada versi project ini; gunakan filter `string` dengan comparison eksplisit bila memerlukan prefix atau substring.
- Gunakan `originalMethod`/`originalClassDef` untuk inspeksi tanpa mutasi; gunakan `.method` atau `mutableClassDefBy` untuk perubahan. Batasi match ke class yang ditemukan bila perlu.
- Fingerprint menyimpan hasil match. Bila kode target sudah diubah patch lain dan indeks lama akan dipakai, panggil `clearMatch()` lalu cocokkan kembali. Jika melakukan beberapa mutasi berdasarkan indeks, perhitungkan pergeseran indeks atau kerjakan dari indeks terbesar.
- Kegagalan menemukan target wajib harus menghentikan patch dengan pesan yang berguna, misalnya `PatchException`. Gunakan varian `OrNull` hanya bila ketiadaan target memang didukung; jangan menelan exception agar patch tampak berhasil.
- Jangan menganggap `v0` aman untuk ditimpa. Gunakan analisis liveness dan helper free-register yang tersedia; periksa pasangan wide, parameter, batas register opcode, serta kebutuhan `invoke-*/range`.
- Jaga tipe return, pasangan `invoke`/`move-result`, label branch, try/catch, dan alur constructor. Gunakan `returnEarly()`/`returnLate()` bila sesuai daripada menulis Smali pengembalian konstanta secara manual.
- Perhatikan semantik label pada titik injeksi: branch yang menuju instruksi lama dapat melewati kode baru. Gunakan API label yang tersedia dan sesuai, misalnya `addInstructionsWithLabels` atau `addInstructionsAtControlFlowLabel`, setelah memeriksa dukungannya di versi project.

## Extension dan resource

- Extension berisi kode Java/Android yang digabungkan ke DEX aplikasi sebelum patch dieksekusi. Gunakan `extendWith("extensions/<app>/<name>.mpe")`; nilainya harus sama dengan `extension.name` pada `extensions/<app>/build.gradle.kts`.
- Pertahankan package `app.morphe.extension.<app>` dan samakan descriptor Smali, nama method, parameter, serta return type dengan helper sebenarnya. Modul lama menyimpan source di `src/main/java/app/app/...`; deklarasi package adalah acuan descriptor, jangan merapikan path itu tanpa kebutuhan.
- Ikuti konfigurasi namespace dan pengecualian dependency pada extension tetangga. Periksa `extensions/proguard-rules.pro` agar helper yang dipanggil dari Smali tetap tersedia setelah build.
- Gunakan fungsi resource dari `app.morphe.patcher.patch`, misalnya `resourceFile`, `deleteResource`, dan API XML yang didukung versi dependency. Tutup stream/document dengan `use`.
- Resource didekode sesuai kebutuhan. Untuk menelusuri file resource, gunakan `decode`/`listDecodableFiles` sesuai dokumentasi, jangan mengasumsikan seluruh `res/` sudah diekstrak.
- Periksa keberadaan file sebelum mengganti atau menghapusnya. Simpan aset patch dalam resource bundle dan jelaskan lisensinya bila menambah aset pihak ketiga.

## Build dan verifikasi

Gunakan Gradle Wrapper project, bukan Gradle global. Siapkan JDK dan Android SDK sesuai kebutuhan plugin/modul. Workflow PR saat ini memakai Java 17, sedangkan release memakai Java 21; pertahankan kompatibilitas bundle dengan runtime Java 17 dan jangan menaikkan target bytecode hanya karena build dijalankan dengan JDK 21.

```bash
# Build Android bundle seperti workflow pull request.
./gradlew :patches:buildAndroid --no-daemon

# Regenerasi daftar patch bila deklarasi/metadata patch berubah.
./gradlew :patches:generatePatchesList

# Regenerasi bagian daftar patch README; ganti main bila branch tujuan berbeda.
python3 .github/scripts/generate_patches_readme.py HamzahSk/morphe-patches main patches-list.json README.md

# Pemeriksaan diff untuk semua perubahan, termasuk dokumentasi.
git diff --check
```

GitHub Packages dapat membutuhkan PAT dengan scope `read:packages`. Konfigurasi build membaca `gpr.user`/`gpr.key` dari properti Gradle atau `GITHUB_ACTOR`/`GITHUB_TOKEN` dari environment. Simpan kredensial pada konfigurasi pengguna atau secret environment; jangan commit atau mencetak token.

Build yang berhasil belum membuktikan patch bekerja. Untuk perubahan patch, jalankan patch terhadap versi APK yang dinyatakan didukung, gunakan validasi fingerprint pada tooling Morphe yang tersedia (misalnya `--validate` di Morphe Desktop CLI), lalu periksa aplikasi bisa dipasang, dibuka, dan fitur terkait bekerja. Uji kombinasi patch bila berbagi method. Jika APK, SDK, kredensial, atau tooling tidak tersedia, sebutkan pemeriksaan yang belum dilakukan dan penyebabnya. Perubahan dokumentasi saja cukup diperiksa melalui diff dan tautan terkait tanpa build Android.

## File hasil generator dan batas perubahan

- Jangan mengedit manual `patches-list.json`, `patches-bundle.json`, `CHANGELOG.md`, versi release, atau isi blok `<!-- PATCHES_START ... -->` sampai `<!-- PATCHES_END -->` di README; gunakan generator/proses release yang sesuai.
- Edit bagian README di luar blok generator secara langsung bila diperlukan. URL sumber patch dan parameter add-source untuk fork ini harus memakai `HamzahSk/morphe-patches`.
- Pertahankan atribusi, lisensi, dan copyright yang ada. Metadata penulis lama pada build tidak otomatis menjadi identitas pemilik fork; ubah hanya berdasarkan informasi dan permintaan yang jelas.
- Jangan commit APK, hasil dekompilasi, token, keystore, cache, atau artefak build. Jangan menjalankan publish/release, push, atau mengunggah APK sebagai bagian dari validasi lokal tanpa permintaan pengguna.
- Ikuti Conventional Commits dan alur kontribusi `dev` yang didokumentasikan, dengan branch tujuan aktual sesuai permintaan pengguna. Jangan mengubah branch kerja atau merilis perubahan secara otomatis.
- Sebelum selesai, baca ulang perubahan, jalankan pemeriksaan yang relevan, dan laporkan file yang diubah serta hasil validasi.
