-- Csdl V3: da ap dung review (filtered unique, di ung, lich nghi, cau hinh, thanh toan online...)
CREATE DATABASE PhongKham;
GO

USE PhongKham;
GO

/* =====================================================================
   SEQUENCE sinh ma tu dong: BN00000001, LH00000001, HD2026xxxx, GD00000001
   (seq_HoaDon: ALTER SEQUENCE seq_HoaDon RESTART WITH 1 vao 01/01 hang nam)
   ===================================================================== */
CREATE SEQUENCE seq_BenhNhan    AS INT START WITH 1 INCREMENT BY 1 CACHE 20;
CREATE SEQUENCE seq_LichHen     AS INT START WITH 1 INCREMENT BY 1 CACHE 20;
CREATE SEQUENCE seq_HoaDon      AS INT START WITH 1 INCREMENT BY 1 CACHE 20;
CREATE SEQUENCE seq_GiaoDichKho AS INT START WITH 1 INCREMENT BY 1 CACHE 20;
GO

/* =====================================================================
   NHOM 1: VAI TRO - QUYEN - TAI KHOAN - TOKEN
   ===================================================================== */

-- 1. VAI TRO (thay cho CHECK VaiTro trong TaiKhoan)
CREATE TABLE VaiTro (
    MaVaiTro VARCHAR(10) PRIMARY KEY,
    TenVaiTro NVARCHAR(50) NOT NULL UNIQUE,
    MoTa NVARCHAR(255),
    TrangThai BIT NOT NULL DEFAULT 1,
    CHECK (MaVaiTro IN ('ADMIN','LETAN','BACSI','DUOCSI','BENHNHAN'))
);
GO

-- 2. QUYEN (theo man hinh + hanh dong)
CREATE TABLE Quyen (
    MaQuyen VARCHAR(10) PRIMARY KEY,
    ManHinh VARCHAR(50) NOT NULL,
    HanhDong VARCHAR(20) NOT NULL,
    MoTa NVARCHAR(255),
    UNIQUE (ManHinh, HanhDong),
    CHECK (HanhDong IN ('Xem','Them','Sua','Xoa','Duyet','Xuat'))
);
GO

-- 3. VAI TRO - QUYEN
CREATE TABLE VaiTroQuyen (
    MaVaiTro VARCHAR(10) NOT NULL,
    MaQuyen VARCHAR(10) NOT NULL,
    PRIMARY KEY (MaVaiTro, MaQuyen),
    FOREIGN KEY (MaVaiTro) REFERENCES VaiTro(MaVaiTro),
    FOREIGN KEY (MaQuyen) REFERENCES Quyen(MaQuyen)
);
GO

-- 4. TAI KHOAN
CREATE TABLE TaiKhoan (
    MaTK VARCHAR(10) PRIMARY KEY,
    TenDangNhap VARCHAR(50) NOT NULL UNIQUE,
    MatKhauHash VARCHAR(255) NOT NULL,
    Email VARCHAR(100),
    SoDienThoai VARCHAR(15),
    MaVaiTro VARCHAR(10) NOT NULL,
    TrangThai BIT NOT NULL DEFAULT 1,
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    NgayXoa DATETIME2,
    Bat2FA BIT NOT NULL DEFAULT 0,
    Khoa2FA VARCHAR(255),                   -- secret TOTP (nen ma hoa o tang ung dung)
    FOREIGN KEY (MaVaiTro) REFERENCES VaiTro(MaVaiTro),
    CHECK (Bat2FA = 0 OR Khoa2FA IS NOT NULL),
    CHECK (Email IS NULL OR Email LIKE '%_@_%._%'),
    CHECK (SoDienThoai IS NULL OR
        (LEN(SoDienThoai) BETWEEN 9 AND 15
         AND SoDienThoai NOT LIKE '%[^0-9+]%'))
);
GO

CREATE UNIQUE INDEX UX_TaiKhoan_Email ON TaiKhoan(Email) WHERE Email IS NOT NULL;
GO

-- 5. REFRESH TOKEN (JWT)
CREATE TABLE RefreshToken (
    MaRT VARCHAR(10) PRIMARY KEY,
    MaTK VARCHAR(10) NOT NULL,
    TokenHash VARCHAR(255) NOT NULL UNIQUE,
    NgayTao DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    NgayHetHan DATETIME2 NOT NULL,
    NgayThuHoi DATETIME2,
    DiaChiIP VARCHAR(50),
    ThongTinThietBi NVARCHAR(255),
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK),
    CHECK (NgayHetHan > NgayTao)
);
GO

-- 6. DAT LAI MAT KHAU
CREATE TABLE DatLaiMatKhau (
    MaDL VARCHAR(10) PRIMARY KEY,
    MaTK VARCHAR(10) NOT NULL,
    TokenHash VARCHAR(255) NOT NULL UNIQUE,
    NgayTao DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    NgayHetHan DATETIME2 NOT NULL,
    NgaySuDung DATETIME2,
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK),
    CHECK (NgayHetHan > NgayTao)
);
GO

/* =====================================================================
   NHOM 2: BENH NHAN - BAC SI - LICH
   ===================================================================== */

-- 7. CHUYEN KHOA
CREATE TABLE ChuyenKhoa (
    MaCK VARCHAR(10) PRIMARY KEY,
    TenCK NVARCHAR(100) NOT NULL UNIQUE,
    MoTa NVARCHAR(255),
    TrangThai BIT NOT NULL DEFAULT 1
);
GO

-- 8. BENH NHAN
CREATE TABLE BenhNhan (
    MaBN VARCHAR(10) PRIMARY KEY
        DEFAULT ('BN' + RIGHT('00000000' + CAST(NEXT VALUE FOR seq_BenhNhan AS VARCHAR(8)), 8)),
    MaTK VARCHAR(10),                       -- NULL = benh nhan vang lai
    HoTen NVARCHAR(100) NOT NULL,
    NgaySinh DATE,
    GioiTinh NVARCHAR(10),
    DiaChi NVARCHAR(255),
    SoDienThoai VARCHAR(15),
    Email VARCHAR(100),
    CCCD VARCHAR(12),
    SoBHYT VARCHAR(50),
    NguoiLienHeKhanCap NVARCHAR(100),
    SDTLienHeKhanCap VARCHAR(15),
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK),
    CHECK (GioiTinh IS NULL OR GioiTinh IN
        (N'Nam', N'Nu', N'Khac')),
    CHECK (NgaySinh IS NULL OR
        NgaySinh <= CAST(GETDATE() AS DATE)),
    CHECK (SoDienThoai IS NULL OR
        (LEN(SoDienThoai) BETWEEN 9 AND 15
         AND SoDienThoai NOT LIKE '%[^0-9+]%')),
    CHECK (SDTLienHeKhanCap IS NULL OR
        (LEN(SDTLienHeKhanCap) BETWEEN 9 AND 15
         AND SDTLienHeKhanCap NOT LIKE '%[^0-9+]%')),
    CHECK (Email IS NULL OR Email LIKE '%_@_%._%'),
    CHECK (CCCD IS NULL OR
        (LEN(CCCD) = 12 AND CCCD NOT LIKE '%[^0-9]%'))
);
GO

CREATE INDEX IX_BenhNhan_SoDienThoai ON BenhNhan(SoDienThoai)
    WHERE NgayXoa IS NULL;
CREATE INDEX IX_BenhNhan_HoTen ON BenhNhan(HoTen)
    WHERE NgayXoa IS NULL;
CREATE UNIQUE INDEX UX_BenhNhan_CCCD ON BenhNhan(CCCD)
    WHERE CCCD IS NOT NULL;
CREATE UNIQUE INDEX UX_BenhNhan_MaTK ON BenhNhan(MaTK)
    WHERE MaTK IS NOT NULL;
GO

-- 9. BAC SI
CREATE TABLE BacSi (
    MaBS VARCHAR(10) PRIMARY KEY,
    MaTK VARCHAR(10),
    MaCK VARCHAR(10),
    HoTen NVARCHAR(100) NOT NULL,
    BangCap NVARCHAR(100),
    GiaKham DECIMAL(18,2) NOT NULL DEFAULT 0,
    TrangThai BIT DEFAULT 1,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK),
    FOREIGN KEY (MaCK) REFERENCES ChuyenKhoa(MaCK),
    CHECK (GiaKham >= 0)
);
GO

