CREATE DATABASE PhongKham;
GO

USE PhongKham;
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
    Email VARCHAR(100) UNIQUE,
    SoDienThoai VARCHAR(15),
    MaVaiTro VARCHAR(10) NOT NULL,
    TrangThai BIT NOT NULL DEFAULT 1,
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaVaiTro) REFERENCES VaiTro(MaVaiTro),
    CHECK (Email IS NULL OR Email LIKE '%_@_%._%'),
    CHECK (SoDienThoai IS NULL OR
        (LEN(SoDienThoai) BETWEEN 9 AND 15
         AND SoDienThoai NOT LIKE '%[^0-9+]%'))
);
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
    MaBN VARCHAR(10) PRIMARY KEY,
    MaTK VARCHAR(10) UNIQUE,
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
GO

-- 9. BAC SI
CREATE TABLE BacSi (
    MaBS VARCHAR(10) PRIMARY KEY,
    MaTK VARCHAR(10) UNIQUE,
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

-- 11. LICH HEN
CREATE TABLE LichHen (
    MaLH VARCHAR(10) PRIMARY KEY,
    MaBN VARCHAR(10) NOT NULL,
    MaBS VARCHAR(10) NOT NULL,
    NgayHen DATE NOT NULL,
    GioBatDau TIME NOT NULL,
    GioKetThuc TIME NOT NULL,
    LyDoKham NVARCHAR(255),
    TrangThai NVARCHAR(30) DEFAULT N'ChoXacNhan',
    LyDoHuy NVARCHAR(255),
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
    CHECK (GioKetThuc > GioBatDau),
    CHECK (TrangThai IN (
        N'ChoXacNhan', N'DaXacNhan', N'DaTiepNhan',
        N'DangKham', N'HoanThanh', N'DaHuy', N'KhongDen'
    )),
    CHECK (TrangThai <> N'DaHuy' OR LyDoHuy IS NOT NULL)
);
GO

-- BR02: mot bac si khong the co 2 lich hieu luc cung ngay, cung gio bat dau
-- (dung khi lich chia theo slot co dinh cua LichLamViec)
CREATE UNIQUE INDEX UX_LichHen_BacSi_Slot
    ON LichHen(MaBS, NgayHen, GioBatDau)
    WHERE TrangThai <> N'DaHuy' AND TrangThai <> N'KhongDen';
CREATE INDEX IX_LichHen_BenhNhan ON LichHen(MaBN, NgayHen);
GO

/* =====================================================================
   NHOM 3: KHAM BENH - CAN LAM SANG
   ===================================================================== */

-- 12. HO SO BENH AN
CREATE TABLE HoSoBenhAn (
    MaHS VARCHAR(10) PRIMARY KEY,
    MaBN VARCHAR(10) NOT NULL UNIQUE,
    NhomMau VARCHAR(5),
    DiUng NVARCHAR(MAX),
    TienSuBenh NVARCHAR(MAX),
    TienSuGiaDinh NVARCHAR(MAX),
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    NgayCapNhat DATETIME2,
    NgayXoa DATETIME2,
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    CHECK (NhomMau IS NULL OR
        NhomMau IN ('A','B','AB','O'))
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
    FOREIGN KEY (MaLH) REFERENCES LichHen(MaLH),
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaBS) REFERENCES BacSi(MaBS),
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
    FOREIGN KEY (MaKQ) REFERENCES KetQuaCanLamSang(MaKQ),
    FOREIGN KEY (MaTKTaiLen) REFERENCES TaiKhoan(MaTK),
    CHECK (KichThuocByte IS NULL OR KichThuocByte > 0)
);
GO

/* =====================================================================
   NHOM 4: THUOC - KHO - DON THUOC
   ===================================================================== */

