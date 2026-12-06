/* =====================================================================
   DU LIEU MAU cho PhongKham (chay SAU Csdl_V3.sql)
   - Ngay "hom nay" cua bo mau co dinh = 2026-12-06 (cac lich < 06/12 da kham, sau do la lich tuong lai)
   - Cac trigger van BAT khi nap, nen bo mau cung la bai kiem tra BR02/03/05/11
   - Mat khau tai khoan mau la HASH GIA: dang nhap duoc chi sau khi dat lai mat khau
   - Ket qua: > 6.000 ban ghi (xem bang dem o cuoi)
   ===================================================================== */
USE PhongKham;
GO
SET NOCOUNT ON;
GO

-- Bang so 1..3000 va danh sach ho/dem/ten de ghep ten ngau nhien
IF OBJECT_ID('tempdb..#N') IS NOT NULL DROP TABLE #N;
SELECT TOP (3000) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS n
INTO #N
FROM sys.all_objects a CROSS JOIN sys.all_objects b;

IF OBJECT_ID('tempdb..#Ho') IS NOT NULL DROP TABLE #Ho;
IF OBJECT_ID('tempdb..#Dem') IS NOT NULL DROP TABLE #Dem;
IF OBJECT_ID('tempdb..#Ten') IS NOT NULL DROP TABLE #Ten;
CREATE TABLE #Ho  (id INT, v NVARCHAR(20));
CREATE TABLE #Dem (id INT, v NVARCHAR(20));
CREATE TABLE #Ten (id INT, v NVARCHAR(20));
INSERT INTO #Ho VALUES (0,N'Nguyễn'),(1,N'Trần'),(2,N'Lê'),(3,N'Phạm'),(4,N'Hoàng'),
                       (5,N'Huỳnh'),(6,N'Phan'),(7,N'Vũ'),(8,N'Đặng'),(9,N'Bùi');
INSERT INTO #Dem VALUES (0,N'Văn'),(1,N'Thị'),(2,N'Minh'),(3,N'Quốc'),
                        (4,N'Thanh'),(5,N'Ngọc'),(6,N'Hữu'),(7,N'Anh');
INSERT INTO #Ten VALUES (0,N'An'),(1,N'Bình'),(2,N'Châu'),(3,N'Dũng'),(4,N'Giang'),
                        (5,N'Hà'),(6,N'Hải'),(7,N'Hùng'),(8,N'Khoa'),(9,N'Lan'),
                        (10,N'Linh'),(11,N'Nam'),(12,N'Phương'),(13,N'Quang'),(14,N'Trang');
GO

/* ---------------------------------------------------------------- TAI KHOAN */
DECLARE @h VARCHAR(255) = 'CHANGE_ME_HASH';

-- Le tan: TK00000002..04
INSERT INTO TaiKhoan (MaTK, TenDangNhap, MatKhauHash, Email, SoDienThoai, MaVaiTro)
SELECT 'TK' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8), 'letan' + CAST(n - 1 AS VARCHAR(3)), @h,
       'letan' + CAST(n - 1 AS VARCHAR(3)) + '@phongkham.local',
       '0900000' + RIGHT('000' + CAST(n AS VARCHAR(3)), 3), 'LETAN'
FROM #N WHERE n BETWEEN 2 AND 4;

-- Duoc si: TK00000005..06
INSERT INTO TaiKhoan (MaTK, TenDangNhap, MatKhauHash, Email, SoDienThoai, MaVaiTro)
SELECT 'TK' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8), 'duocsi' + CAST(n - 4 AS VARCHAR(3)), @h,
       'duocsi' + CAST(n - 4 AS VARCHAR(3)) + '@phongkham.local',
       '0900000' + RIGHT('000' + CAST(n AS VARCHAR(3)), 3), 'DUOCSI'
FROM #N WHERE n BETWEEN 5 AND 6;

-- Bac si: TK00000011..20
INSERT INTO TaiKhoan (MaTK, TenDangNhap, MatKhauHash, Email, SoDienThoai, MaVaiTro)
SELECT 'TK' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8), 'bacsi' + CAST(n - 10 AS VARCHAR(3)), @h,
       'bacsi' + CAST(n - 10 AS VARCHAR(3)) + '@phongkham.local',
       '0900000' + RIGHT('000' + CAST(n AS VARCHAR(3)), 3), 'BACSI'
FROM #N WHERE n BETWEEN 11 AND 20;

-- Benh nhan co tai khoan: TK00001001..1100
INSERT INTO TaiKhoan (MaTK, TenDangNhap, MatKhauHash, Email, SoDienThoai, MaVaiTro)
SELECT 'TK' + RIGHT('00000000' + CAST(1000 + n AS VARCHAR(8)), 8), 'bn' + RIGHT('000' + CAST(n AS VARCHAR(3)), 3), @h,
       'bn' + RIGHT('000' + CAST(n AS VARCHAR(3)), 3) + '@example.com',
       '0901' + RIGHT('000000' + CAST(n AS VARCHAR(6)), 6), 'BENHNHAN'
FROM #N WHERE n BETWEEN 1 AND 100;
GO

