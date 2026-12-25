-- 13. Batasan partisi: kedua perintah ini SENGAJA menghasilkan error
USE db_futsal_partisi;
-- primary key tidak memuat kolom partisi
CREATE TABLE gagal_pk (id INT PRIMARY KEY, tgl DATE NOT NULL)
PARTITION BY HASH (MONTH(tgl)) PARTITIONS 4;
-- foreign key pada tabel berpartisi
CREATE TABLE induk (id INT PRIMARY KEY);
CREATE TABLE gagal_fk (id INT, id_induk INT, FOREIGN KEY (id_induk) REFERENCES induk(id))
PARTITION BY HASH (id) PARTITIONS 2;
