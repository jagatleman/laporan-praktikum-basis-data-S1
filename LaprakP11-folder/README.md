# Database Partitioning MySQL - Sistem Reservasi Lapangan Futsal

Nama: Jagat Sulaeman | NIM: 2602020 | Kelas: TI 1A
D3 Teknik Informatika, Politeknik Purbaya
Dosen: Muhammad Ainurohman, S. Kom

## Latar Belakang
Data reservasi futsal terus bertambah setiap hari. Partisi membagi satu tabel menjadi beberapa bagian, misalnya per bulan, sehingga query tertentu cukup membaca bagian yang dibutuhkan dan data lama lebih mudah diarsipkan.

## Tujuan
1. Menerapkan jenis-jenis partisi pada data reservasi futsal.
2. Mengelola partisi dan membuktikan partition pruning.
3. Mengetahui batasan tabel berpartisi.

## Alat dan Bahan
Windows, XAMPP (MariaDB 10.11), MariaDB Client. Modul b11: MySQL Partitioning (MySQL 5.7 Reference Manual); praktik dijalankan pada MariaDB yang kompatibel dengan MySQL.

## Perbedaan dengan db_futsal
- Praktik memakai database baru `db_futsal_partisi`.
- Primary key menjadi `(id_reservasi, tanggal_main)`.
- Foreign key tidak dipakai karena tidak didukung tabel berpartisi, sehingga kecocokan id harus dijaga oleh aplikasi.

## Langkah Praktik
1. Jalankan MySQL pada XAMPP Control Panel, buka Shell, lalu `cd C:\xampp\htdocs\Database-Partitioning-MySQL` (sesuaikan lokasi folder).
2. Masuk dengan `mysql -u root`.
3. Ketik `tee hasil_query_saya.txt` agar output Anda sendiri tersimpan.
4. Jalankan blok di `query.sql` satu per satu (nomor 01-12) dan ambil screenshot tiap nomor. Blok 01 diawali DROP DATABASE db_futsal_partisi.
5. Jalankan `source uji_batasan.sql` (nomor 13). Error di sini memang diharapkan.
6. Backup dari command prompt: `mysqldump -u root db_futsal_partisi > backup_partisi.sql`

## Pembahasan
### 01. Cek versi dan plugin partisi (modul Bab 1)
plugin partition berstatus ACTIVE.

![Cek versi dan plugin partisi](screenshots/01.png)

### 02. RANGE partitioning reservasi per bulan (modul 3.1)
Data terbagi 2, 2, dan 1 baris pada p2026_11, p2026_12, dan p_max.

![RANGE partitioning reservasi per bulan](screenshots/02.png)

### 03. LIST partitioning per lapangan (modul 3.2)
p_vinyl berisi 3 reservasi Lapangan A.

![LIST partitioning per lapangan](screenshots/03.png)

### 04. RANGE COLUMNS dan LIST COLUMNS (modul 3.3)
p_digital berisi pembayaran Transfer dan E-wallet.

![RANGE COLUMNS dan LIST COLUMNS](screenshots/04.png)

### 05. HASH, LINEAR HASH, KEY (modul 3.4-3.5)
Baris disebar otomatis berdasarkan nilai bulan atau key.

![HASH, LINEAR HASH, KEY](screenshots/05.png)

### 06. Subpartitioning (modul 3.6)
Setiap partisi tahun dibagi lagi menjadi 2 subpartisi.

![Subpartitioning](screenshots/06.png)

### 07. Penanganan NULL (modul 3.7)
Pada RANGE, NULL masuk partisi terendah.

![Penanganan NULL](screenshots/07.png)

### 08. Manajemen partisi (modul 4.1-4.2)
REORGANIZE, ADD, DROP, TRUNCATE, dan COALESCE berhasil. TRUNCATE menghapus data partisi.

![Manajemen partisi](screenshots/08.png)

### 09. Exchange partition (modul 4.3)
Data November 2026 dipindah ke tabel arsip lalu dikembalikan.

![Exchange partition](screenshots/09.png)

### 10. Pemeliharaan partisi (modul 4.4)
REBUILD, ANALYZE, CHECK berstatus OK. OPTIMIZE membangun ulang seluruh partisi.

![Pemeliharaan partisi](screenshots/10.png)

### 11. Informasi partisi (modul 4.5)
SHOW CREATE TABLE dan information_schema.PARTITIONS menampilkan definisi partisi.

![Informasi partisi](screenshots/11.png)

### 12. Partition pruning (modul Bab 5)
Query Desember hanya membaca p2026_12; tanpa filter membaca semua partisi.

![Partition pruning](screenshots/12.png)

### 13. Batasan partisi (uji_batasan.sql) (modul Bab 6)
Error 1503 (primary key) dan 1506 (foreign key) muncul sesuai batasan.

![Batasan partisi (uji_batasan.sql)](screenshots/13.png)

### Backup database
File backup_partisi.sql berhasil dibuat (11.113 bytes).

![Backup](screenshots/14_backup.png)

## Kesimpulan
Partisi RANGE berdasarkan `tanggal_main` paling sesuai untuk reservasi futsal karena laporan biasanya per periode dan data lama bisa diarsipkan per partisi. Konsekuensinya, primary key harus memuat kolom partisi dan foreign key tidak dapat dipakai. Untuk data sekecil contoh ini partisi belum memberi peningkatan kecepatan yang berarti.

## Daftar Pustaka
Oracle. MySQL Partitioning (extract from MySQL 5.7 Reference Manual), dokumen dibuat 2025-06-25.