/* ---------------------------------------------------------------- BAC SI + LICH */
INSERT INTO BacSi (MaBS, MaTK, MaCK, HoTen, BangCap, GiaKham)
SELECT 'BS' + RIGHT('00000000' + CAST(n.n AS VARCHAR(8)), 8),
       'TK' + RIGHT('00000000' + CAST(n.n + 10 AS VARCHAR(8)), 8),
       'CK0' + CAST(((n.n - 1) % 8) + 1 AS VARCHAR(1)),
       h.v + N' ' + d.v + N' ' + t.v,
       CHOOSE((n.n % 3) + 1, N'Bác sĩ CKI', N'Bác sĩ CKII', N'Thạc sĩ - Bác sĩ'),
       150000 + (n.n % 4) * 50000
FROM #N n
JOIN #Ho  h ON h.id = n.n % 10
JOIN #Dem d ON d.id = (n.n / 3) % 8
JOIN #Ten t ON t.id = (n.n / 2) % 15
WHERE n.n BETWEEN 1 AND 10;

-- Moi bac si: Thu 2..Thu 7, ca sang 08:00-12:00 va ca chieu 13:30-17:00 (slot 30 phut)
INSERT INTO LichLamViec (MaLLV, MaBS, ThuTrongTuan, GioBatDau, GioKetThuc, ThoiLuongSlotPhut, HieuLucTu)
SELECT 'LL' + RIGHT('00000000' + CAST(ROW_NUMBER() OVER (ORDER BY b.n, d.n, c.ca) AS VARCHAR(8)), 8),
       'BS' + RIGHT('00000000' + CAST(b.n AS VARCHAR(8)), 8),
       d.n, c.gbd, c.gkt, 30, CAST('20260101' AS DATE)
FROM (SELECT n FROM #N WHERE n BETWEEN 1 AND 10) b
CROSS JOIN (SELECT n FROM #N WHERE n BETWEEN 2 AND 7) d
CROSS JOIN (VALUES (1, CAST('08:00' AS TIME), CAST('12:00' AS TIME)),
                   (2, CAST('13:30' AS TIME), CAST('17:00' AS TIME))) c(ca, gbd, gkt);

-- Lich nghi (le toan phong kham, nghi phep, nghi mot phan ngay) - nam ngoai cac lich hen mau
INSERT INTO LichNghi (MaLN, MaBS, NgayBatDau, NgayKetThuc, GioBatDau, GioKetThuc, LoaiNghi, LyDo, MaTKTao) VALUES
('LN00000001', NULL,         '20260902', '20260902', NULL,    NULL,    'Le',      N'Quốc khánh',            'TK00000001'),
('LN00000002', NULL,         '20270101', '20270101', NULL,    NULL,    'Le',      N'Tết Dương lịch',        'TK00000001'),
('LN00000003', 'BS00000003', '20261228', '20270103', NULL,    NULL,    'NghiPhep', N'Nghỉ phép năm',        'TK00000001'),
('LN00000004', 'BS00000005', '20261230', '20261230', '13:30', '17:00', 'Khac',     N'Họp chuyên môn buổi chiều', 'TK00000001');
GO

/* ---------------------------------------------------------------- BENH NHAN + HO SO + DI UNG */
INSERT INTO BenhNhan (MaBN, MaTK, HoTen, NgaySinh, GioiTinh, DiaChi, SoDienThoai, Email, CCCD, SoBHYT,
                      NguoiLienHeKhanCap, SDTLienHeKhanCap)
SELECT 'BN' + RIGHT('00000000' + CAST(n.n AS VARCHAR(8)), 8),
       CASE WHEN n.n <= 100 THEN 'TK' + RIGHT('00000000' + CAST(1000 + n.n AS VARCHAR(8)), 8) END,   -- >100: vang lai (MaTK NULL)
       h.v + N' ' + d.v + N' ' + t.v,
       DATEADD(DAY, -(6000 + (n.n * 97) % 24000), CAST('20261206' AS DATE)),
       CASE WHEN d.v = N'Thị' THEN N'Nu' ELSE N'Nam' END,
       N'Số ' + CAST((n.n % 200) + 1 AS NVARCHAR(5)) + N' đường số ' + CAST((n.n % 30) + 1 AS NVARCHAR(5))
              + N', phường ' + CAST((n.n % 12) + 1 AS NVARCHAR(5)),
       '03' + RIGHT('00000000' + CAST(10000000 + (n.n * 7919) % 89999999 AS VARCHAR(8)), 8),
       CASE WHEN n.n % 3 = 0 THEN 'patient' + CAST(n.n AS VARCHAR(5)) + '@example.com' END,
       CASE WHEN n.n % 2 = 0 THEN '079' + RIGHT('000000000' + CAST(n.n AS VARCHAR(9)), 9) END,         -- le: CCCD NULL
       CASE WHEN n.n % 4 = 0 THEN 'DN4' + RIGHT('0000000000' + CAST(n.n AS VARCHAR(10)), 10) END,
       N'Người thân của BN ' + CAST(n.n AS NVARCHAR(5)),
       '0912' + RIGHT('000000' + CAST(n.n AS VARCHAR(6)), 6)
FROM #N n
JOIN #Ho  h ON h.id = n.n % 10
JOIN #Dem d ON d.id = (n.n / 10) % 8
JOIN #Ten t ON t.id = (n.n / 7) % 15
WHERE n.n BETWEEN 1 AND 400;

INSERT INTO HoSoBenhAn (MaHS, MaBN, NhomMau, TienSuBenh, TienSuPhauThuat, BenhNen, TienSuGiaDinh)
SELECT 'HS' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8),
       'BN' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8),
       CHOOSE((n % 8) + 1, 'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'),
       CHOOSE((n % 6) + 1, N'Viêm họng tái phát', N'Không ghi nhận', N'Viêm dạ dày',
                           N'Hen phế quản', N'Không ghi nhận', N'Rối loạn lipid máu'),
       CASE WHEN n % 9 = 0 THEN N'Cắt ruột thừa' WHEN n % 13 = 0 THEN N'Mổ lấy thai' END,
       CASE WHEN n % 5 = 0 THEN N'Tăng huyết áp' WHEN n % 7 = 0 THEN N'Đái tháo đường type 2' END,
       CHOOSE((n % 4) + 1, N'Không ghi nhận', N'Cha: tăng huyết áp', N'Mẹ: đái tháo đường', N'Ông: bệnh tim mạch')
