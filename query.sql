-- Praktikum Database Partitioning - Reservasi Futsal (MariaDB 10.11)
-- Database terpisah, db_futsal yang lama tidak diubah.
DROP DATABASE IF EXISTS db_futsal_partisi;
CREATE DATABASE db_futsal_partisi;
USE db_futsal_partisi;

-- 01. Cek versi dan dukungan partisi
SELECT VERSION();
SELECT PLUGIN_NAME, PLUGIN_STATUS FROM information_schema.PLUGINS WHERE PLUGIN_NAME='partition';

-- 02. RANGE: reservasi per bulan
-- Kolom partisi (tanggal_main) wajib bagian dari primary key; foreign key tidak didukung
CREATE TABLE tb_reservasi (
  id_reservasi INT AUTO_INCREMENT,
  id_pelanggan INT NOT NULL,
  id_lapangan INT NOT NULL,
  tanggal_main DATE NOT NULL,
  jam_mulai TIME NOT NULL,
  jam_selesai TIME NOT NULL,
  total_biaya DECIMAL(10,2) NOT NULL,
  status_reservasi ENUM('Dipesan','Selesai','Batal') DEFAULT 'Dipesan',
  PRIMARY KEY (id_reservasi, tanggal_main)
) PARTITION BY RANGE (TO_DAYS(tanggal_main)) (
  PARTITION p2026_11 VALUES LESS THAN (TO_DAYS('2026-12-01')),
  PARTITION p2026_12 VALUES LESS THAN (TO_DAYS('2027-01-01')),
  PARTITION p_max VALUES LESS THAN MAXVALUE
);
-- Baris pertama sama dengan data laporan, sisanya data contoh
INSERT INTO tb_reservasi (id_pelanggan,id_lapangan,tanggal_main,jam_mulai,jam_selesai,total_biaya,status_reservasi) VALUES
(1,1,'2026-11-15','19:00','21:00',300000,'Selesai'),
(2,2,'2026-11-20','16:00','17:00',120000,'Selesai'),
(1,2,'2026-12-05','20:00','22:00',240000,'Selesai'),
(2,1,'2026-12-27','08:00','09:00',150000,'Dipesan'),
(1,1,'2027-01-10','19:00','20:00',150000,'Dipesan');
SELECT PARTITION_NAME, TABLE_ROWS FROM information_schema.PARTITIONS
 WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='tb_reservasi';
SELECT * FROM tb_reservasi PARTITION (p2026_12);

-- 03. LIST: berdasarkan lapangan
CREATE TABLE r_list (id INT, id_lapangan INT NOT NULL, total_biaya DECIMAL(10,2))
PARTITION BY LIST (id_lapangan) (
  PARTITION p_vinyl VALUES IN (1),
  PARTITION p_sintetis VALUES IN (2)
);
INSERT INTO r_list SELECT id_reservasi,id_lapangan,total_biaya FROM tb_reservasi;
SELECT * FROM r_list PARTITION (p_vinyl);

-- 04. RANGE COLUMNS dan LIST COLUMNS
CREATE TABLE r_range_col (id INT, tanggal_main DATE NOT NULL)
PARTITION BY RANGE COLUMNS (tanggal_main) (
  PARTITION p2026 VALUES LESS THAN ('2027-01-01'),
  PARTITION p_max VALUES LESS THAN (MAXVALUE)
);
INSERT INTO r_range_col SELECT id_reservasi,tanggal_main FROM tb_reservasi;
CREATE TABLE bayar_list_col (id INT, metode_bayar VARCHAR(30) NOT NULL, jumlah_bayar DECIMAL(10,2))
PARTITION BY LIST COLUMNS (metode_bayar) (
  PARTITION p_tunai VALUES IN ('Tunai'),
  PARTITION p_digital VALUES IN ('Transfer','E-wallet')
);
INSERT INTO bayar_list_col VALUES (1,'Transfer',300000),(2,'Tunai',120000),(3,'E-wallet',240000);
SELECT * FROM bayar_list_col PARTITION (p_digital);