CREATE UNIQUE INDEX UX_BacSi_MaTK ON BacSi(MaTK) WHERE MaTK IS NOT NULL;
GO

-- 10. LICH LAM VIEC CUA BAC SI
CREATE TABLE LichLamViec (
    MaLLV VARCHAR(10) PRIMARY KEY,
    MaBS VARCHAR(10) NOT NULL,
    ThuTrongTuan TINYINT NOT NULL,          -- 2..7 = Thu 2..Thu 7, 8 = Chu nhat
    GioBatDau TIME NOT NULL,
    GioKetThuc TIME NOT NULL,
    ThoiLuongSlotPhut INT NOT NULL DEFAULT 30,
    HieuLucTu DATE NOT NULL,
    HieuLucDen DATE,
    TrangThai BIT NOT NULL DEFAULT 1,
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
    CHECK (ThuTrongTuan BETWEEN 2 AND 8),
    CHECK (GioKetThuc > GioBatDau),
    CHECK (ThoiLuongSlotPhut > 0),
    CHECK (HieuLucDen IS NULL OR HieuLucDen >= HieuLucTu)
);
GO

-- 10b. LICH NGHI (nghi phep / nghi le). MaBS NULL = nghi toan phong kham.
-- Co GioBatDau/GioKetThuc = nghi mot phan ngay (khi do NgayBatDau = NgayKetThuc).
CREATE TABLE LichNghi (
    MaLN VARCHAR(10) PRIMARY KEY,
    MaBS VARCHAR(10),
    NgayBatDau DATE NOT NULL,
    NgayKetThuc DATE NOT NULL,
    GioBatDau TIME,
    GioKetThuc TIME,
    LoaiNghi VARCHAR(10) NOT NULL,
    LyDo NVARCHAR(255),
    MaTKTao VARCHAR(10),
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
    FOREIGN KEY (MaTKTao) REFERENCES TaiKhoan(MaTK),
    CHECK (NgayKetThuc >= NgayBatDau),
    CHECK (LoaiNghi IN ('Le', 'NghiPhep', 'Khac')),
    CHECK ((GioBatDau IS NULL AND GioKetThuc IS NULL)
        OR (GioBatDau IS NOT NULL AND GioKetThuc IS NOT NULL
            AND GioKetThuc > GioBatDau AND NgayBatDau = NgayKetThuc))
);
GO

CREATE INDEX IX_LichNghi_BacSi ON LichNghi(MaBS, NgayBatDau, NgayKetThuc);
GO

-- 11. LICH HEN
CREATE TABLE LichHen (
    MaLH VARCHAR(10) PRIMARY KEY
        DEFAULT ('LH' + RIGHT('00000000' + CAST(NEXT VALUE FOR seq_LichHen AS VARCHAR(8)), 8)),
    MaBN VARCHAR(10) NOT NULL,
    MaBS VARCHAR(10) NOT NULL,
    NgayHen DATE NOT NULL,
    GioBatDau TIME NOT NULL,
    GioKetThuc TIME NOT NULL,
    LyDoKham NVARCHAR(255),
    TrangThai NVARCHAR(30) NOT NULL DEFAULT N'ChoXacNhan',
    LyDoHuy NVARCHAR(255),
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
    CHECK (GioKetThuc > GioBatDau),
    UNIQUE (MaLH, MaBN, MaBS),              -- de PhieuKham tro FK ghep, dam bao khop BN/BS
    CHECK (TrangThai IN (
        N'ChoXacNhan', N'DaXacNhan', N'DaTiepNhan',
        N'DangKham', N'HoanThanh', N'DaHuy', N'KhongDen'
    )),
    CHECK (TrangThai <> N'DaHuy' OR LyDoHuy IS NOT NULL)
);
GO

-- BR02: index nay chi chan trung dung gio bat dau. Chong slot chong nhau,
-- gio hen nam trong LichLamViec, ngay nghi: xem trigger trg_LichHen_KiemTra.
CREATE UNIQUE INDEX UX_LichHen_BacSi_Slot
    ON LichHen(MaBS, NgayHen, GioBatDau)
    WHERE TrangThai <> N'DaHuy' AND TrangThai <> N'KhongDen';
CREATE INDEX IX_LichHen_BenhNhan ON LichHen(MaBN, NgayHen);
GO

/* =====================================================================
   NHOM 3: KHAM BENH - CAN LAM SANG
   ===================================================================== */

-- 12. HO SO BENH AN
-- (di ung duoc tach sang bang DiUng, xem sau bang Thuoc)
CREATE TABLE HoSoBenhAn (
    MaHS VARCHAR(10) PRIMARY KEY,
    MaBN VARCHAR(10) NOT NULL UNIQUE,
    NhomMau VARCHAR(5),
    TienSuBenh NVARCHAR(MAX),
    TienSuPhauThuat NVARCHAR(MAX),
    BenhNen NVARCHAR(MAX),
    TienSuGiaDinh NVARCHAR(MAX),
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    CHECK (NhomMau IS NULL OR
        NhomMau IN ('A','B','AB','O',
                    'A+','A-','B+','B-','AB+','AB-','O+','O-'))
);
GO

-- 13. PHIEU KHAM
-- (cot KetQuaCanLamSang cu duoc chuyen sang cac bang can lam sang)
CREATE TABLE PhieuKham (
    MaPK VARCHAR(10) PRIMARY KEY,
    MaLH VARCHAR(10) NOT NULL UNIQUE,
    MaBN VARCHAR(10) NOT NULL,
    MaBS VARCHAR(10) NOT NULL,
    LyDoKham NVARCHAR(255),
    Mach INT,
    NhietDo DECIMAL(4,1),
    HuyetApTamThu INT,
    HuyetApTamTruong INT,
    NhipTho INT,
    SpO2 INT,
    CanNang DECIMAL(5,2),
    ChieuCao DECIMAL(5,1),
    TrieuChung NVARCHAR(MAX),
    ChanDoan NVARCHAR(MAX),
    MaICD10 VARCHAR(10),
    PhuongPhapDieuTri NVARCHAR(MAX),
    KetLuan NVARCHAR(MAX),
    LoiDan NVARCHAR(MAX),
    GhiChu NVARCHAR(MAX),
    NgayKham DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaLH, MaBN, MaBS) REFERENCES LichHen(MaLH, MaBN, MaBS),  -- BN/BS phai khop lich hen
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
    UNIQUE (MaPK, MaBN),                    -- de HoaDon tro FK ghep
    CHECK (Mach IS NULL OR Mach BETWEEN 20 AND 300),
    CHECK (NhietDo IS NULL OR NhietDo BETWEEN 30 AND 45),
    CHECK (HuyetApTamThu IS NULL OR HuyetApTamThu BETWEEN 40 AND 300),
    CHECK (HuyetApTamTruong IS NULL OR HuyetApTamTruong BETWEEN 20 AND 200),
    CHECK (HuyetApTamThu IS NULL OR HuyetApTamTruong IS NULL
           OR HuyetApTamThu > HuyetApTamTruong),
    CHECK (NhipTho IS NULL OR NhipTho BETWEEN 5 AND 80),
    CHECK (SpO2 IS NULL OR SpO2 BETWEEN 0 AND 100),
    CHECK (CanNang IS NULL OR CanNang > 0),
    CHECK (ChieuCao IS NULL OR ChieuCao > 0),
    CHECK (MaICD10 IS NULL OR MaICD10 LIKE '[A-Z][0-9][0-9]'
           OR MaICD10 LIKE '[A-Z][0-9][0-9].%')
);
GO

CREATE INDEX IX_PhieuKham_BenhNhan ON PhieuKham(MaBN, NgayKham)
    WHERE NgayXoa IS NULL;
CREATE INDEX IX_PhieuKham_BacSi ON PhieuKham(MaBS, NgayKham)
    WHERE NgayXoa IS NULL;
GO

-- 14. DICH VU (can lam sang, thu thuat...) kem gia
CREATE TABLE DichVu (
    MaDV VARCHAR(10) PRIMARY KEY,
    TenDV NVARCHAR(150) NOT NULL,
    LoaiDV NVARCHAR(30) NOT NULL,
    GiaDV DECIMAL(18,2) NOT NULL DEFAULT 0,
    TrangThai BIT NOT NULL DEFAULT 1,
    NgayXoa DATETIME2,
    CHECK (LoaiDV IN (N'XetNghiem', N'ChanDoanHinhAnh',
                      N'ThuThuat', N'Khac')),
    CHECK (GiaDV >= 0)
);
GO

