# Jawaban Test Technical — PT Artha Infotama

Folder ini berisi jawaban lengkap untuk dua bagian test:

| File | Isi |
|------|-----|
| `SQL/jawaban_sql.sql` | 12 soal SQL (T-SQL / SQL Server) |
| `Algoritma/jawaban_algoritma.cs` | 4 soal algoritma (C#) |

---

## Struktur Database (SQL)

```
Sales_Header         Sales_Detail         Master_Item
─────────────        ─────────────        ───────────
DocNo ──────────────► DocNo               ItemID ◄──── ItemID
DocDate              ItemID ─────────────►ItemName
CustomerID ─┐        UnitPrice
            │        Qty
            │
            │        Master_Customer
            │        ───────────────
            └───────►CustomerID
                     CustName
```

Relasi:
- `Sales_Header.DocNo` → `Sales_Detail.DocNo` (1 header bisa punya banyak detail)
- `Sales_Detail.ItemID` → `Master_Item.ItemID` (setiap baris detail merujuk ke 1 item)
- `Sales_Header.CustomerID` → `Master_Customer.CustomerID` (setiap transaksi milik 1 customer)

---

## Penjelasan SQL

---

### Soal 1 — Function: Total Penjualan Sebuah Barang

```sql
CREATE FUNCTION fn_TotalPenjualanBarang (@ItemID VARCHAR(50))
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @Total DECIMAL(18,2)
    SELECT @Total = SUM(UnitPrice * Qty)
    FROM   Sales_Detail
    WHERE  ItemID = @ItemID
    RETURN ISNULL(@Total, 0)
END
```

**Logika:**
1. Fungsi menerima satu parameter `@ItemID`.
2. Hitung total penjualan dengan rumus `UnitPrice × Qty` untuk setiap baris di `Sales_Detail` yang `ItemID`-nya cocok.
3. `SUM()` menjumlahkan semua baris hasil filter.
4. `ISNULL(@Total, 0)` — jika item belum pernah terjual sama sekali, `SUM` akan menghasilkan `NULL`. Fungsi ini menggantinya dengan `0` agar tidak error saat dipakai di query lain.
5. Return tipe `DECIMAL(18,2)` untuk menangani nilai uang dengan 2 digit desimal.

---

### Soal 2 — Semua Item + Total Penjualan (pakai Function No.1)

```sql
SELECT
    mi.ItemID,
    mi.ItemName,
    dbo.fn_TotalPenjualanBarang(mi.ItemID) AS TotalPenjualan
FROM Master_Item mi
```

**Logika:**
1. Query `SELECT` dari `Master_Item` — artinya semua item ditampilkan, termasuk yang belum pernah terjual (nilainya 0 karena `ISNULL` di fungsi no.1).
2. Untuk setiap baris (setiap item), fungsi `fn_TotalPenjualanBarang` dipanggil dengan `ItemID` baris tersebut.
3. Hasilnya adalah tabel: ItemID | ItemName | TotalPenjualan.

**Kenapa tidak pakai JOIN + SUM langsung?**
Soal mengharuskan penggunaan function dari no.1. Tapi jika tidak ada syarat tersebut, cara JOIN + GROUP BY lebih efisien karena hanya 1 kali scan tabel.

---

### Soal 3 — Procedure: Info Customer + Total Penjualan

```sql
CREATE PROCEDURE sp_InfoCustomer @CustomerID VARCHAR(50)
AS
BEGIN
    SELECT
        mc.CustomerID,
        mc.CustName,
        SUM(sd.UnitPrice * sd.Qty) AS TotalPenjualan
    FROM  Master_Customer mc
    LEFT JOIN Sales_Header sh ON mc.CustomerID = sh.CustomerID
    LEFT JOIN Sales_Detail sd ON sh.DocNo      = sd.DocNo
    WHERE mc.CustomerID = @CustomerID
    GROUP BY mc.CustomerID, mc.CustName
END
```

**Logika:**
1. Procedure menerima `@CustomerID` sebagai input.
2. Dimulai dari `Master_Customer` sebagai tabel utama.
3. `LEFT JOIN` ke `Sales_Header` — customer yang belum pernah bertransaksi tetap muncul (dengan total 0 / NULL).
4. `LEFT JOIN` lagi ke `Sales_Detail` untuk mendapatkan detail harga dan qty.
5. `SUM(UnitPrice * Qty)` menghitung total semua transaksi customer tersebut.
6. `GROUP BY` diperlukan karena ada fungsi agregasi (`SUM`).

**Kenapa LEFT JOIN, bukan INNER JOIN?**
Jika pakai `INNER JOIN`, customer yang belum pernah bertransaksi tidak akan muncul. Dengan `LEFT JOIN`, semua customer tetap tampil.

---

### Soal 4 — Nomor Penjualan yang Menjual Lebih dari 1 Jenis Item

```sql
SELECT   DocNo
FROM     Sales_Detail
GROUP BY DocNo
HAVING   COUNT(DISTINCT ItemID) > 1
```

**Logika:**
1. `GROUP BY DocNo` — kelompokkan baris `Sales_Detail` berdasarkan nomor dokumen.
2. `COUNT(DISTINCT ItemID)` — hitung berapa jenis item berbeda dalam satu dokumen.
3. `HAVING > 1` — filter hanya dokumen yang punya lebih dari 1 jenis item.

**Kenapa `COUNT(DISTINCT ItemID)` bukan `COUNT(*)`?**
`COUNT(*)` menghitung jumlah baris (qty bisa sama item). `COUNT(DISTINCT ItemID)` menghitung jenis item yang berbeda — sesuai permintaan soal "lebih dari 1 jenis item".

---

### Soal 5 — Bulan Beserta Total Penjualan

```sql
SELECT
    YEAR(sh.DocDate)           AS Tahun,
    MONTH(sh.DocDate)          AS Bulan,
    SUM(sd.UnitPrice * sd.Qty) AS TotalPenjualan
FROM  Sales_Header sh
JOIN  Sales_Detail sd ON sh.DocNo = sd.DocNo
GROUP BY YEAR(sh.DocDate), MONTH(sh.DocDate)
ORDER BY Tahun, Bulan
```

**Logika:**
1. `JOIN` antara `Sales_Header` (ada tanggal) dan `Sales_Detail` (ada harga dan qty).
2. `YEAR()` dan `MONTH()` mengekstrak komponen tahun dan bulan dari `DocDate`.
3. `GROUP BY YEAR(...), MONTH(...)` — kelompokkan per kombinasi tahun-bulan.
4. `ORDER BY Tahun, Bulan` — urutkan secara kronologis.

**Kenapa Tahun ikut ditampilkan?**
Jika data mencakup beberapa tahun, tanpa kolom Tahun, Bulan 1 dari tahun 2023 dan 2024 akan digabung menjadi satu baris yang salah.

---

### Soal 6 — Insert Barang dengan Validasi

```sql
IF NOT EXISTS (SELECT 1 FROM Master_Item WHERE ItemID = @ItemID)
BEGIN
    INSERT INTO Master_Item (ItemID, ItemName) VALUES (@ItemID, @ItemName)
    PRINT 'Data barang berhasil ditambahkan.'
END
ELSE
BEGIN
    PRINT 'Data barang sudah ada, insert dibatalkan.'
END
```

**Logika:**
1. `IF NOT EXISTS (...)` — cek apakah ItemID sudah ada di tabel.
2. `SELECT 1` digunakan (bukan `SELECT *`) karena kita hanya butuh tahu ada/tidak, tidak perlu mengambil datanya. Lebih efisien.
3. Jika belum ada → `INSERT` data baru.
4. Jika sudah ada → batalkan dan beri pesan.

**Alternatif modern:** Bisa menggunakan `MERGE` statement, tapi `IF NOT EXISTS` lebih mudah dibaca.

---

### Soal 7 — Hapus Data Customer

```sql
DELETE FROM Master_Customer WHERE CustomerID = @CustomerID
```

**Logika:**
- Query sederhana yang menghapus baris dengan `CustomerID` tertentu.
- Perhatian: jika ada foreign key constraint dari `Sales_Header.CustomerID`, query ini akan gagal jika customer masih punya transaksi. Harus hapus transaksinya dulu, atau gunakan `ON DELETE CASCADE`.

---

### Soal 8 — Function: Total QTY Sebelum Tanggal Tertentu

```sql
CREATE FUNCTION fn_TotalQtySebelumTanggal (@ItemID VARCHAR(50), @Tanggal DATE)
RETURNS INT
AS
BEGIN
    DECLARE @Total INT
    SELECT @Total = SUM(sd.Qty)
    FROM   Sales_Detail sd
    JOIN   Sales_Header sh ON sd.DocNo = sh.DocNo
    WHERE  sd.ItemID   = @ItemID
      AND  sh.DocDate  < @Tanggal
    RETURN ISNULL(@Total, 0)
END
```

**Logika:**
1. Fungsi menerima 2 parameter: `@ItemID` dan `@Tanggal`.
2. `JOIN` ke `Sales_Header` diperlukan karena tanggal (`DocDate`) ada di header, bukan di detail.
3. Filter `DocDate < @Tanggal` — ambil hanya transaksi **sebelum** tanggal yang diberikan (tidak termasuk hari H).
4. `SUM(Qty)` menjumlahkan qty dari semua baris yang lolos filter.

---

### Soal 9 — Procedure: Detail Pembelian Customer per Bulan

```sql
CREATE PROCEDURE sp_DetailPembelianBulan
    @CustomerID VARCHAR(50), @Bulan INT, @Tahun INT
AS
BEGIN
    SELECT mc.CustomerID, mc.CustName, sh.DocNo, sh.DocDate,
           mi.ItemID, mi.ItemName, sd.UnitPrice, sd.Qty,
           sd.UnitPrice * sd.Qty AS SubTotal
    FROM  Master_Customer mc
    JOIN  Sales_Header sh ON mc.CustomerID = sh.CustomerID
    JOIN  Sales_Detail sd ON sh.DocNo      = sd.DocNo
    JOIN  Master_Item  mi ON sd.ItemID     = mi.ItemID
    WHERE mc.CustomerID     = @CustomerID
      AND MONTH(sh.DocDate) = @Bulan
      AND YEAR(sh.DocDate)  = @Tahun
END
```

**Logika:**
1. Procedure menerima 3 parameter: CustomerID, bulan, dan tahun.
2. `JOIN` dari 4 tabel: Customer → Header → Detail → Item.
3. Filter dilakukan di `WHERE`:
   - `mc.CustomerID = @CustomerID` → filter customer tertentu
   - `MONTH(...) = @Bulan` → filter bulan
   - `YEAR(...) = @Tahun` → filter tahun (penting, agar tidak campur antar tahun)
4. Kolom `SubTotal = UnitPrice * Qty` dihitung per baris detail.

---

### Soal 10 — 3 Barang Paling Laku

```sql
SELECT TOP 3
    mi.ItemID, mi.ItemName, SUM(sd.Qty) AS TotalQty
FROM  Master_Item  mi
JOIN  Sales_Detail sd ON mi.ItemID = sd.ItemID
GROUP BY mi.ItemID, mi.ItemName
ORDER BY TotalQty DESC
```

**Logika:**
1. `JOIN` `Master_Item` dengan `Sales_Detail` untuk mendapatkan nama item dan qty-nya.
2. `GROUP BY` per item, lalu `SUM(Qty)` untuk total qty terjual.
3. `ORDER BY TotalQty DESC` — urutkan dari yang paling banyak.
4. `TOP 3` — ambil hanya 3 teratas.

**Urutan eksekusi SQL (konseptual):** FROM → JOIN → WHERE → GROUP BY → HAVING → SELECT → ORDER BY → TOP. Artinya `TOP` dieksekusi paling akhir, setelah data sudah diurutkan.

---

### Soal 11 — Hapus Customer Tanpa Transaksi

```sql
DELETE FROM Master_Customer
WHERE NOT EXISTS (
    SELECT 1 FROM Sales_Header sh
    WHERE sh.CustomerID = Master_Customer.CustomerID
)
```

**Logika:**
1. `NOT EXISTS (...)` — untuk setiap baris di `Master_Customer`, cek apakah ada baris di `Sales_Header` dengan `CustomerID` yang sama.
2. Jika tidak ditemukan → customer tidak punya transaksi → dihapus.
3. `SELECT 1` digunakan karena kita hanya butuh tahu ada/tidak.

**Kenapa `NOT EXISTS`, bukan `NOT IN`?**
`NOT IN` berperilaku tidak terduga jika subquery menghasilkan nilai `NULL` — seluruh kondisi bisa menjadi `UNKNOWN` sehingga tidak ada baris yang terhapus. `NOT EXISTS` selalu menghasilkan `TRUE` atau `FALSE`, tidak ada ambiguitas.

---

### Soal 12 — Detail Penjualan + Kolom Persentase

```sql
SELECT
    sd.DocNo, sd.ItemID, mi.ItemName, sd.UnitPrice, sd.Qty,
    sd.UnitPrice * sd.Qty AS SubTotal,
    SUM(sd.UnitPrice * sd.Qty) OVER (PARTITION BY sd.DocNo) AS TotalHeader,
    CAST(
        (sd.UnitPrice * sd.Qty) * 100.0
        / SUM(sd.UnitPrice * sd.Qty) OVER (PARTITION BY sd.DocNo)
    AS DECIMAL(5,2)) AS Persentase
FROM  Sales_Detail sd
JOIN  Master_Item  mi ON sd.ItemID = mi.ItemID
```

**Logika — Kunci: Window Function `OVER (PARTITION BY)`**

Tanpa window function, untuk mendapatkan total per dokumen kita harus subquery atau self-join yang rumit. Window function memungkinkan kita menghitung agregat per grup tanpa menghilangkan detail baris.

- `SUM(...) OVER (PARTITION BY sd.DocNo)` — hitung total subtotal **untuk setiap DocNo**, tapi tetap tampilkan per baris.
- Persentase = `(SubTotal baris ini / Total Header) × 100`.
- `CAST(... AS DECIMAL(5,2))` — format persentase jadi 2 digit desimal (misal: `35.50`).

**Contoh hasil:**

| DocNo | ItemName | SubTotal | TotalHeader | Persentase |
|-------|----------|----------|-------------|------------|
| D001  | Item A   | 100.000  | 250.000     | 40.00      |
| D001  | Item B   | 150.000  | 250.000     | 60.00      |
| D002  | Item C   | 200.000  | 200.000     | 100.00     |

---

## Penjelasan Algoritma

---

### Soal A — Bilangan Emirp

**Definisi:**
- Prima: hanya habis dibagi 1 dan dirinya sendiri.
- Emirp: prima yang jika digitnya dibalik menghasilkan prima lain yang berbeda.

**Alur logika:**

```
Input N
   │
   ▼
IsPrime(N)?
   │
   ├── TIDAK → "N bukan bilangan prima."
   │
   └── YA
        │
        ▼
      R = ReverseNumber(N)
        │
        ▼
      R ≠ N  AND  IsPrime(R)?
        │
        ├── YA → "N merupakan bilangan emirp."
        │
        └── TIDAK → "N merupakan bilangan prima."
```

**Detail IsPrime (uji keprimaan efisien):**
- Angka < 2 → bukan prima.
- Angka genap selain 2 → bukan prima (cek cepat).
- Cek pembagi dari 3 sampai **√N** dengan langkah 2 (loncat bilangan genap).
- Alasan cukup sampai √N: jika N = a × b, salah satu dari a atau b pasti ≤ √N.

**Detail ReverseNumber:**
```
n = 17
Iterasi 1: result = 0*10 + (17%10) = 7,  n = 17/10 = 1
Iterasi 2: result = 7*10 + (1%10)  = 71, n = 1/10  = 0
Selesai → return 71
```

**Kenapa cek `R != N`?**
Bilangan palindrom seperti 11 (dibalik tetap 11) adalah prima tetapi bukan emirp — dibalik tidak menghasilkan prima *berbeda*.

---

### Soal B — Tukar Dua Bilangan dengan 2 Variabel

**Trik aritmatika:**

```
A = 6, B = 15

Langkah 1: A = A + B = 6 + 15 = 21   (A menyimpan jumlah keduanya)
Langkah 2: B = A - B = 21 - 15 = 6   (B mendapat nilai A lama)
Langkah 3: A = A - B = 21 - 6  = 15  (A mendapat nilai B lama)

Hasil: A = 15, B = 6  ✓
```

**Kenapa ini berhasil?**
Setelah langkah 1, A menyimpan "A+B". Dengan mengurangi "nilai lama" salah satu variabel, kita bisa mendapatkan nilai variabel lainnya.

**Alternatif: XOR (lebih robust untuk bilangan besar)**
```
A = A XOR B
B = A XOR B  →  (A XOR B) XOR B = A
A = A XOR B  →  (A XOR B) XOR A = B
```
XOR tidak overflow seperti penjumlahan bisa pada bilangan sangat besar.

---

### Soal C — Cek Isi String

**Alur logika:**

```
Input string S
   │
   ▼
Loop setiap karakter c dalam S:
   ├── IsLetter(c)? → tandai hasLetter = true
   └── IsDigit(c)?  → tandai hasDigit  = true
   │
   ▼
hasLetter  hasDigit  Output
─────────  ────────  ──────────────────
   true      true  → "Huruf dan angka"
   true      false → "Huruf saja"
   false     true  → "Angka saja"
   false     false → (bukan huruf/angka)
```

**Kenapa dua flag boolean, bukan counter?**
Kita tidak butuh *berapa* huruf atau angkanya — cukup tahu *ada atau tidak*. Boolean lebih efisien dan kodenya lebih jelas.

**`char.IsLetter()` vs `char.IsUpper/IsLower()`:**
`IsLetter()` menangani semua huruf unicode (termasuk huruf beraksara, é, ñ, dll), bukan hanya A-Z.

---

### Soal D — Cek Angka di Belakang Koma (Regional-Agnostic)

**Masalah:**
- Indonesia: desimal ditulis dengan koma → `123,45`
- US/UK: desimal ditulis dengan titik → `123.45`
- Jika hardcode cek karakter `,` atau `.`, kode akan salah di sebagian regional setting.

**Solusi: gunakan `CultureInfo.CurrentCulture`**

```
Input: "123,45"
   │
   ▼
decimal.TryParse(input, ..., CultureInfo.CurrentCulture, out number)
   │  (Di Indonesia, koma dibaca sebagai desimal → number = 123.45)
   │
   ▼
number != Math.Floor(number)?
   │  (123.45 != 123.00 → TRUE)
   │
   └── "Mengandung angka koma"
```

**Alur lengkap dengan fallback:**

```
TryParse dengan CurrentCulture
   │
   ├── Berhasil? → lanjut ke pengecekan
   │
   └── Gagal? → TryParse dengan InvariantCulture (titik)
                 │
                 ├── Berhasil? → lanjut ke pengecekan
                 └── Gagal?    → "Input tidak valid"
                 
Pengecekan:
   number != Floor(number)?
   ├── YA  → "Mengandung angka koma"
   └── TIDAK → "Tidak mengandung koma"
```

**`Math.Floor()` vs casting ke `int`:**
`Math.Floor()` aman untuk desimal besar (misal `9999999.99`) yang bisa overflow jika di-cast ke `int`.

---

## Ringkasan Teknik yang Digunakan

| Soal | Teknik Utama |
|------|-------------|
| SQL 1, 8 | Scalar Function dengan parameter |
| SQL 2 | Scalar Function dipanggil dalam SELECT |
| SQL 3, 9 | Stored Procedure dengan parameter |
| SQL 4 | GROUP BY + HAVING + COUNT(DISTINCT) |
| SQL 5 | GROUP BY dengan YEAR() + MONTH() |
| SQL 6 | Conditional INSERT dengan IF NOT EXISTS |
| SQL 11 | DELETE dengan NOT EXISTS |
| SQL 12 | Window Function OVER (PARTITION BY) |
| Algoritma A | Uji prima dengan batas √N + reverse digit |
| Algoritma B | Swap tanpa variabel ketiga (aritmatika/XOR) |
| Algoritma C | Traversal karakter dengan dua flag boolean |
| Algoritma D | CultureInfo untuk regional-agnostic parsing |