-- 05. HASH, LINEAR HASH, KEY
CREATE TABLE r_hash (id INT, tanggal_main DATE NOT NULL)
PARTITION BY HASH (MONTH(tanggal_main)) PARTITIONS 4;
CREATE TABLE r_linear (id INT, tanggal_main DATE NOT NULL)
PARTITION BY LINEAR HASH (MONTH(tanggal_main)) PARTITIONS 4;
CREATE TABLE r_key (id INT PRIMARY KEY, tanggal_main DATE)
PARTITION BY KEY (id) PARTITIONS 3;
INSERT INTO r_hash SELECT id_reservasi,tanggal_main FROM tb_reservasi;
INSERT INTO r_linear SELECT id_reservasi,tanggal_main FROM tb_reservasi;
INSERT INTO r_key SELECT id_reservasi,tanggal_main FROM tb_reservasi;
SELECT TABLE_NAME, PARTITION_NAME, TABLE_ROWS FROM information_schema.PARTITIONS
 WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME IN ('r_hash','r_linear','r_key');

-- 06. Subpartitioning
CREATE TABLE r_sub (id INT, tanggal_main DATE NOT NULL)
PARTITION BY RANGE (YEAR(tanggal_main))
SUBPARTITION BY HASH (TO_DAYS(tanggal_main)) SUBPARTITIONS 2 (
  PARTITION p2026 VALUES LESS THAN (2027),
  PARTITION p_max VALUES LESS THAN MAXVALUE
);
INSERT INTO r_sub SELECT id_reservasi,tanggal_main FROM tb_reservasi;
SELECT PARTITION_NAME, SUBPARTITION_NAME, TABLE_ROWS FROM information_schema.PARTITIONS
 WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='r_sub';

-- 07. Penanganan NULL (RANGE: NULL masuk partisi terendah)
CREATE TABLE r_null (id INT, tanggal DATE)
PARTITION BY RANGE (YEAR(tanggal)) (
  PARTITION p_lama VALUES LESS THAN (2027),
  PARTITION p_max VALUES LESS THAN MAXVALUE
);
INSERT INTO r_null VALUES (1,NULL);
SELECT * FROM r_null PARTITION (p_lama);

-- 08. Manajemen partisi
ALTER TABLE tb_reservasi REORGANIZE PARTITION p_max INTO (
  PARTITION p2027_01 VALUES LESS THAN (TO_DAYS('2027-02-01')),
  PARTITION p_max VALUES LESS THAN MAXVALUE
);
ALTER TABLE r_list ADD PARTITION (PARTITION p_baru VALUES IN (3));
ALTER TABLE r_list DROP PARTITION p_baru;
ALTER TABLE r_list TRUNCATE PARTITION p_sintetis;
ALTER TABLE r_hash ADD PARTITION PARTITIONS 2;
ALTER TABLE r_hash COALESCE PARTITION 3;
SELECT COUNT(*) AS sisa_r_list FROM r_list;

-- 09. Exchange partition (arsip November 2026)
CREATE TABLE arsip_reservasi LIKE tb_reservasi;
ALTER TABLE arsip_reservasi REMOVE PARTITIONING;
ALTER TABLE tb_reservasi EXCHANGE PARTITION p2026_11 WITH TABLE arsip_reservasi;
SELECT * FROM arsip_reservasi;
-- dikembalikan lagi
ALTER TABLE tb_reservasi EXCHANGE PARTITION p2026_11 WITH TABLE arsip_reservasi;

-- 10. Pemeliharaan partisi
ALTER TABLE tb_reservasi REBUILD PARTITION p2026_12;
ALTER TABLE tb_reservasi ANALYZE PARTITION p2026_12;
ALTER TABLE tb_reservasi CHECK PARTITION p2026_12;
ALTER TABLE tb_reservasi OPTIMIZE PARTITION p2026_12;

-- 11. Informasi partisi
SHOW CREATE TABLE tb_reservasi\G
SELECT PARTITION_NAME, PARTITION_METHOD, PARTITION_DESCRIPTION, TABLE_ROWS
 FROM information_schema.PARTITIONS WHERE TABLE_SCHEMA=DATABASE() AND TABLE_NAME='tb_reservasi';

-- 12. Partition pruning (lihat kolom partitions)
EXPLAIN PARTITIONS SELECT * FROM tb_reservasi WHERE tanggal_main BETWEEN '2026-12-01' AND '2026-12-31';
EXPLAIN PARTITIONS SELECT * FROM tb_reservasi;