-- 15. PHIEU CHI DINH
CREATE TABLE PhieuChiDinh (
    MaCD VARCHAR(10) PRIMARY KEY,
    MaPK VARCHAR(10) NOT NULL,
    MaBS VARCHAR(10) NOT NULL,
    NgayChiDinh DATETIME2 DEFAULT SYSDATETIME(),
    GhiChu NVARCHAR(255),
    TrangThai NVARCHAR(30) DEFAULT N'ChoThucHien',
    NgayXoa DATETIME2,
    FOREIGN KEY (MaPK) REFERENCES PhieuKham(MaPK),
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
    CHECK (TrangThai IN (N'ChoThucHien', N'DangThucHien',
                         N'DaCoKetQua', N'Huy'))
);
GO

-- 16. CHI TIET CHI DINH (moi dong = 1 dich vu duoc chi dinh)
CREATE TABLE ChiTietChiDinh (
    MaCTCD VARCHAR(10) PRIMARY KEY,
    MaCD VARCHAR(10) NOT NULL,
    MaDV VARCHAR(10) NOT NULL,
    SoLuong INT NOT NULL DEFAULT 1,
    DonGia DECIMAL(18,2) NOT NULL,          -- chot gia tai thoi diem chi dinh
    TrangThai NVARCHAR(30) DEFAULT N'ChoThucHien',
    FOREIGN KEY (MaCD) REFERENCES PhieuChiDinh(MaCD),
    FOREIGN KEY (MaDV) REFERENCES DichVu(MaDV),
    UNIQUE (MaCD, MaDV),
    CHECK (SoLuong > 0),
    CHECK (DonGia >= 0),
    CHECK (TrangThai IN (N'ChoThucHien', N'DaCoKetQua', N'Huy'))
);
GO

-- 17. KET QUA CAN LAM SANG (nhieu ket qua cho 1 dich vu / 1 lan kham)
CREATE TABLE KetQuaCanLamSang (
    MaKQ VARCHAR(10) PRIMARY KEY,
    MaCTCD VARCHAR(10) NOT NULL,
    TenChiSo NVARCHAR(150) NOT NULL,
    GiaTri NVARCHAR(100),
    DonVi NVARCHAR(30),
    KhoangThamChieu NVARCHAR(100),
    BatThuong BIT NOT NULL DEFAULT 0,
    KetLuan NVARCHAR(MAX),
    MaTKThucHien VARCHAR(10),
    NgayCoKetQua DATETIME2 DEFAULT SYSDATETIME(),
    NgayXoa DATETIME2,
    FOREIGN KEY (MaCTCD) REFERENCES ChiTietChiDinh(MaCTCD),
    FOREIGN KEY (MaTKThucHien) REFERENCES TaiKhoan(MaTK)
);
GO

-- 18. FILE DINH KEM CUA KET QUA
CREATE TABLE FileDinhKem (
    MaFile VARCHAR(10) PRIMARY KEY,
    MaKQ VARCHAR(10) NOT NULL,
    TenFile NVARCHAR(255) NOT NULL,
    DuongDan NVARCHAR(500) NOT NULL,
    LoaiFile VARCHAR(100),                  -- MIME type, vd application/pdf
    KichThuocByte BIGINT,
    MaTKTaiLen VARCHAR(10),
    NgayTai DATETIME2 DEFAULT SYSDATETIME(),
    NgayXoa DATETIME2,
    FOREIGN KEY (MaKQ) REFERENCES KetQuaCanLamSang(MaKQ),
    FOREIGN KEY (MaTKTaiLen) REFERENCES TaiKhoan(MaTK),
    CHECK (KichThuocByte IS NULL OR KichThuocByte > 0)
);
GO

/* =====================================================================
   NHOM 4: THUOC - KHO - DON THUOC
   ===================================================================== */

-- 19. THUOC
-- (HanSuDung va SoLuongTon nam o LoThuoc. Ton tong = view vw_TonKhoThuoc,
--  khong luu cot SoLuongTon o day de khong bao gio lech so voi cac lo)
CREATE TABLE Thuoc (
    MaThuoc VARCHAR(10) PRIMARY KEY,
    TenThuoc NVARCHAR(150) NOT NULL,
    HoatChat NVARCHAR(150),
    HamLuong NVARCHAR(50),
    DangBaoChe NVARCHAR(50),
    DonViTinh NVARCHAR(30) NOT NULL,
    NhaSanXuat NVARCHAR(100),
    DinhMucTonToiThieu INT NOT NULL DEFAULT 0,
    GiaNhap DECIMAL(18,2) NOT NULL DEFAULT 0,
    GiaBan DECIMAL(18,2) NOT NULL DEFAULT 0,
    TrangThai BIT DEFAULT 1,
    NgayXoa DATETIME2,
    CHECK (DinhMucTonToiThieu >= 0),
    CHECK (GiaNhap >= 0),
    CHECK (GiaBan >= 0)
);
GO

-- 19b. DI UNG (cau truc, de canh bao khi ke don - xem fn_CanhBaoDiUng)
-- Khop theo MaThuoc cu the va/hoac HoatChat (so khop LIKE '%HoatChat%').
CREATE TABLE DiUng (
    MaDU VARCHAR(10) PRIMARY KEY,
    MaBN VARCHAR(10) NOT NULL,
    TacNhan NVARCHAR(150) NOT NULL,         -- ten tac nhan: Penicillin, hai san, phan hoa...
    MaThuoc VARCHAR(10),
    HoatChat NVARCHAR(150),
    MucDo VARCHAR(10) NOT NULL DEFAULT 'TrungBinh',
    PhanUng NVARCHAR(255),
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaThuoc) REFERENCES Thuoc(MaThuoc),
    CHECK (MucDo IN ('Nhe', 'TrungBinh', 'Nang'))
);
GO

CREATE INDEX IX_DiUng_BenhNhan ON DiUng(MaBN) WHERE NgayXoa IS NULL;
CREATE UNIQUE INDEX UX_DiUng_BN_TacNhan ON DiUng(MaBN, TacNhan) WHERE NgayXoa IS NULL;
GO

-- 20. LO THUOC (xuat theo FEFO: han dung som nhat xuat truoc)
CREATE TABLE LoThuoc (
    MaLo VARCHAR(10) PRIMARY KEY,
    MaThuoc VARCHAR(10) NOT NULL,
    SoLo VARCHAR(50) NOT NULL,
    NgaySanXuat DATE,
    HanSuDung DATE NOT NULL,
    GiaNhap DECIMAL(18,2) NOT NULL DEFAULT 0,
    SoLuongTon INT NOT NULL DEFAULT 0,
    NgayNhap DATETIME2 DEFAULT SYSDATETIME(),
    TrangThai BIT NOT NULL DEFAULT 1,
    PhienBan ROWVERSION,                    -- chong ghi de dong thoi
    FOREIGN KEY (MaThuoc) REFERENCES Thuoc(MaThuoc),
    UNIQUE (MaThuoc, SoLo),
    CHECK (SoLuongTon >= 0),
    CHECK (GiaNhap >= 0),
    CHECK (NgaySanXuat IS NULL OR NgaySanXuat < HanSuDung)
);
GO

-- Index phuc vu chon lo FEFO
CREATE INDEX IX_LoThuoc_FEFO ON LoThuoc(MaThuoc, HanSuDung)
    INCLUDE (SoLuongTon)
    WHERE SoLuongTon > 0 AND TrangThai = 1;
GO