FROM #N WHERE n BETWEEN 1 AND 400;
GO

/* ---------------------------------------------------------------- THUOC, LO, KHO, DICH VU */
INSERT INTO Thuoc (MaThuoc, TenThuoc, HoatChat, HamLuong, DangBaoChe, DonViTinh, NhaSanXuat,
                   DinhMucTonToiThieu, GiaNhap, GiaBan) VALUES
('TH00000001', N'Paracetamol 500mg',  N'Paracetamol',                   N'500mg',  N'Viên nén',   N'Viên', N'DHG Pharma',  500, 300,   600),
('TH00000002', N'Amoxicillin 500mg',  N'Amoxicillin',                   N'500mg',  N'Viên nang',  N'Viên', N'Imexpharm',   400, 1200,  2200),
('TH00000003', N'Augmentin 625mg',    N'Amoxicillin + Acid clavulanic', N'625mg',  N'Viên nén',   N'Viên', N'GSK',         300, 9000,  13000),
('TH00000004', N'Ibuprofen 400mg',    N'Ibuprofen',                     N'400mg',  N'Viên nén',   N'Viên', N'Stella',      300, 700,   1500),
('TH00000005', N'Aspirin 81mg',       N'Acetylsalicylic acid',          N'81mg',   N'Viên nén',   N'Viên', N'Mekophar',    300, 400,   900),
('TH00000006', N'Omeprazol 20mg',     N'Omeprazole',                    N'20mg',   N'Viên nang',  N'Viên', N'Stada',       300, 800,   1800),
('TH00000007', N'Metformin 850mg',    N'Metformin',                     N'850mg',  N'Viên nén',   N'Viên', N'Domesco',     300, 600,   1400),
('TH00000008', N'Amlodipin 5mg',      N'Amlodipine',                    N'5mg',    N'Viên nén',   N'Viên', N'Stada',       300, 500,   1200),
('TH00000009', N'Atorvastatin 20mg',  N'Atorvastatin',                  N'20mg',   N'Viên nén',   N'Viên', N'Pfizer',      200, 3500,  6500),
('TH00000010', N'Cetirizin 10mg',     N'Cetirizine',                    N'10mg',   N'Viên nén',   N'Viên', N'Traphaco',    300, 300,   800),
('TH00000011', N'Loratadin 10mg',     N'Loratadine',                    N'10mg',   N'Viên nén',   N'Viên', N'Imexpharm',   300, 350,   900),
('TH00000012', N'Azithromycin 250mg', N'Azithromycin',                  N'250mg',  N'Viên nang',  N'Viên', N'Pymepharco',  200, 4500,  8000),
('TH00000013', N'Cefuroxim 500mg',    N'Cefuroxime',                    N'500mg',  N'Viên nén',   N'Viên', N'Hasan',       200, 5500,  9500),
('TH00000014', N'Salbutamol 2mg',     N'Salbutamol',                    N'2mg',    N'Viên nén',   N'Viên', N'Domesco',     200, 250,   700),
('TH00000015', N'Vitamin C 500mg',    N'Ascorbic acid',                 N'500mg',  N'Viên sủi',   N'Viên', N'Bayer',       300, 1500,  3000),
('TH00000016', N'Oresol',             N'Oral rehydration salts',        N'27,9g',  N'Bột pha',    N'Gói',  N'Hapharco',    200, 1800,  3500),
('TH00000017', N'Diclofenac 50mg',    N'Diclofenac',                    N'50mg',   N'Viên nén',   N'Viên', N'Stada',       200, 400,   1000),
('TH00000018', N'Domperidon 10mg',    N'Domperidone',                   N'10mg',   N'Viên nén',   N'Viên', N'Traphaco',    200, 350,   900),
('TH00000019', N'Prednisolon 5mg',    N'Prednisolone',                  N'5mg',    N'Viên nén',   N'Viên', N'Vidipha',     200, 200,   600),
('TH00000020', N'Levofloxacin 500mg', N'Levofloxacin',                  N'500mg',  N'Viên nén',   N'Viên', N'Stada',       200, 4000,  7500);