-- 19. THUOC
-- (HanSuDung chuyen sang LoThuoc. SoLuongTon la tong ton cac lo)
CREATE TABLE Thuoc (
    MaThuoc VARCHAR(10) PRIMARY KEY,
    TenThuoc NVARCHAR(150) NOT NULL,
    HoatChat NVARCHAR(150),
    HamLuong NVARCHAR(50),
    DangBaoChe NVARCHAR(50),
    DonViTinh NVARCHAR(30) NOT NULL,
    NhaSanXuat NVARCHAR(100),
    SoLuongTon INT NOT NULL DEFAULT 0,
    DinhMucTonToiThieu INT NOT NULL DEFAULT 0,
    GiaNhap DECIMAL(18,2) NOT NULL DEFAULT 0,
    GiaBan DECIMAL(18,2) NOT NULL DEFAULT 0,
    TrangThai BIT DEFAULT 1,
    NgayXoa DATETIME2,
    CHECK (SoLuongTon >= 0),
    CHECK (DinhMucTonToiThieu >= 0),
    CHECK (GiaNhap >= 0),
    CHECK (GiaBan >= 0)
);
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
    TrangThai NVARCHAR(30) DEFAULT N'Nhap',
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
    CHECK (SoLuong > 0),
    CHECK (SoLuongThucCap IS NULL OR
           (SoLuongThucCap >= 0 AND SoLuongThucCap <= SoLuong))
);
GO

-- 23. GIAO DICH KHO (nhap / xuat / dieu chinh) - BR06..BR08
-- SoLuongThayDoi co dau: nhap > 0, xuat < 0, dieu chinh khac 0
CREATE TABLE GiaoDichKho (
    MaGD VARCHAR(10) PRIMARY KEY,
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
CREATE TABLE HoaDon (
    MaHD VARCHAR(10) PRIMARY KEY,
    MaBN VARCHAR(10) NOT NULL,
    MaPK VARCHAR(10) NOT NULL,
    NgayLap DATETIME2 DEFAULT SYSDATETIME(),
    TongTien DECIMAL(18,2) NOT NULL DEFAULT 0,
    GiamGia DECIMAL(18,2) NOT NULL DEFAULT 0,
    ThanhTien DECIMAL(18,2) NOT NULL DEFAULT 0,
    PhuongThucThanhToan NVARCHAR(30),
    TrangThai NVARCHAR(30) DEFAULT N'ChuaThanhToan',
    NgayThanhToan DATETIME2,                -- BR10: doanh thu theo ngay nay
    MaTKThu VARCHAR(10),
    NgayXoa DATETIME2,
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaPK) REFERENCES PhieuKham(MaPK),
    FOREIGN KEY (MaTKThu) REFERENCES TaiKhoan(MaTK),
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
            AND PhuongThucThanhToan IS NOT NULL))
);
GO

CREATE INDEX IX_HoaDon_NgayThanhToan ON HoaDon(NgayThanhToan)
    INCLUDE (MaPK, ThanhTien)
    WHERE TrangThai = N'DaThanhToan' AND NgayXoa IS NULL;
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
-- Benh nhan chua co tai khoan van nhan duoc qua MaBN + NguoiNhan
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
    ThoiGianGui DATETIME2,
    TrangThai VARCHAR(30) DEFAULT 'Pending',
    NgayTao DATETIME2 DEFAULT SYSDATETIME(),
    FOREIGN KEY (MaTK) REFERENCES TaiKhoan(MaTK),
    FOREIGN KEY (MaBN) REFERENCES BenhNhan(MaBN),
    FOREIGN KEY (MaLH) REFERENCES LichHen(MaLH),
    CHECK (MaTK IS NOT NULL OR MaBN IS NOT NULL),
    CHECK (Kenh IN ('Email','SMS','TrongApp')),
    CHECK (Kenh = 'TrongApp' OR NguoiNhan IS NOT NULL),
    CHECK (LoaiThongBao IS NULL OR LoaiThongBao IN
        ('NhacLich','XacNhanLich','HuyLich','DonThuoc','HoaDon','HeThong')),
    CHECK (TrangThai IN ('Pending','Sent','Failed'))
);
GO

CREATE INDEX IX_ThongBao_ChoGui ON ThongBao(ThoiGianGui)
    WHERE TrangThai = 'Pending';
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