-- 21. DON THUOC
CREATE TABLE DonThuoc (
    MaDT VARCHAR(10) PRIMARY KEY,
    MaPK VARCHAR(10) NOT NULL,
    MaBS VARCHAR(10) NOT NULL,
    NgayKe DATETIME2 DEFAULT SYSDATETIME(),
    NgayXacNhan DATETIME2,
    GhiChu NVARCHAR(255),
    TrangThai NVARCHAR(30) NOT NULL DEFAULT N'Nhap',
    PhienBan ROWVERSION,                    -- chong ghi de dong thoi
    MaTKCapPhat VARCHAR(10),                -- duoc si cap phat
    NgayCapPhat DATETIME2,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaPK) REFERENCES PhieuKham(MaPK),
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
    FOREIGN KEY (MaTKCapPhat) REFERENCES TaiKhoan(MaTK),
    CHECK (TrangThai IN (
        N'Nhap', N'DaXacNhan', N'DaCapThuoc', N'Huy'
    )),
    CHECK (TrangThai <> N'DaCapThuoc' OR
           (MaTKCapPhat IS NOT NULL AND NgayCapPhat IS NOT NULL)),
    CHECK (TrangThai NOT IN (N'DaXacNhan', N'DaCapThuoc')
           OR NgayXacNhan IS NOT NULL)
);
GO

-- 22. CHI TIET DON THUOC
CREATE TABLE ChiTietDonThuoc (
    MaCTDT VARCHAR(10) PRIMARY KEY,
    MaDT VARCHAR(10) NOT NULL,
    MaThuoc VARCHAR(10) NOT NULL,
    SoLuong INT NOT NULL,
    SoLuongThucCap INT,
    LieuDung NVARCHAR(100),
    TanSuat NVARCHAR(100),
    DuongDung NVARCHAR(50),
    ThoiGianDung NVARCHAR(100),
    HuongDan NVARCHAR(255),
    FOREIGN KEY (MaDT) REFERENCES DonThuoc(MaDT),
    FOREIGN KEY (MaThuoc) REFERENCES Thuoc(MaThuoc),
    UNIQUE (MaDT, MaThuoc),                 -- khong ke trung thuoc trong 1 don
    CHECK (SoLuong > 0),
    CHECK (SoLuongThucCap IS NULL OR
           (SoLuongThucCap >= 0 AND SoLuongThucCap <= SoLuong))
);
GO

-- 23. GIAO DICH KHO (nhap / xuat / dieu chinh) - BR06..BR08
-- SoLuongThayDoi co dau: nhap > 0, xuat < 0, dieu chinh khac 0
CREATE TABLE GiaoDichKho (
    MaGD VARCHAR(10) PRIMARY KEY
        DEFAULT ('GD' + RIGHT('00000000' + CAST(NEXT VALUE FOR seq_GiaoDichKho AS VARCHAR(8)), 8)),
    MaLo VARCHAR(10) NOT NULL,
    LoaiGD VARCHAR(15) NOT NULL,
    SoLuongThayDoi INT NOT NULL,
    DonGia DECIMAL(18,2),
    LyDo NVARCHAR(255),
    MaCTDT VARCHAR(10),                     -- co khi xuat theo don thuoc
    MaTK VARCHAR(10) NOT NULL,              -- nguoi thuc hien
    ThoiGian DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    FOREIGN KEY (MaLo) REFERENCES LoThuoc(MaLo),
    FOREIGN KEY (MaCTDT) REFERENCES ChiTietDonThuoc(MaCTDT),
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK),
    CHECK (LoaiGD IN ('Nhap','Xuat','DieuChinh')),
    CHECK ((LoaiGD = 'Nhap' AND SoLuongThayDoi > 0)
        OR (LoaiGD = 'Xuat' AND SoLuongThayDoi < 0)
        OR (LoaiGD = 'DieuChinh' AND SoLuongThayDoi <> 0)),
    CHECK (LoaiGD <> 'DieuChinh' OR LyDo IS NOT NULL),
    CHECK (MaCTDT IS NULL OR LoaiGD = 'Xuat'),
    CHECK (DonGia IS NULL OR DonGia >= 0)
);
GO

CREATE INDEX IX_GiaoDichKho_Lo ON GiaoDichKho(MaLo, ThoiGian);
CREATE INDEX IX_GiaoDichKho_CTDT ON GiaoDichKho(MaCTDT)
    WHERE MaCTDT IS NOT NULL;
GO

/* =====================================================================
   NHOM 5: HOA DON - THONG BAO - NHAT KY
   ===================================================================== */

-- 24. HOA DON
-- Giam gia phai co nguoi duyet + ly do. Hoan tien phai co ngay + ly do.
-- FK ghep (MaPK, MaBN) => MaBN cua hoa don luon khop phieu kham.
CREATE TABLE HoaDon (
    MaHD VARCHAR(10) PRIMARY KEY
        DEFAULT ('HD' + CAST(YEAR(SYSDATETIME()) AS CHAR(4))
                 + RIGHT('0000' + CAST(NEXT VALUE FOR seq_HoaDon AS VARCHAR(10)), 4)),
    MaBN VARCHAR(10) NOT NULL,
    MaPK VARCHAR(10) NOT NULL,
    NgayLap DATETIME2 DEFAULT SYSDATETIME(),
    TongTien DECIMAL(18,2) NOT NULL DEFAULT 0,
    GiamGia DECIMAL(18,2) NOT NULL DEFAULT 0,
    ThanhTien DECIMAL(18,2) NOT NULL DEFAULT 0,
    PhuongThucThanhToan NVARCHAR(30),
    TrangThai NVARCHAR(30) NOT NULL DEFAULT N'ChuaThanhToan',
    NgayThanhToan DATETIME2,                -- BR10: doanh thu theo ngay nay
    MaTKThu VARCHAR(10),
    MaTKDuyetGiam VARCHAR(10),              -- nguoi duyet giam gia
    LyDoGiamGia NVARCHAR(255),
    NgayHoanTien DATETIME2,
    LyDoHoanTien NVARCHAR(255),
    NgayXoa DATETIME2,
    PhienBan ROWVERSION,                    -- chong ghi de dong thoi
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaPK, MaBN) REFERENCES PhieuKham(MaPK, MaBN),
    FOREIGN KEY (MaTKThu) REFERENCES TaiKhoan(MaTK),
    FOREIGN KEY (MaTKDuyetGiam) REFERENCES TaiKhoan(MaTK),
    CHECK (TongTien >= 0),
    CHECK (GiamGia >= 0 AND GiamGia <= TongTien),
    CHECK (ThanhTien = TongTien - GiamGia),
    CHECK (PhuongThucThanhToan IS NULL OR PhuongThucThanhToan IN
        (N'TienMat', N'ChuyenKhoan', N'The', N'ViDienTu')),
    CHECK (TrangThai IN (
        N'ChuaThanhToan', N'DaThanhToan',
        N'DaHoanTien'
    )),
    CHECK (TrangThai = N'ChuaThanhToan' OR
           (NgayThanhToan IS NOT NULL
            AND PhuongThucThanhToan IS NOT NULL)),
    CHECK (GiamGia = 0 OR
           (MaTKDuyetGiam IS NOT NULL AND LyDoGiamGia IS NOT NULL)),
    CHECK (TrangThai <> N'DaHoanTien' OR
           (NgayHoanTien IS NOT NULL AND LyDoHoanTien IS NOT NULL))
);
GO

-- Moi hoa don gan dung 1 lan kham (bo qua hoa don da xoa mem)
CREATE UNIQUE INDEX UX_HoaDon_MaPK ON HoaDon(MaPK) WHERE NgayXoa IS NULL;
CREATE INDEX IX_HoaDon_NgayThanhToan ON HoaDon(NgayThanhToan)
    INCLUDE (MaPK, ThanhTien)
    WHERE TrangThai = N'DaThanhToan' AND NgayXoa IS NULL;
GO

-- 24b. GIAO DICH THANH TOAN ONLINE (Payment Gateway / webhook)
-- UNIQUE (Cong, MaThamChieuCong) => webhook gui lai khong ghi trung (idempotent).
CREATE TABLE GiaoDichThanhToan (
    MaGDTT VARCHAR(10) PRIMARY KEY,
    MaHD VARCHAR(10) NOT NULL,
    Cong VARCHAR(20) NOT NULL,              -- VNPAY, MOMO, ZALOPAY...
    MaThamChieuCong VARCHAR(100) NOT NULL,  -- ma giao dich phia cong thanh toan
    LoaiGD VARCHAR(10) NOT NULL DEFAULT 'ThanhToan',
    SoTien DECIMAL(18,2) NOT NULL,
    TrangThai VARCHAR(15) NOT NULL DEFAULT 'KhoiTao',
    Payload NVARCHAR(MAX),                  -- JSON goc cong tra ve / webhook
    NgayTao DATETIME2 NOT NULL DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    FOREIGN KEY (MaHD) REFERENCES HoaDon(MaHD),
    UNIQUE (Cong, MaThamChieuCong),
    CHECK (LoaiGD IN ('ThanhToan', 'HoanTien')),
    CHECK (SoTien > 0),
    CHECK (TrangThai IN ('KhoiTao', 'ThanhCong', 'ThatBai', 'HetHan')),
    CHECK (Payload IS NULL OR ISJSON(Payload) = 1)
);
GO