-- 3 lo/thuoc. Thuoc so 7 va 14: lo dau da het han (de thu chan xuat lo het han)
INSERT INTO LoThuoc (MaLo, MaThuoc, SoLo, NgaySanXuat, HanSuDung, GiaNhap, SoLuongTon)
SELECT 'LO' + RIGHT('00000000' + CAST((t.n - 1) * 3 + l.n AS VARCHAR(8)), 8),
       th.MaThuoc,
       'L' + RIGHT('00' + CAST(t.n AS VARCHAR(2)), 2) + '-' + CAST(l.n AS VARCHAR(1)) + '/26',
       CAST('20250101' AS DATE),
       CASE WHEN l.n = 1 AND t.n % 7 = 0 THEN CAST('20261031' AS DATE)
            WHEN l.n = 1 THEN CAST('20270630' AS DATE)
            WHEN l.n = 2 THEN CAST('20271231' AS DATE)
            ELSE CAST('20280630' AS DATE) END,
       th.GiaNhap,
       3000
FROM (SELECT n FROM #N WHERE n BETWEEN 1 AND 20) t
CROSS JOIN (SELECT n FROM #N WHERE n BETWEEN 1 AND 3) l
JOIN Thuoc th ON th.MaThuoc = 'TH' + RIGHT('00000000' + CAST(t.n AS VARCHAR(8)), 8);

-- So cai: nhap kho ban dau (MaGD tu sinh bang SEQUENCE)
INSERT INTO GiaoDichKho (MaLo, LoaiGD, SoLuongThayDoi, DonGia, LyDo, MaTK)
SELECT MaLo, 'Nhap', SoLuongTon, GiaNhap, N'Nhập kho ban đầu', 'TK00000005'
FROM LoThuoc;

INSERT INTO DichVu (MaDV, TenDV, LoaiDV, GiaDV) VALUES
('DV00000001', N'Xét nghiệm công thức máu',  N'XetNghiem',       90000),
('DV00000002', N'Xét nghiệm đường huyết',    N'XetNghiem',       50000),
('DV00000003', N'Xét nghiệm mỡ máu',         N'XetNghiem',      150000),
('DV00000004', N'Tổng phân tích nước tiểu',  N'XetNghiem',       70000),
('DV00000005', N'Xét nghiệm chức năng gan',  N'XetNghiem',      180000),
('DV00000006', N'X-quang ngực thẳng',        N'ChanDoanHinhAnh',160000),
('DV00000007', N'Siêu âm ổ bụng',            N'ChanDoanHinhAnh',200000),
('DV00000008', N'Siêu âm tim',               N'ChanDoanHinhAnh',350000),
('DV00000009', N'Điện tâm đồ',               N'ChanDoanHinhAnh',120000),
('DV00000010', N'Nội soi tai mũi họng',      N'ChanDoanHinhAnh',250000),
('DV00000011', N'Thay băng, rửa vết thương', N'ThuThuat',        80000),
('DV00000012', N'Tiêm bắp / tiêm tĩnh mạch', N'Khac',            40000);

-- Di ung co cau truc: 1/3 benh nhan co 1 di ung
INSERT INTO DiUng (MaDU, MaBN, TacNhan, MaThuoc, HoatChat, MucDo)
SELECT 'DU' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8),
       'BN' + RIGHT('00000000' + CAST(n AS VARCHAR(8)), 8),
       CHOOSE((n % 4) + 1, N'Penicillin', N'Aspirin', N'Hải sản', N'Phấn hoa'),
       CASE n % 4 WHEN 0 THEN 'TH00000002' WHEN 1 THEN 'TH00000005' END,
       CASE n % 4 WHEN 0 THEN N'Amoxicillin' WHEN 1 THEN N'Acetylsalicylic acid' END,
       CHOOSE((n % 3) + 1, 'Nhe', 'TrungBinh', 'Nang')
FROM #N WHERE n BETWEEN 1 AND 400 AND n % 3 = 0;
GO

/* ---------------------------------------------------------------- LICH HEN (800) */
-- Moi bac si 1 lich/ngay lam viec, bat dau 21/09/2026 (Thu hai). Slot chon khac nhau theo ngay.
IF OBJECT_ID('tempdb..#LH') IS NOT NULL DROP TABLE #LH;
;WITH a AS (
    SELECT n AS i, ((n - 1) % 10) + 1 AS bs, (n - 1) / 10 AS k
    FROM #N WHERE n BETWEEN 1 AND 800
), b AS (
    SELECT i, bs,
           DATEADD(DAY, (k / 6) * 7 + (k % 6), CAST('20260921' AS DATE)) AS ngay,
           (k * 7 + bs * 3) % 15 AS s,
           ((i * 37) % 400) + 1 AS bn
    FROM a
), c AS (
    SELECT i, bs, ngay, bn,
           CASE WHEN s < 8 THEN DATEADD(MINUTE, s * 30, CAST('08:00' AS TIME))
                ELSE DATEADD(MINUTE, (s - 8) * 30, CAST('13:30' AS TIME)) END AS gbd
    FROM b
)
SELECT i, bs, bn, ngay, gbd,
       DATEADD(MINUTE, 30, gbd) AS gkt,
       DATEADD(SECOND, DATEDIFF(SECOND, CAST('00:00' AS TIME), gbd), CAST(ngay AS DATETIME2)) AS nk,
       CASE WHEN ngay <= CAST('20261205' AS DATE)
            THEN (CASE WHEN i % 20 = 0 THEN N'DaHuy' WHEN i % 20 = 1 THEN N'KhongDen' ELSE N'HoanThanh' END)
            ELSE (CASE WHEN i % 3 = 0 THEN N'ChoXacNhan' ELSE N'DaXacNhan' END)
       END AS TrangThai
INTO #LH
FROM c;

INSERT INTO LichHen (MaLH, MaBN, MaBS, NgayHen, GioBatDau, GioKetThuc, LyDoKham, TrangThai, LyDoHuy)
SELECT 'LH' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'BN' + RIGHT('00000000' + CAST(bn AS VARCHAR(8)), 8),
       'BS' + RIGHT('00000000' + CAST(bs AS VARCHAR(8)), 8),
       ngay, gbd, gkt,
       CHOOSE((i % 5) + 1, N'Khám tổng quát', N'Ho, sốt', N'Đau bụng', N'Tái khám', N'Đau đầu'),
       TrangThai,
       CASE WHEN TrangThai = N'DaHuy' THEN N'Bệnh nhân báo bận' END
FROM #LH;
GO

/* ---------------------------------------------------------------- PHIEU KHAM (cac lich HoanThanh) */
INSERT INTO PhieuKham (MaPK, MaLH, MaBN, MaBS, LyDoKham, Mach, NhietDo, HuyetApTamThu, HuyetApTamTruong,
                       NhipTho, SpO2, CanNang, ChieuCao, TrieuChung, ChanDoan, MaICD10,
                       PhuongPhapDieuTri, KetLuan, LoiDan, NgayKham)
SELECT 'PK' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'LH' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'BN' + RIGHT('00000000' + CAST(bn AS VARCHAR(8)), 8),
       'BS' + RIGHT('00000000' + CAST(bs AS VARCHAR(8)), 8),
       CHOOSE((i % 5) + 1, N'Khám tổng quát', N'Ho, sốt', N'Đau bụng', N'Tái khám', N'Đau đầu'),
       60 + (i % 40),
       CAST(36.0 + (i % 15) / 10.0 AS DECIMAL(4,1)),
       100 + (i % 50),
       60 + (i % 30),
       14 + (i % 8),
       95 + (i % 5),
       CAST(45 + (i % 40) AS DECIMAL(5,2)),
       CAST(150 + (i % 35) AS DECIMAL(5,1)),
       N'Triệu chứng ghi nhận lần khám số ' + CAST(i AS NVARCHAR(5)),
       CHOOSE((i % 8) + 1, N'Viêm họng cấp', N'Cảm cúm', N'Viêm dạ dày', N'Tăng huyết áp',
                           N'Đái tháo đường type 2', N'Hen phế quản', N'Đau đầu', N'Đau thắt lưng'),
       CHOOSE((i % 8) + 1, 'J00', 'J06.9', 'K29.7', 'I10', 'E11', 'J45', 'R51', 'M54.5'),
       N'Điều trị ngoại trú',
       N'Theo dõi tại nhà',
       N'Tái khám sau 7 ngày nếu không đỡ',
       nk
FROM #LH
WHERE TrangThai = N'HoanThanh';

-- Chi dinh can lam sang cho 1/3 phieu kham
INSERT INTO PhieuChiDinh (MaCD, MaPK, MaBS, NgayChiDinh, TrangThai)
SELECT 'CD' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'PK' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'BS' + RIGHT('00000000' + CAST(bs AS VARCHAR(8)), 8),
       nk, N'DaCoKetQua'
FROM #LH WHERE TrangThai = N'HoanThanh' AND i % 3 = 0;

INSERT INTO ChiTietChiDinh (MaCTCD, MaCD, MaDV, SoLuong, DonGia, TrangThai)
SELECT 'CC' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       'CD' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       dv.MaDV, 1, dv.GiaDV, N'DaCoKetQua'
FROM #LH l
JOIN DichVu dv ON dv.MaDV = 'DV' + RIGHT('00000000' + CAST((l.i % 12) + 1 AS VARCHAR(8)), 8)
WHERE l.TrangThai = N'HoanThanh' AND l.i % 3 = 0;

INSERT INTO KetQuaCanLamSang (MaKQ, MaCTCD, TenChiSo, GiaTri, DonVi, KhoangThamChieu, BatThuong,
                              KetLuan, MaTKThucHien, NgayCoKetQua)
SELECT 'KQ' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       'CC' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       dv.TenDV, CAST(50 + (l.i % 100) AS NVARCHAR(10)), N'đơn vị', N'50 - 120',
       CASE WHEN l.i % 7 = 0 THEN 1 ELSE 0 END,
       CASE WHEN l.i % 7 = 0 THEN N'Có bất thường, cần theo dõi' ELSE N'Trong giới hạn bình thường' END,
       'TK00000003', DATEADD(HOUR, 1, l.nk)
FROM #LH l
JOIN DichVu dv ON dv.MaDV = 'DV' + RIGHT('00000000' + CAST((l.i % 12) + 1 AS VARCHAR(8)), 8)
WHERE l.TrangThai = N'HoanThanh' AND l.i % 3 = 0;
GO

/* ---------------------------------------------------------------- DON THUOC */
-- 70% phieu kham co don. Dung quy trinh that: tao don Nhap -> them dong -> xac nhan (trigger BR05 kiem tra).
INSERT INTO DonThuoc (MaDT, MaPK, MaBS, NgayKe, TrangThai)
SELECT 'DT' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'PK' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'BS' + RIGHT('00000000' + CAST(bs AS VARCHAR(8)), 8),
       nk, N'Nhap'
FROM #LH WHERE TrangThai = N'HoanThanh' AND i % 10 < 7;

-- 2 thuoc/don, hai thuoc luon khac nhau (j=0: i%20+1, j=1: (i+7)%20+1)
INSERT INTO ChiTietDonThuoc (MaCTDT, MaDT, MaThuoc, SoLuong, LieuDung, TanSuat, DuongDung, ThoiGianDung, HuongDan)
SELECT 'CT' + RIGHT('00000000' + CAST(l.i * 2 + x.j AS VARCHAR(8)), 8),
       'DT' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       'TH' + RIGHT('00000000' + CAST(((l.i + x.j * 7) % 20) + 1 AS VARCHAR(8)), 8),
       10 + (l.i % 10),
       N'1 viên',
       CHOOSE((l.i % 3) + 1, N'2 lần/ngày', N'3 lần/ngày', N'1 lần/ngày'),
       N'Uống',
       N'5 ngày',
       N'Uống sau ăn'
FROM #LH l
CROSS JOIN (VALUES (0), (1)) x(j)
WHERE l.TrangThai = N'HoanThanh' AND l.i % 10 < 7;

UPDATE DonThuoc
SET TrangThai = N'DaXacNhan', NgayXacNhan = DATEADD(MINUTE, 10, NgayKe)
WHERE TrangThai = N'Nhap';
GO

-- Cap phat 60 don dau bang SP (tru kho FEFO + ghi so cai) de kiem tra luong kho
DECLARE @dt VARCHAR(10);
DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
    SELECT TOP (60) MaDT FROM DonThuoc WHERE TrangThai = N'DaXacNhan' ORDER BY MaDT;
OPEN cur;
FETCH NEXT FROM cur INTO @dt;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC sp_CapPhatDonThuoc @MaDT = @dt, @MaTK = 'TK00000005';
    FETCH NEXT FROM cur INTO @dt;
END;
CLOSE cur;
DEALLOCATE cur;
GO

/* ---------------------------------------------------------------- HOA DON + GIAO DICH THANH TOAN */
-- Hoa don cho moi phieu kham: tien kham (+ 1 dich vu voi 1/3 so phieu), giam 10% o cac phieu i%10=0 (co nguoi duyet)
-- Luu y: hoa don mau chi gom tien kham + dich vu (chua tinh tien thuoc).
IF OBJECT_ID('tempdb..#HD') IS NOT NULL DROP TABLE #HD;
SELECT l.i, l.bn, l.bs, l.nk,
       bs.GiaKham AS TienKham,
       dv.MaDV, dv.TenDV, dv.GiaDV,
       t.Tong, g.Giam,
       CASE WHEN l.i % 12 = 0 THEN N'ChuaThanhToan'
            WHEN l.i % 25 = 0 THEN N'DaHoanTien'
            ELSE N'DaThanhToan' END AS TrangThai,
       CHOOSE((l.i % 4) + 1, N'TienMat', N'ChuyenKhoan', N'The', N'ViDienTu') AS PhuongThuc
INTO #HD
FROM #LH l
JOIN BacSi bs ON bs.MaBS = 'BS' + RIGHT('00000000' + CAST(l.bs AS VARCHAR(8)), 8)
LEFT JOIN DichVu dv ON l.i % 3 = 0
                   AND dv.MaDV = 'DV' + RIGHT('00000000' + CAST((l.i % 12) + 1 AS VARCHAR(8)), 8)
CROSS APPLY (SELECT bs.GiaKham + ISNULL(dv.GiaDV, 0) AS Tong) t
CROSS APPLY (SELECT CASE WHEN l.i % 10 = 0 THEN ROUND(t.Tong * 0.1, 0) ELSE CAST(0 AS DECIMAL(18,2)) END AS Giam) g
WHERE l.TrangThai = N'HoanThanh';

INSERT INTO HoaDon (MaHD, MaBN, MaPK, NgayLap, TongTien, GiamGia, ThanhTien, PhuongThucThanhToan, TrangThai,
                    NgayThanhToan, MaTKThu, MaTKDuyetGiam, LyDoGiamGia, NgayHoanTien, LyDoHoanTien)
SELECT 'HD2026' + RIGHT('0000' + CAST(i AS VARCHAR(4)), 4),
       'BN' + RIGHT('00000000' + CAST(bn AS VARCHAR(8)), 8),
       'PK' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       DATEADD(MINUTE, 20, nk),
       Tong, Giam, Tong - Giam,
       CASE WHEN TrangThai = N'ChuaThanhToan' THEN NULL ELSE PhuongThuc END,
       TrangThai,
       CASE WHEN TrangThai = N'ChuaThanhToan' THEN NULL ELSE DATEADD(MINUTE, 30, nk) END,
       CASE WHEN TrangThai = N'ChuaThanhToan' THEN NULL ELSE 'TK0000000' + CAST((i % 3) + 2 AS VARCHAR(1)) END,
       CASE WHEN Giam > 0 THEN 'TK00000001' END,
       CASE WHEN Giam > 0 THEN N'Khách hàng thân thiết' END,
       CASE WHEN TrangThai = N'DaHoanTien' THEN DATEADD(DAY, 1, nk) END,
       CASE WHEN TrangThai = N'DaHoanTien' THEN N'Bệnh nhân yêu cầu hoàn tiền' END
FROM #HD;

INSERT INTO ChiTietHoaDon (MaCTHD, MaHD, TenHang, LoaiHang, MaDV, SoLuong, DonGia, ThanhTien)
SELECT 'CH' + RIGHT('00000000' + CAST(i * 2 AS VARCHAR(8)), 8),
       'HD2026' + RIGHT('0000' + CAST(i AS VARCHAR(4)), 4),
       N'Tiền khám', N'TienKham', NULL, 1, TienKham, TienKham
FROM #HD;

INSERT INTO ChiTietHoaDon (MaCTHD, MaHD, TenHang, LoaiHang, MaDV, SoLuong, DonGia, ThanhTien)
SELECT 'CH' + RIGHT('00000000' + CAST(i * 2 + 1 AS VARCHAR(8)), 8),
       'HD2026' + RIGHT('0000' + CAST(i AS VARCHAR(4)), 4),
       TenDV, N'DichVu', MaDV, 1, GiaDV, GiaDV
FROM #HD WHERE MaDV IS NOT NULL;

-- Thanh toan online (chuyen khoan / the / vi dien tu) qua cong thanh toan
INSERT INTO GiaoDichThanhToan (MaGDTT, MaHD, Cong, MaThamChieuCong, LoaiGD, SoTien, TrangThai, Payload, NgayTao)
SELECT 'GT' + RIGHT('00000000' + CAST(i * 2 AS VARCHAR(8)), 8),
       'HD2026' + RIGHT('0000' + CAST(i AS VARCHAR(4)), 4),
       CHOOSE((i % 2) + 1, 'VNPAY', 'MOMO'),
       'TXN' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'ThanhToan', Tong - Giam, 'ThanhCong',
       N'{"ref":"TXN' + RIGHT('00000000' + CAST(i AS NVARCHAR(8)), 8) + N'","status":"success"}',
       DATEADD(MINUTE, 30, nk)
FROM #HD
WHERE TrangThai IN (N'DaThanhToan', N'DaHoanTien') AND PhuongThuc <> N'TienMat';

INSERT INTO GiaoDichThanhToan (MaGDTT, MaHD, Cong, MaThamChieuCong, LoaiGD, SoTien, TrangThai, Payload, NgayTao)
SELECT 'GT' + RIGHT('00000000' + CAST(i * 2 + 1 AS VARCHAR(8)), 8),
       'HD2026' + RIGHT('0000' + CAST(i AS VARCHAR(4)), 4),
       CHOOSE((i % 2) + 1, 'VNPAY', 'MOMO'),
       'RF' + RIGHT('00000000' + CAST(i AS VARCHAR(8)), 8),
       'HoanTien', Tong - Giam, 'ThanhCong',
       N'{"ref":"RF' + RIGHT('00000000' + CAST(i AS NVARCHAR(8)), 8) + N'","status":"refunded"}',
       DATEADD(DAY, 1, nk)
FROM #HD
WHERE TrangThai = N'DaHoanTien' AND PhuongThuc <> N'TienMat';
GO

/* ---------------------------------------------------------------- THONG BAO */
-- Lich tuong lai: nhac lich 24h truoc (da toi han co the Failed de kiem tra man hinh loi)
INSERT INTO ThongBao (MaTB, MaBN, MaLH, Kenh, NguoiNhan, TieuDe, NoiDung, LoaiThongBao,
                      ThoiGianHenGui, TrangThai, SoLanThu, LoiGui)
SELECT 'TB' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       b.MaBN,
       'LH' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       'SMS', b.SoDienThoai,
       N'Nhắc lịch khám',
       N'Bạn có lịch khám ngày ' + CONVERT(NVARCHAR(10), l.ngay, 103) + N' lúc ' + CONVERT(NVARCHAR(5), l.gbd, 108),
       'NhacLich',
       DATEADD(HOUR, -24, l.nk),
       CASE WHEN l.i % 9 = 0 THEN 'Failed' ELSE 'Pending' END,
       CASE WHEN l.i % 9 = 0 THEN 3 ELSE 0 END,
       CASE WHEN l.i % 9 = 0 THEN N'SMS gateway timeout' END
FROM #LH l
JOIN BenhNhan b ON b.MaBN = 'BN' + RIGHT('00000000' + CAST(l.bn AS VARCHAR(8)), 8)
WHERE l.TrangThai IN (N'ChoXacNhan', N'DaXacNhan');

-- Lich da kham: thong bao xac nhan da gui thanh cong (1/4 so lich)
INSERT INTO ThongBao (MaTB, MaBN, MaLH, Kenh, NguoiNhan, TieuDe, NoiDung, LoaiThongBao,
                      ThoiGianHenGui, ThoiGianDaGui, TrangThai, SoLanThu)
SELECT 'TB' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       b.MaBN,
       'LH' + RIGHT('00000000' + CAST(l.i AS VARCHAR(8)), 8),
       'SMS', b.SoDienThoai,
       N'Xác nhận lịch khám',
       N'Lịch khám ngày ' + CONVERT(NVARCHAR(10), l.ngay, 103) + N' đã được xác nhận.',
       'XacNhanLich',
       DATEADD(DAY, -2, l.nk), DATEADD(DAY, -2, l.nk), 'Sent', 1
FROM #LH l
JOIN BenhNhan b ON b.MaBN = 'BN' + RIGHT('00000000' + CAST(l.bn AS VARCHAR(8)), 8)
WHERE l.TrangThai = N'HoanThanh' AND l.i % 4 = 0;
GO

/* ---------------------------------------------------------------- DONG BO SEQUENCE SAU KHI NAP MA THU CONG */
DECLARE @sql NVARCHAR(200);
SELECT @sql = N'ALTER SEQUENCE seq_BenhNhan RESTART WITH ' + CAST(ISNULL(MAX(CAST(RIGHT(MaBN, 8) AS INT)), 0) + 1 AS NVARCHAR(20)) FROM BenhNhan;
EXEC (@sql);
SELECT @sql = N'ALTER SEQUENCE seq_LichHen RESTART WITH ' + CAST(ISNULL(MAX(CAST(RIGHT(MaLH, 8) AS INT)), 0) + 1 AS NVARCHAR(20)) FROM LichHen;
EXEC (@sql);
SELECT @sql = N'ALTER SEQUENCE seq_HoaDon RESTART WITH ' + CAST(ISNULL(MAX(CAST(RIGHT(MaHD, 4) AS INT)), 0) + 1 AS NVARCHAR(20)) FROM HoaDon WHERE MaHD LIKE 'HD2026%';
EXEC (@sql);
GO

/* ---------------------------------------------------------------- THONG KE */
SELECT x.Bang, x.SoDong
FROM (
    SELECT 'TaiKhoan' AS Bang, COUNT(*) AS SoDong FROM TaiKhoan
    UNION ALL SELECT 'Quyen', COUNT(*) FROM Quyen
    UNION ALL SELECT 'VaiTroQuyen', COUNT(*) FROM VaiTroQuyen
    UNION ALL SELECT 'BacSi', COUNT(*) FROM BacSi
    UNION ALL SELECT 'LichLamViec', COUNT(*) FROM LichLamViec
    UNION ALL SELECT 'BenhNhan', COUNT(*) FROM BenhNhan
    UNION ALL SELECT 'HoSoBenhAn', COUNT(*) FROM HoSoBenhAn
    UNION ALL SELECT 'DiUng', COUNT(*) FROM DiUng
    UNION ALL SELECT 'Thuoc', COUNT(*) FROM Thuoc
    UNION ALL SELECT 'LoThuoc', COUNT(*) FROM LoThuoc
    UNION ALL SELECT 'GiaoDichKho', COUNT(*) FROM GiaoDichKho
    UNION ALL SELECT 'LichHen', COUNT(*) FROM LichHen
    UNION ALL SELECT 'PhieuKham', COUNT(*) FROM PhieuKham
    UNION ALL SELECT 'ChiTietChiDinh', COUNT(*) FROM ChiTietChiDinh
    UNION ALL SELECT 'KetQuaCanLamSang', COUNT(*) FROM KetQuaCanLamSang
    UNION ALL SELECT 'DonThuoc', COUNT(*) FROM DonThuoc
    UNION ALL SELECT 'ChiTietDonThuoc', COUNT(*) FROM ChiTietDonThuoc
    UNION ALL SELECT 'HoaDon', COUNT(*) FROM HoaDon
    UNION ALL SELECT 'ChiTietHoaDon', COUNT(*) FROM ChiTietHoaDon
    UNION ALL SELECT 'GiaoDichThanhToan', COUNT(*) FROM GiaoDichThanhToan
    UNION ALL SELECT 'ThongBao', COUNT(*) FROM ThongBao
) x
UNION ALL
SELECT N'>>> TONG', (SELECT COUNT(*) FROM TaiKhoan) + (SELECT COUNT(*) FROM BenhNhan) + (SELECT COUNT(*) FROM HoSoBenhAn)
     + (SELECT COUNT(*) FROM LichHen) + (SELECT COUNT(*) FROM PhieuKham) + (SELECT COUNT(*) FROM DonThuoc)
     + (SELECT COUNT(*) FROM ChiTietDonThuoc) + (SELECT COUNT(*) FROM HoaDon) + (SELECT COUNT(*) FROM ChiTietHoaDon)
     + (SELECT COUNT(*) FROM ThongBao) + (SELECT COUNT(*) FROM GiaoDichKho);
GO
