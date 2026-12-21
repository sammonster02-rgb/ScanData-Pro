# ScanData Pro — Starter APK

Versi awal aplikasi scanner OCR universal untuk Android.

## Fitur awal
- Ambil gambar dengan kamera atau galeri.
- OCR teks cetak berbasis Google ML Kit.
- Hasil dapat diedit sebelum digunakan.
- Simpan riwayat lokal.
- Salin dan bagikan teks.
- Bagikan data terstruktur sederhana dalam format JSON.

## Build melalui GitHub Actions
1. Buat repository GitHub baru bernama `ScanData-Pro`.
2. Unggah seluruh isi ZIP ini ke root repository.
3. Buka tab **Actions**.
4. Pilih **Build ScanData Pro APK** lalu tekan **Run workflow**.
5. Setelah berhasil, buka hasil run dan unduh artifact **ScanData-Pro-APK**.

## Catatan OCR
OCR versi awal berfokus pada teks cetak. Tulisan tangan, terutama tulisan sambung, perlu model/layanan handwriting recognition khusus dan hasilnya wajib diperiksa.

## Integrasi dengan aplikasi lain
Versi awal menyediakan teks dan JSON untuk dibagikan. Agar data masuk otomatis ke database aplikasi kasir, anyaman, ternak, dan aplikasi lain, masing-masing aplikasi tujuan perlu ditambahkan modul penerima/import dengan format data yang disepakati.