CREATE INDEX IX_GDTT_HoaDon ON GiaoDichThanhToan(MaHD);
GO

-- 25. CHI TIET HOA DON
CREATE TABLE ChiTietHoaDon (
    MaCTHD VARCHAR(10) PRIMARY KEY,
    MaHD VARCHAR(10) NOT NULL,
    TenHang NVARCHAR(150) NOT NULL,
    LoaiHang NVARCHAR(30) NOT NULL,
    MaThuoc VARCHAR(10),
    MaDV VARCHAR(10),
    SoLuong INT NOT NULL DEFAULT 1,
    DonGia DECIMAL(18,2) NOT NULL,
    ThanhTien DECIMAL(18,2) NOT NULL,
    FOREIGN KEY (MaHD) REFERENCES HoaDon(MaHD),
    FOREIGN KEY (MaThuoc) REFERENCES Thuoc(MaThuoc),
    FOREIGN KEY (MaDV) REFERENCES DichVu(MaDV),
    CHECK (LoaiHang IN (N'TienKham', N'Thuoc', N'DichVu')),
    CHECK ((LoaiHang = N'TienKham' AND MaThuoc IS NULL AND MaDV IS NULL)
        OR (LoaiHang = N'Thuoc'    AND MaThuoc IS NOT NULL AND MaDV IS NULL)
        OR (LoaiHang = N'DichVu'   AND MaDV IS NOT NULL AND MaThuoc IS NULL)),
    CHECK (SoLuong > 0),
    CHECK (DonGia >= 0),
    CHECK (ThanhTien = SoLuong * DonGia)
);
GO

-- 26. THONG BAO (Email / SMS / trong ung dung)
-- Benh nhan chua co tai khoan van nhan duoc qua MaBN + NguoiNhan.
-- ThoiGianHenGui = gio len lich gui; ThoiGianDaGui = gio gui thanh cong that su.
CREATE TABLE ThongBao (
    MaTB VARCHAR(10) PRIMARY KEY,
    MaTK VARCHAR(10),
    MaBN VARCHAR(10),
    MaLH VARCHAR(10),
    Kenh VARCHAR(10) NOT NULL DEFAULT 'TrongApp',
    NguoiNhan VARCHAR(100),                 -- email hoac so dien thoai nhan
    TieuDe NVARCHAR(150) NOT NULL,
    NoiDung NVARCHAR(500) NOT NULL,
    LoaiThongBao VARCHAR(30),
    ThoiGianHenGui DATETIME2,               -- NULL = gui ngay
    ThoiGianDaGui DATETIME2,
    TrangThai VARCHAR(30) NOT NULL DEFAULT 'Pending',
    SoLanThu INT NOT NULL DEFAULT 0,
    LoiGui NVARCHAR(500),                   -- thong diep loi lan gui gan nhat
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK),
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaLH) REFERENCES LichHen(MaLH),
    CHECK (MaTK IS NOT NULL OR MaBN IS NOT NULL),
    CHECK (Kenh IN ('Email','SMS','TrongApp')),
    CHECK (Kenh = 'TrongApp' OR NguoiNhan IS NOT NULL),
    CHECK (LoaiThongBao IS NULL OR LoaiThongBao IN
        ('NhacLich','XacNhanLich','HuyLich','DonThuoc','HoaDon','HeThong')),
    CHECK (TrangThai IN ('Pending','Sent','Failed')),
    CHECK (SoLanThu >= 0),
    CHECK (TrangThai <> 'Sent' OR ThoiGianDaGui IS NOT NULL),
    CHECK (TrangThai <> 'Failed' OR LoiGui IS NOT NULL)
);
GO

CREATE INDEX IX_ThongBao_ChoGui ON ThongBao(ThoiGianHenGui)
    WHERE TrangThai = 'Pending';
CREATE INDEX IX_ThongBao_Loi ON ThongBao(NgayTao)
    INCLUDE (SoLanThu, LoiGui)
    WHERE TrangThai = 'Failed';
GO

-- 26b. CAU HINH HE THONG (admin chinh tham so; thong tin phong kham cho template don thuoc)
CREATE TABLE CauHinhHeThong (
    Khoa VARCHAR(50) PRIMARY KEY,
    GiaTri NVARCHAR(500) NOT NULL,
    KieuDuLieu VARCHAR(10) NOT NULL DEFAULT 'String',
    MoTa NVARCHAR(255),
    NgayCapNhat DATETIME2 DEFAULT SYSDATETIME(),
    MaTKCapNhat VARCHAR(10),
    FOREIGN KEY (MaTKCapNhat) REFERENCES TaiKhoan(MaTK),
    CHECK (KieuDuLieu IN ('String','Int','Decimal','Bool','Time'))
);
GO

-- 27. NHAT KY HE THONG
CREATE TABLE NhatKyHeThong (
    MaNK VARCHAR(10) PRIMARY KEY,
    MaTK VARCHAR(10),
    HanhDong VARCHAR(50) NOT NULL,
    TenBang VARCHAR(100),
    MaBanGhi VARCHAR(20),
    DuLieuCu NVARCHAR(MAX),
    DuLieuMoi NVARCHAR(MAX),
    DiaChiIP VARCHAR(50),
    ThongTinThietBi NVARCHAR(255),          -- user-agent: trinh duyet / thiet bi
    ThoiGian DATETIME2 DEFAULT SYSDATETIME(),
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK)
);
GO

CREATE INDEX IX_NhatKy_ThoiGian ON NhatKyHeThong(ThoiGian);
GO

/* =====================================================================
   DU LIEU NEN: 5 VAI TRO (bat buoc vi TaiKhoan.MaVaiTro la khoa ngoai)
   ===================================================================== */
INSERT INTO VaiTro (MaVaiTro, TenVaiTro, MoTa) VALUES
('ADMIN',    N'Quản trị viên', N'Quản trị hệ thống, phân quyền'),
('LETAN',    N'Lễ tân',        N'Tiếp nhận, đặt lịch, thu phí'),
('BACSI',    N'Bác sĩ',        N'Khám bệnh, kê đơn, chỉ định cận lâm sàng'),
('DUOCSI',   N'Dược sĩ',       N'Quản lý kho thuốc, cấp phát thuốc'),
('BENHNHAN', N'Bệnh nhân',     N'Đặt lịch, xem hồ sơ của mình');
GO

/* =====================================================================
   NHOM 6: VIEW - FUNCTION - TRIGGER - STORED PROCEDURE
   Quy uoc loi trong trigger: ROLLBACK roi THROW (lap trinh vien nen goi
   trong TRY/CATCH). Ma loi 51001..51099.
   ===================================================================== */

-- 28. TON KHO TONG HOP (thay cho cot Thuoc.SoLuongTon)
--   TongTon   = tong moi lo
--   TonKhaDung = chi lo con han, dang kich hoat
CREATE VIEW vw_TonKhoThuoc
AS
SELECT x.MaThuoc, x.TenThuoc, x.DinhMucTonToiThieu, x.TongTon, x.TonKhaDung,
       CASE WHEN x.TonKhaDung < x.DinhMucTonToiThieu THEN 1 ELSE 0 END AS DuoiDinhMuc
FROM (
    SELECT t.MaThuoc, t.TenThuoc, t.DinhMucTonToiThieu,
           ISNULL(SUM(l.SoLuongTon), 0) AS TongTon,
           ISNULL(SUM(CASE WHEN l.TrangThai = 1
                            AND l.HanSuDung >= CAST(SYSDATETIME() AS DATE)
                           THEN l.SoLuongTon END), 0) AS TonKhaDung
    FROM Thuoc t
    LEFT JOIN LoThuoc l ON l.MaThuoc = t.MaThuoc
    WHERE t.NgayXoa IS NULL
    GROUP BY t.MaThuoc, t.TenThuoc, t.DinhMucTonToiThieu
) x;
GO

