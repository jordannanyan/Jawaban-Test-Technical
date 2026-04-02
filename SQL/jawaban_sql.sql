-- ============================================================
-- JAWABAN TEST SQL - PT ARTHA INFOTAMA
-- Database: SQL Server (T-SQL)
-- ============================================================
-- Schema yang digunakan:
--   Sales_Header    : DocNo, DocDate, CustomerID
--   Sales_Detail    : DocNo, ItemID, UnitPrice, Qty
--   Master_Item     : ItemID, ItemName
--   Master_Customer : CustomerID, CustName
-- ============================================================


-- ============================================================
-- SOAL 1
-- Buatlah sebuah function SQL yang mengembalikan total
-- penjualan sebuah barang.
-- ============================================================
CREATE FUNCTION fn_TotalPenjualanBarang
(
    @ItemID VARCHAR(50)
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @Total DECIMAL(18,2)

    SELECT @Total = SUM(UnitPrice * Qty)
    FROM   Sales_Detail
    WHERE  ItemID = @ItemID

    RETURN ISNULL(@Total, 0)
END
GO


-- ============================================================
-- SOAL 2
-- Tampilkan semua item beserta total penjualan masing-masing
-- (menggunakan function dari soal no.1).
-- ============================================================
SELECT
    mi.ItemID,
    mi.ItemName,
    dbo.fn_TotalPenjualanBarang(mi.ItemID) AS TotalPenjualan
FROM Master_Item mi
GO


-- ============================================================
-- SOAL 3
-- Procedure: menampilkan informasi customer beserta total
-- penjualan kepada customer tersebut.
-- ============================================================
CREATE PROCEDURE sp_InfoCustomer
    @CustomerID VARCHAR(50)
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
GO

-- Contoh eksekusi:
-- EXEC sp_InfoCustomer @CustomerID = 'CUST001'


-- ============================================================
-- SOAL 4
-- Tampilkan nomor penjualan yang menjual lebih dari 1 jenis item.
-- ============================================================
SELECT   DocNo
FROM     Sales_Detail
GROUP BY DocNo
HAVING   COUNT(DISTINCT ItemID) > 1
GO


-- ============================================================
-- SOAL 5
-- Tampilkan bulan beserta total penjualan di bulan tersebut.
-- ============================================================
SELECT
    YEAR(sh.DocDate)           AS Tahun,
    MONTH(sh.DocDate)          AS Bulan,
    SUM(sd.UnitPrice * sd.Qty) AS TotalPenjualan
FROM  Sales_Header sh
JOIN  Sales_Detail sd ON sh.DocNo = sd.DocNo
GROUP BY YEAR(sh.DocDate), MONTH(sh.DocDate)
ORDER BY Tahun, Bulan
GO


-- ============================================================
-- SOAL 6
-- Insert data barang ke Master_Item dengan validasi
-- (pastikan barang belum ada sebelum insert).
-- ============================================================
DECLARE @ItemID   VARCHAR(50) = 'ITEM999'
DECLARE @ItemName VARCHAR(100) = 'Barang Baru'

IF NOT EXISTS (SELECT 1 FROM Master_Item WHERE ItemID = @ItemID)
BEGIN
    INSERT INTO Master_Item (ItemID, ItemName)
    VALUES (@ItemID, @ItemName)
END
GO


-- ============================================================
-- SOAL 7
-- Hapus data customer dari table Master_Customer.
-- ============================================================
DECLARE @CustomerID VARCHAR(50) = 'CUST001'

DELETE FROM Master_Customer
WHERE CustomerID = @CustomerID
GO


-- ============================================================
-- SOAL 8
-- Function: mengembalikan total QTY yang terjual
-- sebelum tanggal tertentu.
-- ============================================================
CREATE FUNCTION fn_TotalQtySebelumTanggal
(
    @ItemID   VARCHAR(50),
    @Tanggal  DATE
)
RETURNS INT
AS
BEGIN
    DECLARE @Total INT

    SELECT @Total = SUM(sd.Qty)
    FROM   Sales_Detail sd
    JOIN   Sales_Header sh ON sd.DocNo = sh.DocNo
    WHERE  sd.ItemID    = @ItemID
      AND  sh.DocDate   < @Tanggal

    RETURN ISNULL(@Total, 0)
END
GO

-- Contoh eksekusi:
-- SELECT dbo.fn_TotalQtySebelumTanggal('ITEM001', '2024-06-01')


-- ============================================================
-- SOAL 9
-- Stored procedure: menampilkan data customer beserta
-- detail pembeliannya pada bulan tertentu.
-- ============================================================
CREATE PROCEDURE sp_DetailPembelianBulan
    @CustomerID VARCHAR(50),
    @Bulan      INT,
    @Tahun      INT
AS
BEGIN
    SELECT
        mc.CustomerID,
        mc.CustName,
        sh.DocNo,
        sh.DocDate,
        mi.ItemID,
        mi.ItemName,
        sd.UnitPrice,
        sd.Qty,
        sd.UnitPrice * sd.Qty AS SubTotal
    FROM  Master_Customer mc
    JOIN  Sales_Header sh ON mc.CustomerID = sh.CustomerID
    JOIN  Sales_Detail sd ON sh.DocNo      = sd.DocNo
    JOIN  Master_Item  mi ON sd.ItemID     = mi.ItemID
    WHERE mc.CustomerID     = @CustomerID
      AND MONTH(sh.DocDate) = @Bulan
      AND YEAR(sh.DocDate)  = @Tahun
END
GO

-- Contoh eksekusi:
-- EXEC sp_DetailPembelianBulan @CustomerID='CUST001', @Bulan=3, @Tahun=2024


-- ============================================================
-- SOAL 10
-- Tampilkan 3 barang paling laku dengan total QTY terjual.
-- ============================================================
SELECT TOP 3
    mi.ItemID,
    mi.ItemName,
    SUM(sd.Qty) AS TotalQty
FROM  Master_Item  mi
JOIN  Sales_Detail sd ON mi.ItemID = sd.ItemID
GROUP BY mi.ItemID, mi.ItemName
ORDER BY TotalQty DESC
GO


-- ============================================================
-- SOAL 11
-- Hapus data customer yang tidak mempunyai transaksi pembelian.
-- ============================================================
DELETE FROM Master_Customer
WHERE NOT EXISTS (
    SELECT 1 FROM Sales_Header sh
    WHERE sh.CustomerID = Master_Customer.CustomerID
)
GO


-- ============================================================
-- SOAL 12
-- Detail penjualan + kolom persentase terhadap subtotal header.
-- ============================================================
SELECT
    sd.DocNo,
    sd.ItemID,
    mi.ItemName,
    sd.UnitPrice,
    sd.Qty,
    sd.UnitPrice * sd.Qty                                        AS SubTotal,
    SUM(sd.UnitPrice * sd.Qty) OVER (PARTITION BY sd.DocNo)     AS TotalHeader,
    CAST(
        (sd.UnitPrice * sd.Qty) * 100.0
        / SUM(sd.UnitPrice * sd.Qty) OVER (PARTITION BY sd.DocNo)
    AS DECIMAL(5,2))                                             AS Persentase
FROM  Sales_Detail sd
JOIN  Master_Item  mi ON sd.ItemID = mi.ItemID
GO