-- 29. CANH BAO DI UNG KHI KE DON: tra ve cac dong thuoc trong don trung di ung cua BN
CREATE FUNCTION fn_CanhBaoDiUng (@MaDT VARCHAR(10))
RETURNS TABLE
AS
RETURN
(
    SELECT ct.MaCTDT, ct.MaThuoc, t.TenThuoc, du.MaDU, du.TacNhan, du.MucDo
    FROM DonThuoc dt
    JOIN PhieuKham pk       ON pk.MaPK = dt.MaPK
    JOIN ChiTietDonThuoc ct ON ct.MaDT = dt.MaDT
    JOIN Thuoc t            ON t.MaThuoc = ct.MaThuoc
    JOIN DiUng du           ON du.MaBN = pk.MaBN
                           AND du.NgayXoa IS NULL
                           AND (du.MaThuoc = ct.MaThuoc
                                OR (du.HoatChat IS NOT NULL
                                    AND t.HoatChat LIKE N'%' + du.HoatChat + N'%'))
    WHERE dt.MaDT = @MaDT
);
GO

-- 30. TRIGGER LICH HEN: BR02 (chong slot, trong gio lam viec, ngay nghi) + BR03 (chuyen trang thai)
-- Gia dinh may trang thai hop le (sua trong bang VALUES neu nghiep vu khac):
--   ChoXacNhan -> DaXacNhan | DaHuy
--   DaXacNhan  -> DaTiepNhan | DaHuy | KhongDen
--   DaTiepNhan -> DangKham | DaHuy | KhongDen
--   DangKham   -> HoanThanh
-- Slot phai nam tron trong 1 ca LichLamViec, bat dau dung boi so ThoiLuongSlotPhut,
-- do dai dung bang ThoiLuongSlotPhut.
CREATE TRIGGER trg_LichHen_KiemTra ON LichHen
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- BR03: chuyen trang thai
    IF EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF UPDATE(TrangThai)
           AND EXISTS (
                SELECT 1
                FROM inserted i
                JOIN deleted d ON d.MaLH = i.MaLH
                WHERE i.TrangThai <> d.TrangThai
                  AND NOT EXISTS (
                        SELECT 1
                        FROM (VALUES
                            (N'ChoXacNhan', N'DaXacNhan'), (N'ChoXacNhan', N'DaHuy'),
                            (N'DaXacNhan',  N'DaTiepNhan'), (N'DaXacNhan', N'DaHuy'), (N'DaXacNhan', N'KhongDen'),
                            (N'DaTiepNhan', N'DangKham'),   (N'DaTiepNhan', N'DaHuy'), (N'DaTiepNhan', N'KhongDen'),
                            (N'DangKham',   N'HoanThanh')
                        ) v(Tu, Den)
                        WHERE v.Tu = d.TrangThai AND v.Den = i.TrangThai))
        BEGIN
            IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
            THROW 51003, N'BR03: Chuyen trang thai lich hen khong hop le.', 1;
        END;
    END;

    -- Chi kiem tra lich/slot khi them moi hoac doi bac si / ngay / gio / dua lich ve trang thai con hieu luc
    DECLARE @c TABLE (MaLH VARCHAR(10) PRIMARY KEY, MaBS VARCHAR(10), NgayHen DATE,
                      GioBatDau TIME, GioKetThuc TIME);
    INSERT INTO @c (MaLH, MaBS, NgayHen, GioBatDau, GioKetThuc)
    SELECT i.MaLH, i.MaBS, i.NgayHen, i.GioBatDau, i.GioKetThuc
    FROM inserted i
    LEFT JOIN deleted d ON d.MaLH = i.MaLH
    WHERE i.TrangThai NOT IN (N'DaHuy', N'KhongDen')
      AND (d.MaLH IS NULL
           OR d.MaBS <> i.MaBS OR d.NgayHen <> i.NgayHen
           OR d.GioBatDau <> i.GioBatDau OR d.GioKetThuc <> i.GioKetThuc
           OR d.TrangThai IN (N'DaHuy', N'KhongDen'));

    IF NOT EXISTS (SELECT 1 FROM @c) RETURN;

    -- BR02a: khong chong gio voi lich hen khac cua cung bac si
    IF EXISTS (
        SELECT 1
        FROM @c a
        JOIN LichHen b ON b.MaBS = a.MaBS AND b.NgayHen = a.NgayHen AND b.MaLH <> a.MaLH
        WHERE b.TrangThai NOT IN (N'DaHuy', N'KhongDen')
          AND a.GioBatDau < b.GioKetThuc AND b.GioBatDau < a.GioKetThuc)
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51001, N'BR02: Bac si da co lich hen trung/chong gio.', 1;
    END;

    -- BR02b: gio hen phai nam trong LichLamViec (ThuTrongTuan: 2=Thu hai ... 7=Thu bay, 8=Chu nhat)
    IF EXISTS (
        SELECT 1
        FROM @c a
        WHERE NOT EXISTS (
            SELECT 1
            FROM LichLamViec l
            WHERE l.MaBS = a.MaBS
              AND l.TrangThai = 1
              AND l.ThuTrongTuan = (DATEDIFF(DAY, '19000101', a.NgayHen) % 7) + 2   -- 01/01/1900 la Thu hai
              AND a.NgayHen >= l.HieuLucTu
              AND (l.HieuLucDen IS NULL OR a.NgayHen <= l.HieuLucDen)
              AND a.GioBatDau >= l.GioBatDau
              AND a.GioKetThuc <= l.GioKetThuc
              AND DATEDIFF(MINUTE, l.GioBatDau, a.GioBatDau) % l.ThoiLuongSlotPhut = 0
              AND DATEDIFF(MINUTE, a.GioBatDau, a.GioKetThuc) = l.ThoiLuongSlotPhut))
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51002, N'BR02: Gio hen nam ngoai lich lam viec / khong dung slot cua bac si.', 1;
    END;

    -- Ngay nghi (rieng bac si hoac toan phong kham)
    IF EXISTS (
        SELECT 1
        FROM @c a
        JOIN LichNghi n
          ON (n.MaBS = a.MaBS OR n.MaBS IS NULL)
         AND a.NgayHen BETWEEN n.NgayBatDau AND n.NgayKetThuc
         AND (n.GioBatDau IS NULL
              OR (a.GioBatDau < n.GioKetThuc AND n.GioBatDau < a.GioKetThuc)))
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51004, N'Bac si nghi (hoac phong kham nghi le) vao thoi diem nay.', 1;
    END;
END;
GO

-- 31. TRIGGER DON THUOC: BR11 (khoa don da xac nhan) + BR05 (du thong tin moi duoc xac nhan)
-- "Du thong tin" = co it nhat 1 dong thuoc va moi dong co LieuDung, TanSuat, DuongDung, ThoiGianDung.
-- Don da xac nhan chi duoc: DaXacNhan -> DaCapThuoc | Huy. Cam moi sua doi khac.
-- Canh bao di ung khong chan o day (bac si co the van ke): goi fn_CanhBaoDiUng o tang ung dung.
CREATE TRIGGER trg_DonThuoc_KiemTra ON DonThuoc
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM deleted d
        JOIN inserted i ON i.MaDT = d.MaDT
        WHERE d.TrangThai IN (N'DaXacNhan', N'DaCapThuoc')
          AND NOT (d.TrangThai = N'DaXacNhan'
                   AND i.TrangThai IN (N'DaCapThuoc', N'Huy')
                   AND i.MaPK = d.MaPK AND i.MaBS = d.MaBS
                   AND i.NgayXoa IS NULL))
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51030, N'BR11: Don thuoc da xac nhan, khong duoc sua/xoa.', 1;
    END;

    IF EXISTS (
        SELECT 1
        FROM inserted i
        JOIN deleted d ON d.MaDT = i.MaDT
        WHERE d.TrangThai = N'Nhap'
          AND i.TrangThai IN (N'DaXacNhan', N'DaCapThuoc')
          AND (NOT EXISTS (SELECT 1 FROM ChiTietDonThuoc c WHERE c.MaDT = i.MaDT)
               OR EXISTS (SELECT 1 FROM ChiTietDonThuoc c
                          WHERE c.MaDT = i.MaDT
                            AND (c.LieuDung IS NULL OR c.TanSuat IS NULL
                                 OR c.DuongDung IS NULL OR c.ThoiGianDung IS NULL))))
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51031, N'BR05: Don thuoc thieu thong tin (lieu dung, tan suat, duong dung, thoi gian dung) nen khong the xac nhan.', 1;
    END;
END;
GO

-- 32. TRIGGER CHI TIET DON THUOC: khong them/sua/xoa dong khi don khong con o trang thai Nhap
-- (ngoai le: cap nhat rieng SoLuongThucCap khi cap phat)
CREATE TRIGGER trg_CTDT_Khoa ON ChiTietDonThuoc
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
    BEGIN
        IF NOT (UPDATE(MaDT) OR UPDATE(MaThuoc) OR UPDATE(SoLuong) OR UPDATE(LieuDung)
                OR UPDATE(TanSuat) OR UPDATE(DuongDung) OR UPDATE(ThoiGianDung) OR UPDATE(HuongDan))
            RETURN;     -- chi doi SoLuongThucCap
    END;

    IF EXISTS (
        SELECT 1
        FROM (SELECT MaDT FROM inserted UNION SELECT MaDT FROM deleted) x
        JOIN DonThuoc dt ON dt.MaDT = x.MaDT
        WHERE dt.TrangThai <> N'Nhap')
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51032, N'BR11: Khong sua chi tiet cua don thuoc da xac nhan.', 1;
    END;
END;
GO

-- 33. TRIGGER PHIEU KHAM: khoa khi lich hen da HoanThanh (BR11)
CREATE TRIGGER trg_PhieuKham_Khoa ON PhieuKham
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM deleted d
               JOIN LichHen l ON l.MaLH = d.MaLH
               WHERE l.TrangThai = N'HoanThanh')
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51020, N'BR11: Phieu kham da hoan thanh, khong duoc sua.', 1;
    END;
END;
GO

-- 34. TRIGGER KHO: chan xuat lo het han / lo da khoa (BR07) va khoa so cai giao dich kho
CREATE TRIGGER trg_GiaoDichKho_Xuat ON GiaoDichKho
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1
               FROM inserted i
               JOIN LoThuoc l ON l.MaLo = i.MaLo
               WHERE i.LoaiGD = 'Xuat'
                 AND (l.HanSuDung < CAST(SYSDATETIME() AS DATE) OR l.TrangThai = 0))
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51050, N'BR07: Khong duoc xuat thuoc tu lo het han hoac lo da khoa.', 1;
    END;
END;
GO

CREATE TRIGGER trg_GiaoDichKho_BatBienDoi ON GiaoDichKho
AFTER UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
    THROW 51051, N'So cai kho chi them, khong sua/xoa. Hay tao giao dich DieuChinh.', 1;
END;
GO

-- 35. KHONG XOA VAT LY HO SO Y TE (BR11): dung cot NgayXoa
CREATE TRIGGER trg_HoSoBenhAn_ChanXoa ON HoSoBenhAn
INSTEAD OF DELETE
AS
BEGIN
    THROW 51090, N'BR11: Khong xoa vat ly HoSoBenhAn. Hay cap nhat cot NgayXoa (xoa mem).', 1;
END;
GO

CREATE TRIGGER trg_PhieuKham_ChanXoa ON PhieuKham
INSTEAD OF DELETE
AS
BEGIN
    THROW 51090, N'BR11: Khong xoa vat ly PhieuKham. Hay cap nhat cot NgayXoa (xoa mem).', 1;
END;
GO

CREATE TRIGGER trg_PhieuChiDinh_ChanXoa ON PhieuChiDinh
INSTEAD OF DELETE
AS
BEGIN
    THROW 51090, N'BR11: Khong xoa vat ly PhieuChiDinh. Hay cap nhat cot NgayXoa (xoa mem).', 1;
END;
GO

CREATE TRIGGER trg_KetQuaCanLamSang_ChanXoa ON KetQuaCanLamSang
INSTEAD OF DELETE
AS
BEGIN
    THROW 51090, N'BR11: Khong xoa vat ly KetQuaCanLamSang. Hay cap nhat cot NgayXoa (xoa mem).', 1;
END;
GO

CREATE TRIGGER trg_FileDinhKem_ChanXoa ON FileDinhKem
INSTEAD OF DELETE
AS
BEGIN
    THROW 51090, N'BR11: Khong xoa vat ly FileDinhKem. Hay cap nhat cot NgayXoa (xoa mem).', 1;
END;
GO

CREATE TRIGGER trg_DonThuoc_ChanXoa ON DonThuoc
INSTEAD OF DELETE
AS
BEGIN
    THROW 51090, N'BR11: Khong xoa vat ly DonThuoc. Hay cap nhat cot NgayXoa (xoa mem).', 1;
END;
GO


-- 36. CAP PHAT DON THUOC (BR06-08): tru kho FEFO trong 1 transaction
-- Moi lo: UPDATE ... WHERE SoLuongTon >= @Lay roi kiem tra @@ROWCOUNT, sau do ghi GiaoDichKho.
-- Het ton (lo con han) o bat ky dong nao => ROLLBACK toan bo, khong cap phat tung phan.
CREATE PROCEDURE sp_CapPhatDonThuoc
    @MaDT VARCHAR(10),
    @MaTK VARCHAR(10)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @TrangThai NVARCHAR(30);
    DECLARE @MaCTDT VARCHAR(10), @MaThuoc VARCHAR(10), @Can INT;
    DECLARE @MaLo VARCHAR(10), @Ton INT, @Lay INT, @DonGia DECIMAL(18,2);
    DECLARE @Msg NVARCHAR(200);

    BEGIN TRY
        BEGIN TRANSACTION;

        SELECT @TrangThai = TrangThai
        FROM DonThuoc WITH (UPDLOCK, HOLDLOCK)
        WHERE MaDT = @MaDT AND NgayXoa IS NULL;

        IF @TrangThai IS NULL
            THROW 51040, N'Don thuoc khong ton tai.', 1;
        IF @TrangThai <> N'DaXacNhan'
            THROW 51041, N'Chi cap phat don thuoc o trang thai DaXacNhan.', 1;

        DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
            SELECT MaCTDT, MaThuoc, SoLuong
            FROM ChiTietDonThuoc
            WHERE MaDT = @MaDT
            ORDER BY MaCTDT;

        OPEN cur;
        FETCH NEXT FROM cur INTO @MaCTDT, @MaThuoc, @Can;
        WHILE @@FETCH_STATUS = 0
        BEGIN
            WHILE @Can > 0
            BEGIN
                SET @MaLo = NULL;

                SELECT TOP (1) @MaLo = MaLo, @Ton = SoLuongTon, @DonGia = GiaNhap
                FROM LoThuoc WITH (UPDLOCK, ROWLOCK)
                WHERE MaThuoc = @MaThuoc
                  AND TrangThai = 1
                  AND SoLuongTon > 0
                  AND HanSuDung >= CAST(SYSDATETIME() AS DATE)
                ORDER BY HanSuDung, MaLo;           -- FEFO

                IF @MaLo IS NULL
                BEGIN
                    SET @Msg = N'Khong du ton kho (lo con han) cho thuoc ' + @MaThuoc + N'.';
                    THROW 51042, @Msg, 1;
                END;

                SET @Lay = CASE WHEN @Ton < @Can THEN @Ton ELSE @Can END;

                UPDATE LoThuoc
                SET SoLuongTon = SoLuongTon - @Lay
                WHERE MaLo = @MaLo AND SoLuongTon >= @Lay;

                IF @@ROWCOUNT = 0
                    THROW 51043, N'Ton kho vua thay doi, vui long thu lai.', 1;

                INSERT INTO GiaoDichKho (MaLo, LoaiGD, SoLuongThayDoi, DonGia, LyDo, MaCTDT, MaTK)
                VALUES (@MaLo, 'Xuat', -@Lay, @DonGia,
                        N'Cap phat theo don thuoc ' + @MaDT, @MaCTDT, @MaTK);

                SET @Can = @Can - @Lay;
            END;

            UPDATE ChiTietDonThuoc SET SoLuongThucCap = SoLuong WHERE MaCTDT = @MaCTDT;

            FETCH NEXT FROM cur INTO @MaCTDT, @MaThuoc, @Can;
        END;
        CLOSE cur;
        DEALLOCATE cur;

        UPDATE DonThuoc
        SET TrangThai = N'DaCapThuoc', MaTKCapPhat = @MaTK, NgayCapPhat = SYSDATETIME()
        WHERE MaDT = @MaDT;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;
GO

/* =====================================================================
   DU LIEU NEN (bat buoc de he thong chay): RBAC, admin, chuyen khoa, cau hinh
   ===================================================================== */

-- Quyen = man hinh x hanh dong
INSERT INTO Quyen (MaQuyen, ManHinh, HanhDong)
SELECT 'Q' + RIGHT('000' + CAST(ROW_NUMBER() OVER (ORDER BY v.ManHinh, s.value) AS VARCHAR(3)), 3),
       v.ManHinh, s.value
FROM (VALUES
    ('TaiKhoan',    'Xem,Them,Sua,Xoa'),
    ('PhanQuyen',   'Xem,Sua'),
    ('ChuyenKhoa',  'Xem,Them,Sua,Xoa'),
    ('BenhNhan',    'Xem,Them,Sua,Xoa,Xuat'),
    ('BacSi',       'Xem,Them,Sua,Xoa'),
    ('LichLamViec', 'Xem,Them,Sua,Xoa'),
    ('LichHen',     'Xem,Them,Sua,Xoa,Xuat'),
    ('HoSoBenhAn',  'Xem,Them,Sua'),
    ('PhieuKham',   'Xem,Them,Sua,Xuat'),
    ('ChiDinh',     'Xem,Them,Sua'),
    ('KetQuaCLS',   'Xem,Them,Sua'),
    ('DonThuoc',    'Xem,Them,Sua,Duyet,Xuat'),
    ('Thuoc',       'Xem,Them,Sua,Xoa'),
    ('KhoThuoc',    'Xem,Them,Sua,Xuat'),
    ('HoaDon',      'Xem,Them,Sua,Duyet,Xuat'),
    ('ThongBao',    'Xem,Them'),
    ('BaoCao',      'Xem,Xuat'),
    ('NhatKy',      'Xem,Xuat'),
    ('CauHinh',     'Xem,Sua')
) v(ManHinh, HanhDong)
CROSS APPLY STRING_SPLIT(v.HanhDong, ',') s;
GO

-- ADMIN: tat ca
INSERT INTO VaiTroQuyen (MaVaiTro, MaQuyen)
SELECT 'ADMIN', MaQuyen FROM Quyen;

-- Cac vai tro con lai (Duyet giam gia hoa don chi ADMIN co)
INSERT INTO VaiTroQuyen (MaVaiTro, MaQuyen)
SELECT DISTINCT v.VaiTro, q.MaQuyen
FROM (VALUES
    ('LETAN',    'BenhNhan',    'Xem,Them,Sua,Xuat'),
    ('LETAN',    'BacSi',       'Xem'),
    ('LETAN',    'ChuyenKhoa',  'Xem'),
    ('LETAN',    'LichLamViec', 'Xem'),
    ('LETAN',    'LichHen',     'Xem,Them,Sua,Xuat'),
    ('LETAN',    'HoaDon',      'Xem,Them,Sua,Xuat'),
    ('LETAN',    'ThongBao',    'Xem,Them'),
    ('LETAN',    'BaoCao',      'Xem'),

    ('BACSI',    'BenhNhan',    'Xem'),
    ('BACSI',    'ChuyenKhoa',  'Xem'),
    ('BACSI',    'LichLamViec', 'Xem'),
    ('BACSI',    'LichHen',     'Xem,Sua'),
    ('BACSI',    'HoSoBenhAn',  'Xem,Them,Sua'),
    ('BACSI',    'PhieuKham',   'Xem,Them,Sua,Xuat'),
    ('BACSI',    'ChiDinh',     'Xem,Them,Sua'),
    ('BACSI',    'KetQuaCLS',   'Xem'),
    ('BACSI',    'DonThuoc',    'Xem,Them,Sua,Duyet,Xuat'),
    ('BACSI',    'Thuoc',       'Xem'),
    ('BACSI',    'ThongBao',    'Xem'),

    ('DUOCSI',   'Thuoc',       'Xem,Them,Sua'),
    ('DUOCSI',   'KhoThuoc',    'Xem,Them,Sua,Xuat'),
    ('DUOCSI',   'DonThuoc',    'Xem,Xuat'),
    ('DUOCSI',   'BaoCao',      'Xem'),

    ('BENHNHAN', 'LichHen',     'Xem,Them,Sua'),
    ('BENHNHAN', 'HoSoBenhAn',  'Xem'),
    ('BENHNHAN', 'PhieuKham',   'Xem'),
    ('BENHNHAN', 'DonThuoc',    'Xem'),
    ('BENHNHAN', 'KetQuaCLS',   'Xem'),
    ('BENHNHAN', 'HoaDon',      'Xem'),
    ('BENHNHAN', 'ThongBao',    'Xem')
) v(VaiTro, ManHinh, HanhDong)
CROSS APPLY STRING_SPLIT(v.HanhDong, ',') s
JOIN Quyen q ON q.ManHinh = v.ManHinh AND q.HanhDong = s.value;
GO

-- Tai khoan admin. !!! THAY MatKhauHash bang hash that theo thuat toan cua ung dung truoc khi dung !!!
INSERT INTO TaiKhoan (MaTK, TenDangNhap, MatKhauHash, Email, MaVaiTro)
VALUES ('TK00000001', 'admin', 'CHANGE_ME_HASH', 'admin@phongkham.local', 'ADMIN');
GO

INSERT INTO ChuyenKhoa (MaCK, TenCK, MoTa) VALUES
('CK01', N'Nội tổng quát', N'Khám và điều trị các bệnh nội khoa thường gặp'),
('CK02', N'Nhi khoa',      N'Khám và điều trị cho trẻ em'),
('CK03', N'Sản phụ khoa',  N'Chăm sóc sức khỏe phụ nữ, thai sản'),
('CK04', N'Tai mũi họng',  N'Các bệnh lý tai, mũi, họng'),
('CK05', N'Răng hàm mặt',  N'Nha khoa tổng quát'),
('CK06', N'Da liễu',       N'Các bệnh lý về da'),
('CK07', N'Mắt',           N'Khám mắt, tật khúc xạ'),
('CK08', N'Tim mạch',      N'Tầm soát và điều trị bệnh tim mạch');
GO

-- Cau hinh he thong (admin sua qua man hinh CauHinh)
INSERT INTO CauHinhHeThong (Khoa, GiaTri, KieuDuLieu, MoTa, MaTKCapNhat) VALUES
('TenPhongKham',            N'Phòng khám (cập nhật tên)',  'String',  N'In trên đơn thuốc, hóa đơn', 'TK00000001'),
('DiaChiPhongKham',         N'(cập nhật địa chỉ)',         'String',  N'In trên đơn thuốc, hóa đơn', 'TK00000001'),
('SDTPhongKham',            N'(cập nhật số điện thoại)',   'String',  N'In trên đơn thuốc, hóa đơn', 'TK00000001'),
('EmailPhongKham',          N'(cập nhật email)',           'String',  N'Email liên hệ',              'TK00000001'),
('NhacLichLan1TruocGio',    N'24',  'Int',  N'Nhắc lịch lần 1: trước giờ hẹn bao nhiêu giờ', 'TK00000001'),
('NhacLichLan2TruocGio',    N'2',   'Int',  N'Nhắc lịch lần 2: trước giờ hẹn bao nhiêu giờ', 'TK00000001'),
('HanHuyLichTruocGio',      N'2',   'Int',  N'Bệnh nhân chỉ được tự hủy lịch trước giờ hẹn tối thiểu bấy nhiêu giờ', 'TK00000001'),
('SoNgayDatLichToiDa',      N'30',  'Int',  N'Cho đặt lịch trước tối đa bao nhiêu ngày', 'TK00000001'),
('ThoiLuongSlotMacDinhPhut',N'30',  'Int',  N'Thời lượng slot mặc định khi tạo lịch làm việc', 'TK00000001'),
('SoLanGuiLaiThongBaoToiDa',N'3',   'Int',  N'Số lần thử gửi lại thông báo lỗi', 'TK00000001'),
('HanTokenDatLaiMKPhut',    N'30',  'Int',  N'Thời hạn token đặt lại mật khẩu (phút)', 'TK00000001');
GO
