IF DB_ID(N'PhongKham') IS NULL
    CREATE DATABASE PhongKham COLLATE Vietnamese_CI_AS;
GO
USE PhongKham;
GO

/* 1. NGƯỜI DÙNG - thông tin cá nhân của một người (nhân viên hoặc bệnh nhân có tài khoản) */
CREATE TABLE NguoiDung (
    MaNguoiDung   VARCHAR(20)   NOT NULL PRIMARY KEY,
    HoTen         NVARCHAR(100) NOT NULL,
    Email         NVARCHAR(150) NOT NULL,
    SoDienThoai   NVARCHAR(20)  NULL,
    NgayTao       DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    DaXoa         BIT           NOT NULL DEFAULT 0,
    CONSTRAINT CK_NguoiDung_Email CHECK (Email LIKE N'_%@_%._%')
);
CREATE UNIQUE INDEX UX_NguoiDung_Email ON NguoiDung(Email) WHERE DaXoa = 0;

/* 2. TÀI KHOẢN - đăng nhập, vai trò, khóa tài khoản, token (chỉ lưu băm); mỗi người dùng tối đa một tài khoản.
      Đăng nhập bằng NguoiDung.Email. */
CREATE TABLE TaiKhoan (
    MaTaiKhoan          VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaNguoiDung         VARCHAR(20)   NOT NULL UNIQUE REFERENCES NguoiDung(MaNguoiDung),
    VaiTro              NVARCHAR(20)  NOT NULL
        CHECK (VaiTro IN (N'Quản trị', N'Lễ tân', N'Bác sĩ', N'Dược sĩ', N'Bệnh nhân')),
    MatKhauBam          NVARCHAR(255) NOT NULL,
    DangHoatDong        BIT           NOT NULL DEFAULT 1,
    SoLanDangNhapSai    INT           NOT NULL DEFAULT 0 CHECK (SoLanDangNhapSai >= 0),
    KhoaDenLuc          DATETIME2     NULL,
    TokenLamMoiBam      NVARCHAR(128) NULL,
    TokenLamMoiHetHan   DATETIME2     NULL,
    TokenDatLaiBam      NVARCHAR(128) NULL,
    TokenDatLaiHetHan   DATETIME2     NULL,
    NgayTao             DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);

/* 3. CHUYÊN KHOA - danh mục do Quản trị quản lý; phí khám mặc định theo chuyên khoa */
CREATE TABLE ChuyenKhoa (
    MaChuyenKhoa    VARCHAR(20)   NOT NULL PRIMARY KEY,
    TenChuyenKhoa   NVARCHAR(100) NOT NULL UNIQUE,
    PhiKham         DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (PhiKham >= 0),
    DangHoatDong    BIT           NOT NULL DEFAULT 1
);

/* 4. BÁC SĨ - PhiKham NULL = dùng phí của chuyên khoa */
CREATE TABLE BacSi (
    MaBacSi              VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaNguoiDung          VARCHAR(20)   NOT NULL UNIQUE REFERENCES NguoiDung(MaNguoiDung),
    MaChuyenKhoa         VARCHAR(20)   NOT NULL REFERENCES ChuyenKhoa(MaChuyenKhoa),
    HocHamHocVi          NVARCHAR(50)  NULL,
    SoChungChiHanhNghe   NVARCHAR(50)  NULL,
    PhiKham              DECIMAL(18,2) NULL CHECK (PhiKham IS NULL OR PhiKham >= 0),
    DaXoa                BIT           NOT NULL DEFAULT 0
);
CREATE INDEX IX_BacSi_ChuyenKhoa ON BacSi(MaChuyenKhoa);

/* 5. LỊCH LÀM VIỆC - mỗi dòng một ca của bác sĩ; thứ theo cách gọi Việt Nam: 2 = Thứ hai ... 7 = Thứ bảy, 8 = Chủ nhật */
CREATE TABLE LichLamViec (
    MaLichLamViec  VARCHAR(20) NOT NULL PRIMARY KEY,
    MaBacSi        VARCHAR(20) NOT NULL REFERENCES BacSi(MaBacSi),
    Thu            TINYINT     NOT NULL CHECK (Thu BETWEEN 2 AND 8),
    GioBatDau      TIME(0)     NOT NULL,
    GioKetThuc     TIME(0)     NOT NULL,
    SoPhutMoiLuot  SMALLINT    NOT NULL DEFAULT 30 CHECK (SoPhutMoiLuot > 0),
    CONSTRAINT CK_LichLamViec_Gio CHECK (GioKetThuc > GioBatDau),
    CONSTRAINT UX_LichLamViec UNIQUE (MaBacSi, Thu, GioBatDau)
);

/* 6. DỊCH VỤ - khám, xét nghiệm, chẩn đoán hình ảnh, thủ thuật (có giá) */
CREATE TABLE DichVu (
    MaDichVu    VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaSo        NVARCHAR(30)  NOT NULL UNIQUE,
    TenDichVu   NVARCHAR(150) NOT NULL,
    LoaiDichVu  NVARCHAR(30)  NOT NULL
        CHECK (LoaiDichVu IN (N'Khám bệnh', N'Xét nghiệm', N'Chẩn đoán hình ảnh', N'Thủ thuật', N'Khác')),
    DonGia      DECIMAL(18,2) NOT NULL CHECK (DonGia >= 0),
    DangApDung  BIT           NOT NULL DEFAULT 1
);

/* 7. BỆNH NHÂN - hành chính; tiền sử và dị ứng nằm ở TienSuBenhLy */
CREATE TABLE BenhNhan (
    MaBenhNhan          VARCHAR(20)    NOT NULL PRIMARY KEY,
    MaNguoiDung         VARCHAR(20)    NULL REFERENCES NguoiDung(MaNguoiDung),   -- NULL: lễ tân tạo hộ, chưa có tài khoản
    HoTen               NVARCHAR(100)  NOT NULL,
    NgaySinh            DATE           NOT NULL,
    GioiTinh            NVARCHAR(10)   NOT NULL CHECK (GioiTinh IN (N'Nam', N'Nữ', N'Khác')),
    SoDienThoai         NVARCHAR(20)   NULL,
    Email               NVARCHAR(150)  NULL,
    DiaChi              NVARCHAR(255)  NULL,
    SoCCCD              NVARCHAR(20)   NULL,
    SoTheBaoHiem        NVARCHAR(30)   NULL,
    NhomMau             NVARCHAR(5)    NULL,
    NguoiLienHeKhanCap  NVARCHAR(100)  NULL,
    SDTLienHeKhanCap    NVARCHAR(20)   NULL,
    NgayTao             DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
    DaXoa               BIT            NOT NULL DEFAULT 0,
    PhienBanDong        ROWVERSION,
    CONSTRAINT CK_BenhNhan_Email   CHECK (Email IS NULL OR Email LIKE N'_%@_%._%'),
    CONSTRAINT CK_BenhNhan_NhomMau CHECK (NhomMau IS NULL OR NhomMau IN (N'A+', N'A-', N'B+', N'B-', N'AB+', N'AB-', N'O+', N'O-'))
);
CREATE UNIQUE INDEX UX_BenhNhan_NguoiDung ON BenhNhan(MaNguoiDung) WHERE MaNguoiDung IS NOT NULL;
CREATE INDEX IX_BenhNhan_HoTen ON BenhNhan(HoTen);
CREATE INDEX IX_BenhNhan_SDT   ON BenhNhan(SoDienThoai);

/* 8. LỊCH HẸN - Chờ xác nhận > Đã xác nhận > Đã tiếp nhận > Đang khám > Hoàn thành | Đã hủy | Không đến */
CREATE TABLE LichHen (
    MaLichHen     VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaBenhNhan    VARCHAR(20)   NOT NULL REFERENCES BenhNhan(MaBenhNhan),
    MaBacSi       VARCHAR(20)   NOT NULL REFERENCES BacSi(MaBacSi),
    GioBatDau     DATETIME2(0)  NOT NULL,
    GioKetThuc    DATETIME2(0)  NOT NULL,
    TrangThai     NVARCHAR(20)  NOT NULL DEFAULT N'Chờ xác nhận'
        CHECK (TrangThai IN (N'Chờ xác nhận', N'Đã xác nhận', N'Đã tiếp nhận', N'Đang khám', N'Hoàn thành', N'Đã hủy', N'Không đến')),
    LyDoKham      NVARCHAR(255) NULL,
    KenhDat       NVARCHAR(20)  NOT NULL DEFAULT N'Tại quầy' CHECK (KenhDat IN (N'Tại quầy', N'Trực tuyến', N'Điện thoại')),
    TiepNhanLuc   DATETIME2     NULL,                      -- giờ check-in tại quầy
    LyDoHuy       NVARCHAR(255) NULL,
    HuyLuc        DATETIME2     NULL,
    NgayTao       DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    PhienBanDong  ROWVERSION,
    CONSTRAINT CK_LichHen_Gio      CHECK (GioKetThuc > GioBatDau),
    CONSTRAINT CK_LichHen_TiepNhan CHECK (TrangThai NOT IN (N'Đã tiếp nhận', N'Đang khám', N'Hoàn thành') OR TiepNhanLuc IS NOT NULL),
    CONSTRAINT CK_LichHen_Huy      CHECK (TrangThai <> N'Đã hủy' OR HuyLuc IS NOT NULL)
);
-- Chống trùng lượt của cùng bác sĩ (lịch đã hủy/không đến không chiếm chỗ). Vi phạm -> API trả 409.
CREATE UNIQUE INDEX UX_LichHen_BacSi_Gio ON LichHen(MaBacSi, GioBatDau)
    WHERE TrangThai <> N'Đã hủy' AND TrangThai <> N'Không đến';
CREATE INDEX IX_LichHen_BenhNhan ON LichHen(MaBenhNhan, GioBatDau DESC);
CREATE INDEX IX_LichHen_Gio      ON LichHen(GioBatDau, TrangThai);

/* 9. LƯỢT KHÁM - Đang mở > Đã ký > Đã chỉnh sửa (bản cũ ghi vào Nhật ký hoạt động); xóa mềm, không xóa vật lý (BR11) */
CREATE TABLE LuotKham (
    MaLuotKham    VARCHAR(20)    NOT NULL PRIMARY KEY,
    MaLichHen     VARCHAR(20)    NULL REFERENCES LichHen(MaLichHen),     -- NULL: khám vãng lai
    MaBenhNhan    VARCHAR(20)    NOT NULL REFERENCES BenhNhan(MaBenhNhan),
    MaBacSi       VARCHAR(20)    NOT NULL REFERENCES BacSi(MaBacSi),
    NgayKham      DATETIME2      NOT NULL DEFAULT SYSUTCDATETIME(),
    LyDoKham      NVARCHAR(255)  NULL,
    TrieuChung    NVARCHAR(1000) NULL,
    NhietDo       DECIMAL(4,1)   NULL,
    HuyetAp       NVARCHAR(10)   NULL,
    NhipTim       SMALLINT       NULL,
    NhipTho       SMALLINT       NULL,
    CanNang       DECIMAL(5,1)   NULL,
    ChieuCao      DECIMAL(5,1)   NULL,
    KhamTheChat   NVARCHAR(1000) NULL,
    ChanDoan      NVARCHAR(1000) NULL,
    MaICD         NVARCHAR(10)   NULL,
    HuongDieuTri  NVARCHAR(1000) NULL,
    NgayTaiKham   DATE           NULL,
    TrangThai     NVARCHAR(20)   NOT NULL DEFAULT N'Đang mở'
        CHECK (TrangThai IN (N'Đang mở', N'Đã ký', N'Đã chỉnh sửa')),
    KyLuc         DATETIME2      NULL,
    DaXoa         BIT            NOT NULL DEFAULT 0,
    PhienBanDong  ROWVERSION,
    CONSTRAINT CK_LuotKham_SinhHieu CHECK (NhietDo > 0 AND NhipTim > 0 AND NhipTho > 0 AND CanNang > 0 AND ChieuCao > 0),
    CONSTRAINT CK_LuotKham_HuyetAp  CHECK (HuyetAp LIKE N'[0-9]%/[0-9]%'),
    CONSTRAINT CK_LuotKham_Ky       CHECK (TrangThai = N'Đang mở' OR KyLuc IS NOT NULL)
);
CREATE UNIQUE INDEX UX_LuotKham_LichHen ON LuotKham(MaLichHen) WHERE MaLichHen IS NOT NULL;
CREATE INDEX IX_LuotKham_BenhNhan ON LuotKham(MaBenhNhan, NgayKham DESC);
CREATE INDEX IX_LuotKham_BacSi     ON LuotKham(MaBacSi, NgayKham);

/* 10. CHỈ ĐỊNH CẬN LÂM SÀNG - chỉ định và kết quả */
CREATE TABLE ChiDinhCanLamSang (
    MaChiDinh           VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaLuotKham          VARCHAR(20)   NOT NULL REFERENCES LuotKham(MaLuotKham),
    MaDichVu            VARCHAR(20)   NOT NULL REFERENCES DichVu(MaDichVu),
    TrangThai           NVARCHAR(20)  NOT NULL DEFAULT N'Đã chỉ định'
        CHECK (TrangThai IN (N'Đã chỉ định', N'Đã có kết quả', N'Đã hủy')),
    ChiDinhLuc          DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    KetQua              NVARCHAR(MAX) NULL,
    KhoangThamChieu     NVARCHAR(100) NULL,
    CoKetQuaLuc         DATETIME2     NULL,
    DuongDanTepDinhKem  NVARCHAR(500) NULL,
    CONSTRAINT CK_ChiDinh_KetQua CHECK (TrangThai <> N'Đã có kết quả' OR (KetQua IS NOT NULL AND CoKetQuaLuc IS NOT NULL))
);
CREATE INDEX IX_ChiDinh_LuotKham ON ChiDinhCanLamSang(MaLuotKham);

/* 11. THUỐC - danh mục kèm tồn kho hiện tại (chỉ đổi qua KhoThuoc) */
CREATE TABLE Thuoc (
    MaThuoc         VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaSo            NVARCHAR(30)  NOT NULL UNIQUE,
    TenThuoc        NVARCHAR(150) NOT NULL,
    HoatChat        NVARCHAR(150) NULL,
    DangBaoChe      NVARCHAR(50)  NULL,
    HamLuong        NVARCHAR(50)  NULL,
    DonViTinh       NVARCHAR(20)  NOT NULL,
    DonGiaBan       DECIMAL(18,2) NOT NULL CHECK (DonGiaBan >= 0),
    SoLuongTon      INT           NOT NULL DEFAULT 0 CHECK (SoLuongTon >= 0),
    TonToiThieu     INT           NOT NULL DEFAULT 0 CHECK (TonToiThieu >= 0),
    ThuocKeDon      BIT           NOT NULL DEFAULT 1,
    DangKinhDoanh   BIT           NOT NULL DEFAULT 1,
    DaXoa           BIT           NOT NULL DEFAULT 0,
    PhienBanDong    ROWVERSION
);
CREATE INDEX IX_Thuoc_Ten ON Thuoc(TenThuoc);

/* 12. TIỀN SỬ BỆNH LÝ - gom bệnh nền, bệnh đã mắc, tiền sử phẫu thuật và dị ứng; dị ứng thuốc gắn MaThuoc hoặc HoatChat để tự cảnh báo khi kê đơn */
CREATE TABLE TienSuBenhLy (
    MaTienSu     VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaBenhNhan   VARCHAR(20)   NOT NULL REFERENCES BenhNhan(MaBenhNhan),
    Loai         NVARCHAR(20)  NOT NULL
        CHECK (Loai IN (N'Bệnh nền', N'Bệnh đã mắc', N'Phẫu thuật', N'Dị ứng thuốc', N'Dị ứng thực phẩm')),
    MoTa         NVARCHAR(500) NOT NULL,
    MaThuoc      VARCHAR(20)   NULL REFERENCES Thuoc(MaThuoc),
    HoatChat     NVARCHAR(150) NULL,
    MucDo        NVARCHAR(20)  NULL CHECK (MucDo IN (N'Nhẹ', N'Trung bình', N'Nặng')),
    GhiNhanLuc   DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    DaXoa        BIT           NOT NULL DEFAULT 0,
    CONSTRAINT CK_TienSu_DiUngThuoc CHECK (Loai <> N'Dị ứng thuốc' OR MaThuoc IS NOT NULL OR HoatChat IS NOT NULL),
    CONSTRAINT CK_TienSu_MucDo      CHECK (Loai NOT IN (N'Dị ứng thuốc', N'Dị ứng thực phẩm') OR MucDo IS NOT NULL)
);
CREATE INDEX IX_TienSu_BenhNhan ON TienSuBenhLy(MaBenhNhan, Loai);

/* 13. LÔ THUỐC - tồn theo từng lô, hạn dùng để xuất theo FEFO (hết hạn trước xuất trước) */
CREATE TABLE LoThuoc (
    MaLo          VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaThuoc       VARCHAR(20)   NOT NULL REFERENCES Thuoc(MaThuoc),
    SoLo          NVARCHAR(50)  NOT NULL,
    HanDung       DATE          NOT NULL,
    GiaNhap       DECIMAL(18,2) NOT NULL CHECK (GiaNhap >= 0),
    SoLuongNhap   INT           NOT NULL CHECK (SoLuongNhap > 0),
    SoLuongCon    INT           NOT NULL CHECK (SoLuongCon >= 0),
    NgayNhap      DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT UX_LoThuoc_SoLo UNIQUE (MaThuoc, SoLo),
    CONSTRAINT CK_LoThuoc_Con  CHECK (SoLuongCon <= SoLuongNhap)
);
CREATE INDEX IX_LoThuoc_FEFO ON LoThuoc(MaThuoc, HanDung) WHERE SoLuongCon > 0;

/* 14. ĐƠN THUỐC - phần đầu đơn của một lượt khám: Nháp > Đã xác nhận (đẩy sang dược sĩ) > Đã cấp phát | Đã hủy */
CREATE TABLE DonThuoc (
    MaDonThuoc    VARCHAR(20)  NOT NULL PRIMARY KEY,
    MaLuotKham    VARCHAR(20)  NOT NULL REFERENCES LuotKham(MaLuotKham),
    MaBacSi       VARCHAR(20)  NOT NULL REFERENCES BacSi(MaBacSi),
    TrangThai     NVARCHAR(20) NOT NULL DEFAULT N'Nháp'
        CHECK (TrangThai IN (N'Nháp', N'Đã xác nhận', N'Đã cấp phát', N'Đã hủy')),
    KeLuc         DATETIME2    NOT NULL DEFAULT SYSUTCDATETIME(),
    XacNhanLuc    DATETIME2    NULL,
    DaXoa         BIT          NOT NULL DEFAULT 0,
    PhienBanDong  ROWVERSION,
    CONSTRAINT CK_DonThuoc_XacNhan CHECK (TrangThai NOT IN (N'Đã xác nhận', N'Đã cấp phát') OR XacNhanLuc IS NOT NULL)
);
CREATE INDEX IX_DonThuoc_LuotKham ON DonThuoc(MaLuotKham);
CREATE INDEX IX_DonThuoc_ChoDuocSi ON DonThuoc(TrangThai) WHERE TrangThai = N'Đã xác nhận';

/* 15. CHI TIẾT ĐƠN THUỐC - mỗi dòng một loại thuốc; không kê trùng thuốc trong cùng một đơn */
CREATE TABLE ChiTietDonThuoc (
    MaChiTietDonThuoc  VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaDonThuoc         VARCHAR(20)   NOT NULL REFERENCES DonThuoc(MaDonThuoc),
    MaThuoc            VARCHAR(20)   NOT NULL REFERENCES Thuoc(MaThuoc),
    SoLuong            INT           NOT NULL CHECK (SoLuong > 0),
    LieuMoiLan         NVARCHAR(50)  NOT NULL,            -- "1 viên"
    SoLanMoiNgay       SMALLINT      NULL CHECK (SoLanMoiNgay > 0),
    SoNgayDung         SMALLINT      NULL CHECK (SoNgayDung > 0),
    DuongDung          NVARCHAR(30)  NULL,                -- uống, tiêm, bôi...
    HuongDan           NVARCHAR(255) NULL,
    DonGia             DECIMAL(18,2) NOT NULL CHECK (DonGia >= 0),    -- chốt giá lúc kê
    SoLuongDaXuat      INT           NOT NULL DEFAULT 0,
    TrangThai          NVARCHAR(20)  NOT NULL DEFAULT N'Chưa xuất'
        CHECK (TrangThai IN (N'Chưa xuất', N'Đã xuất một phần', N'Đã xuất đủ', N'Đã hủy')),
    CONSTRAINT UX_ChiTietDonThuoc_Thuoc UNIQUE (MaDonThuoc, MaThuoc),
    CONSTRAINT CK_ChiTietDonThuoc_DaXuat CHECK (SoLuongDaXuat BETWEEN 0 AND SoLuong),
    CONSTRAINT CK_ChiTietDonThuoc_XuatDu CHECK (TrangThai <> N'Đã xuất đủ' OR SoLuongDaXuat = SoLuong)
);
CREATE INDEX IX_ChiTietDonThuoc_ChoXuat ON ChiTietDonThuoc(TrangThai) WHERE TrangThai IN (N'Chưa xuất', N'Đã xuất một phần');

/* 16. KHO THUỐC - sổ nhập/xuất; mọi thay đổi tồn đều có một dòng ở đây */
CREATE TABLE KhoThuoc (
    MaGiaoDichKho      BIGINT IDENTITY(1,1) PRIMARY KEY,
    MaThuoc            VARCHAR(20)   NOT NULL REFERENCES Thuoc(MaThuoc),
    LoaiGiaoDich       NVARCHAR(20)  NOT NULL
        CHECK (LoaiGiaoDich IN (N'Nhập kho', N'Xuất thuốc', N'Điều chỉnh', N'Hủy hết hạn')),
    MaLo               VARCHAR(20)   NULL REFERENCES LoThuoc(MaLo),
    SoLuong            INT           NOT NULL,             -- dương = nhập, âm = xuất
    MaChiTietDonThuoc  VARCHAR(20)   NULL REFERENCES ChiTietDonThuoc(MaChiTietDonThuoc),   -- khi xuất theo đơn
    GhiChu             NVARCHAR(255) NULL,
    NguoiThucHien      VARCHAR(20)   NOT NULL REFERENCES TaiKhoan(MaTaiKhoan),
    ThucHienLuc        DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT CK_KhoThuoc_SoLuong CHECK (SoLuong <> 0 AND (
        (LoaiGiaoDich = N'Nhập kho' AND SoLuong > 0)
        OR (LoaiGiaoDich IN (N'Xuất thuốc', N'Hủy hết hạn') AND SoLuong < 0)
        OR LoaiGiaoDich = N'Điều chỉnh')),
    CONSTRAINT CK_KhoThuoc_Lo  CHECK (LoaiGiaoDich = N'Điều chỉnh' OR MaLo IS NOT NULL),
    CONSTRAINT CK_KhoThuoc_Don CHECK (LoaiGiaoDich <> N'Xuất thuốc' OR MaChiTietDonThuoc IS NOT NULL)
);
CREATE INDEX IX_KhoThuoc_Thuoc ON KhoThuoc(MaThuoc, ThucHienLuc);

/* 17. HÓA ĐƠN - Chưa thanh toán > Thanh toán một phần > Đã thanh toán | Đã hủy | Đã hoàn tiền; luôn gắn một lượt khám (BR09) */
CREATE TABLE HoaDon (
    MaHoaDon           VARCHAR(20)   NOT NULL PRIMARY KEY,
    SoHoaDon           NVARCHAR(20)  NOT NULL UNIQUE,
    MaBenhNhan         VARCHAR(20)   NOT NULL REFERENCES BenhNhan(MaBenhNhan),
    MaLuotKham         VARCHAR(20)   NOT NULL REFERENCES LuotKham(MaLuotKham),
    MaBacSi            VARCHAR(20)   NULL REFERENCES BacSi(MaBacSi),         -- báo cáo doanh thu theo bác sĩ
    TienKham           DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (TienKham >= 0),
    TienThuoc          DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (TienThuoc >= 0),
    TienDichVu         DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (TienDichVu >= 0),
    TamTinh            DECIMAL(18,2) NOT NULL DEFAULT 0,
    GiamGia            DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (GiamGia >= 0),
    NguoiDuyetGiamGia  VARCHAR(20)   NULL REFERENCES TaiKhoan(MaTaiKhoan),
    LyDoGiamGia        NVARCHAR(255) NULL,
    Thue               DECIMAL(18,2) NOT NULL DEFAULT 0 CHECK (Thue >= 0),
    TongTien           DECIMAL(18,2) NOT NULL DEFAULT 0,
    DaThanhToan        DECIMAL(18,2) NOT NULL DEFAULT 0,
    TrangThai          NVARCHAR(30)  NOT NULL DEFAULT N'Chưa thanh toán'
        CHECK (TrangThai IN (N'Chưa thanh toán', N'Thanh toán một phần', N'Đã thanh toán', N'Đã hủy', N'Đã hoàn tiền')),
    NgayLap            DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    DaXoa              BIT           NOT NULL DEFAULT 0,
    PhienBanDong       ROWVERSION,
    CONSTRAINT CK_HoaDon_DaThu    CHECK (DaThanhToan BETWEEN 0 AND TongTien),
    CONSTRAINT CK_HoaDon_GiamGia  CHECK (GiamGia <= TamTinh),
    CONSTRAINT CK_HoaDon_Duyet    CHECK (GiamGia = 0 OR NguoiDuyetGiamGia IS NOT NULL),
    CONSTRAINT CK_HoaDon_DaTra    CHECK (TrangThai <> N'Đã thanh toán' OR DaThanhToan = TongTien)    -- BR10
);
CREATE UNIQUE INDEX UX_HoaDon_LuotKham ON HoaDon(MaLuotKham) WHERE TrangThai <> N'Đã hủy';  -- mỗi lượt khám một hóa đơn
CREATE INDEX IX_HoaDon_BenhNhan   ON HoaDon(MaBenhNhan);
CREATE INDEX IX_HoaDon_BacSi_Ngay ON HoaDon(MaBacSi, NgayLap) INCLUDE (TongTien, DaThanhToan, TrangThai);

/* 18. CHI TIẾT HÓA ĐƠN - đơn giá chốt lúc lập hóa đơn */
CREATE TABLE ChiTietHoaDon (
    MaChiTietHoaDon  VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaHoaDon         VARCHAR(20)   NOT NULL REFERENCES HoaDon(MaHoaDon),
    LoaiKhoan        NVARCHAR(20)  NOT NULL CHECK (LoaiKhoan IN (N'Dịch vụ', N'Thuốc', N'Khác')),
    MaDichVu         VARCHAR(20)   NULL REFERENCES DichVu(MaDichVu),
    MaThuoc          VARCHAR(20)   NULL REFERENCES Thuoc(MaThuoc),
    DienGiai         NVARCHAR(200) NOT NULL,
    SoLuong          INT           NOT NULL CHECK (SoLuong > 0),
    DonGia           DECIMAL(18,2) NOT NULL CHECK (DonGia >= 0),
    ThanhTien        AS (SoLuong * DonGia) PERSISTED,
    CONSTRAINT CK_ChiTietHoaDon_Khoan CHECK (
        (LoaiKhoan = N'Dịch vụ' AND MaDichVu IS NOT NULL)
        OR (LoaiKhoan = N'Thuốc' AND MaThuoc IS NOT NULL)
        OR LoaiKhoan = N'Khác')
);
CREATE INDEX IX_ChiTietHoaDon_HoaDon ON ChiTietHoaDon(MaHoaDon);

/* 19. THANH TOÁN - có thể thu nhiều lần, có thể hoàn tiền; KhoaChongTrung = header Idempotency-Key */
CREATE TABLE ThanhToan (
    MaThanhToan     VARCHAR(20)   NOT NULL PRIMARY KEY,
    MaHoaDon        VARCHAR(20)   NOT NULL REFERENCES HoaDon(MaHoaDon),
    LoaiGiaoDich    NVARCHAR(10)  NOT NULL DEFAULT N'Thu' CHECK (LoaiGiaoDich IN (N'Thu', N'Hoàn')),
    SoTien          DECIMAL(18,2) NOT NULL CHECK (SoTien > 0),
    HinhThuc        NVARCHAR(20)  NOT NULL CHECK (HinhThuc IN (N'Tiền mặt', N'Thẻ', N'Chuyển khoản', N'Bảo hiểm', N'Trực tuyến')),
    TrangThai       NVARCHAR(15)  NOT NULL DEFAULT N'Thành công' CHECK (TrangThai IN (N'Chờ', N'Thành công', N'Thất bại')),
    MaThamChieu     NVARCHAR(100) NULL,
    KhoaChongTrung  NVARCHAR(64)  NULL,
    ThanhToanLuc    DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    NguoiThu        VARCHAR(20)   NOT NULL REFERENCES TaiKhoan(MaTaiKhoan),
    CONSTRAINT CK_ThanhToan_TrucTuyen CHECK (HinhThuc <> N'Trực tuyến' OR MaThamChieu IS NOT NULL)
);
CREATE UNIQUE INDEX UX_ThanhToan_KhoaChongTrung ON ThanhToan(KhoaChongTrung) WHERE KhoaChongTrung IS NOT NULL;
CREATE INDEX IX_ThanhToan_HoaDon ON ThanhToan(MaHoaDon);

/* 20. THÔNG BÁO - hàng đợi email/SMS/trong app: xác nhận, nhắc lịch 24 giờ và 2 giờ, đổi/hủy lịch, kết quả, hóa đơn, báo cáo xuất nền */
CREATE TABLE ThongBao (
    MaThongBao    BIGINT IDENTITY(1,1) PRIMARY KEY,
    MaNguoiDung   VARCHAR(20)   NULL REFERENCES NguoiDung(MaNguoiDung),   -- NULL: gửi tới người chưa có tài khoản
    KenhGui       NVARCHAR(10)  NOT NULL CHECK (KenhGui IN (N'Email', N'SMS', N'Trong app')),
    LoaiThongBao  NVARCHAR(50)  NOT NULL
        CHECK (LoaiThongBao IN (N'Xác nhận lịch hẹn', N'Nhắc lịch 24 giờ', N'Nhắc lịch 2 giờ', N'Đổi lịch hẹn', N'Hủy lịch hẹn',
                                N'Kết quả cận lâm sàng', N'Hóa đơn', N'Báo cáo')),
    NguoiNhan     NVARCHAR(150) NULL,                                               -- email/số điện thoại
    TieuDe        NVARCHAR(200) NULL,
    NoiDung       NVARCHAR(MAX) NOT NULL,
    MaThamChieu   VARCHAR(20)   NULL,                                               -- vd mã lịch hẹn cần nhắc
    TrangThai     NVARCHAR(10)  NOT NULL DEFAULT N'Chờ gửi' CHECK (TrangThai IN (N'Chờ gửi', N'Đã gửi', N'Lỗi', N'Đã đọc')),
    HenGuiLuc     DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME(),
    DaGuiLuc      DATETIME2     NULL,
    SoLanThuLai   TINYINT       NOT NULL DEFAULT 0,
    LoiGanNhat    NVARCHAR(500) NULL,
    CONSTRAINT CK_ThongBao_NguoiNhan CHECK (MaNguoiDung IS NOT NULL OR NguoiNhan IS NOT NULL),
    CONSTRAINT CK_ThongBao_DaGui     CHECK (TrangThai <> N'Đã gửi' OR DaGuiLuc IS NOT NULL)
);
CREATE INDEX IX_ThongBao_HangDoi ON ThongBao(TrangThai, HenGuiLuc);
CREATE INDEX IX_ThongBao_NguoiDung ON ThongBao(MaNguoiDung, TrangThai) WHERE MaNguoiDung IS NOT NULL;
-- Mỗi lịch hẹn chỉ gửi một thông báo xác nhận / một lần nhắc 24 giờ / một lần nhắc 2 giờ trên mỗi kênh
CREATE UNIQUE INDEX UX_ThongBao_NhacLich ON ThongBao(LoaiThongBao, MaThamChieu, KenhGui)
    WHERE LoaiThongBao IN (N'Xác nhận lịch hẹn', N'Nhắc lịch 24 giờ', N'Nhắc lịch 2 giờ');

/* 21. NHẬT KÝ HOẠT ĐỘNG - ai làm gì, lúc nào; ghi cả hành động XEM hồ sơ; chỉ thêm, không sửa/xóa */
CREATE TABLE NhatKyHoatDong (
    MaNhatKy     BIGINT IDENTITY(1,1) PRIMARY KEY,
    MaTaiKhoan   VARCHAR(20)   NULL,
    HanhDong     NVARCHAR(30)  NOT NULL
        CHECK (HanhDong IN (N'Xem', N'Tạo', N'Sửa', N'Xóa', N'Xác nhận', N'Đăng nhập', N'Xuất file', N'Đổi vai trò')),
    DoiTuong     NVARCHAR(50)  NOT NULL,           -- tên bảng
    MaDoiTuong   NVARCHAR(50)  NULL,
    MaBenhNhan   VARCHAR(20)   NULL,               -- tra "ai đã xem hồ sơ bệnh nhân này"
    ThayDoiJSON  NVARCHAR(MAX) NULL,               -- giá trị cũ/mới, đã che dữ liệu nhạy cảm
    DiaChiIP     NVARCHAR(45)  NULL,
    TrinhDuyet   NVARCHAR(300) NULL,               -- trình duyệt / thiết bị (User-Agent)
    MaTheoDoi    NVARCHAR(50)  NULL,               -- correlation id
    XayRaLuc     DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
CREATE INDEX IX_NhatKy_BenhNhan  ON NhatKyHoatDong(MaBenhNhan, XayRaLuc);
CREATE INDEX IX_NhatKy_DoiTuong  ON NhatKyHoatDong(DoiTuong, MaDoiTuong);
CREATE INDEX IX_NhatKy_TaiKhoan  ON NhatKyHoatDong(MaTaiKhoan, XayRaLuc);

/* 22. THAM SỐ HỆ THỐNG - Quản trị cấu hình: giờ nhắc lịch, hạn hủy lịch, cho phép nhận theo ca... */
CREATE TABLE ThamSoHeThong (
    MaThamSo    VARCHAR(50)   NOT NULL PRIMARY KEY,
    GiaTri      NVARCHAR(200) NOT NULL,
    MoTa        NVARCHAR(255) NULL,
    CapNhatLuc  DATETIME2     NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

/* VIEW HIỂN THỊ CÓ DẤU - bảng và cột đặt tên không dấu; tên có dấu chỉ dùng ở các view dưới đây.
   View Tài khoản cố tình không xuất mật khẩu băm và token. */

CREATE VIEW [Người dùng] AS
SELECT
        MaNguoiDung  AS [Mã người dùng],
        HoTen  AS [Họ tên],
        Email  AS [Email],
        SoDienThoai  AS [Số điện thoại],
        NgayTao  AS [Ngày tạo],
        DaXoa  AS [Đã xóa]
FROM NguoiDung;
GO

CREATE VIEW [Tài khoản] AS
SELECT
        MaTaiKhoan  AS [Mã tài khoản],
        MaNguoiDung  AS [Mã người dùng],
        VaiTro  AS [Vai trò],
        DangHoatDong  AS [Đang hoạt động],
        SoLanDangNhapSai  AS [Số lần đăng nhập sai],
        KhoaDenLuc  AS [Khóa đến lúc],
        NgayTao  AS [Ngày tạo]
FROM TaiKhoan;
GO

CREATE VIEW [Chuyên khoa] AS
SELECT
        MaChuyenKhoa  AS [Mã chuyên khoa],
        TenChuyenKhoa  AS [Tên chuyên khoa],
        PhiKham  AS [Phí khám],
        DangHoatDong  AS [Đang hoạt động]
FROM ChuyenKhoa;
GO

CREATE VIEW [Bác sĩ] AS
SELECT
        MaBacSi  AS [Mã bác sĩ],
        MaNguoiDung  AS [Mã người dùng],
        MaChuyenKhoa  AS [Mã chuyên khoa],
        HocHamHocVi  AS [Học hàm học vị],
        SoChungChiHanhNghe  AS [Số chứng chỉ hành nghề],
        PhiKham  AS [Phí khám],
        DaXoa  AS [Đã xóa]
FROM BacSi;
GO

CREATE VIEW [Lịch làm việc] AS
SELECT
        MaLichLamViec  AS [Mã lịch làm việc],
        MaBacSi  AS [Mã bác sĩ],
        Thu  AS [Thứ],
        GioBatDau  AS [Giờ bắt đầu],
        GioKetThuc  AS [Giờ kết thúc],
        SoPhutMoiLuot  AS [Số phút mỗi lượt]
FROM LichLamViec;
GO

CREATE VIEW [Dịch vụ] AS
SELECT
        MaDichVu  AS [Mã dịch vụ],
        MaSo  AS [Mã số],
        TenDichVu  AS [Tên dịch vụ],
        LoaiDichVu  AS [Loại dịch vụ],
        DonGia  AS [Đơn giá],
        DangApDung  AS [Đang áp dụng]
FROM DichVu;
GO

CREATE VIEW [Bệnh nhân] AS
SELECT
        MaBenhNhan  AS [Mã bệnh nhân],
        MaNguoiDung  AS [Mã người dùng],
        HoTen  AS [Họ tên],
        NgaySinh  AS [Ngày sinh],
        GioiTinh  AS [Giới tính],
        SoDienThoai  AS [Số điện thoại],
        Email  AS [Email],
        DiaChi  AS [Địa chỉ],
        SoCCCD  AS [Số CCCD],
        SoTheBaoHiem  AS [Số thẻ bảo hiểm],
        NhomMau  AS [Nhóm máu],
        NguoiLienHeKhanCap  AS [Người liên hệ khẩn cấp],
        SDTLienHeKhanCap  AS [SĐT liên hệ khẩn cấp],
        NgayTao  AS [Ngày tạo],
        DaXoa  AS [Đã xóa],
        PhienBanDong  AS [Phiên bản dòng]
FROM BenhNhan;
GO

CREATE VIEW [Lịch hẹn] AS
SELECT
        MaLichHen  AS [Mã lịch hẹn],
        MaBenhNhan  AS [Mã bệnh nhân],
        MaBacSi  AS [Mã bác sĩ],
        GioBatDau  AS [Giờ bắt đầu],
        GioKetThuc  AS [Giờ kết thúc],
        TrangThai  AS [Trạng thái],
        LyDoKham  AS [Lý do khám],
        KenhDat  AS [Kênh đặt],
        TiepNhanLuc  AS [Tiếp nhận lúc],
        LyDoHuy  AS [Lý do hủy],
        HuyLuc  AS [Hủy lúc],
        NgayTao  AS [Ngày tạo],
        PhienBanDong  AS [Phiên bản dòng]
FROM LichHen;
GO

CREATE VIEW [Lượt khám] AS
SELECT
        MaLuotKham  AS [Mã lượt khám],
        MaLichHen  AS [Mã lịch hẹn],
        MaBenhNhan  AS [Mã bệnh nhân],
        MaBacSi  AS [Mã bác sĩ],
        NgayKham  AS [Ngày khám],
        LyDoKham  AS [Lý do khám],
        TrieuChung  AS [Triệu chứng],
        NhietDo  AS [Nhiệt độ],
        HuyetAp  AS [Huyết áp],
        NhipTim  AS [Nhịp tim],
        NhipTho  AS [Nhịp thở],
        CanNang  AS [Cân nặng],
        ChieuCao  AS [Chiều cao],
        KhamTheChat  AS [Khám thể chất],
        ChanDoan  AS [Chẩn đoán],
        MaICD  AS [Mã ICD],
        HuongDieuTri  AS [Hướng điều trị],
        NgayTaiKham  AS [Ngày tái khám],
        TrangThai  AS [Trạng thái],
        KyLuc  AS [Ký lúc],
        DaXoa  AS [Đã xóa],
        PhienBanDong  AS [Phiên bản dòng]
FROM LuotKham;
GO

CREATE VIEW [Chỉ định cận lâm sàng] AS
SELECT
        MaChiDinh  AS [Mã chỉ định],
        MaLuotKham  AS [Mã lượt khám],
        MaDichVu  AS [Mã dịch vụ],
        TrangThai  AS [Trạng thái],
        ChiDinhLuc  AS [Chỉ định lúc],
        KetQua  AS [Kết quả],
        KhoangThamChieu  AS [Khoảng tham chiếu],
        CoKetQuaLuc  AS [Có kết quả lúc],
        DuongDanTepDinhKem  AS [Đường dẫn tệp đính kèm]
FROM ChiDinhCanLamSang;
GO

CREATE VIEW [Thuốc] AS
SELECT
        MaThuoc  AS [Mã thuốc],
        MaSo  AS [Mã số],
        TenThuoc  AS [Tên thuốc],
        HoatChat  AS [Hoạt chất],
        DangBaoChe  AS [Dạng bào chế],
        HamLuong  AS [Hàm lượng],
        DonViTinh  AS [Đơn vị tính],
        DonGiaBan  AS [Đơn giá bán],
        SoLuongTon  AS [Số lượng tồn],
        TonToiThieu  AS [Tồn tối thiểu],
        ThuocKeDon  AS [Thuốc kê đơn],
        DangKinhDoanh  AS [Đang kinh doanh],
        DaXoa  AS [Đã xóa],
        PhienBanDong  AS [Phiên bản dòng]
FROM Thuoc;
GO

CREATE VIEW [Tiền sử bệnh lý] AS
SELECT
        MaTienSu  AS [Mã tiền sử],
        MaBenhNhan  AS [Mã bệnh nhân],
        Loai  AS [Loại],
        MoTa  AS [Mô tả],
        MaThuoc  AS [Mã thuốc],
        HoatChat  AS [Hoạt chất],
        MucDo  AS [Mức độ],
        GhiNhanLuc  AS [Ghi nhận lúc],
        DaXoa  AS [Đã xóa]
FROM TienSuBenhLy;
GO

CREATE VIEW [Lô thuốc] AS
SELECT
        MaLo  AS [Mã lô],
        MaThuoc  AS [Mã thuốc],
        SoLo  AS [Số lô],
        HanDung  AS [Hạn dùng],
        GiaNhap  AS [Giá nhập],
        SoLuongNhap  AS [Số lượng nhập],
        SoLuongCon  AS [Số lượng còn],
        NgayNhap  AS [Ngày nhập]
FROM LoThuoc;
GO

CREATE VIEW [Đơn thuốc] AS
SELECT
        MaDonThuoc  AS [Mã đơn thuốc],
        MaLuotKham  AS [Mã lượt khám],
        MaBacSi  AS [Mã bác sĩ],
        TrangThai  AS [Trạng thái],
        KeLuc  AS [Kê lúc],
        XacNhanLuc  AS [Xác nhận lúc],
        DaXoa  AS [Đã xóa],
        PhienBanDong  AS [Phiên bản dòng]
FROM DonThuoc;
GO

CREATE VIEW [Chi tiết đơn thuốc] AS
SELECT
        MaChiTietDonThuoc  AS [Mã chi tiết đơn thuốc],
        MaDonThuoc  AS [Mã đơn thuốc],
        MaThuoc  AS [Mã thuốc],
        SoLuong  AS [Số lượng],
        LieuMoiLan  AS [Liều mỗi lần],
        SoLanMoiNgay  AS [Số lần mỗi ngày],
        SoNgayDung  AS [Số ngày dùng],
        DuongDung  AS [Đường dùng],
        HuongDan  AS [Hướng dẫn],
        DonGia  AS [Đơn giá],
        SoLuongDaXuat  AS [Số lượng đã xuất],
        TrangThai  AS [Trạng thái]
FROM ChiTietDonThuoc;
GO

CREATE VIEW [Kho thuốc] AS
SELECT
        MaGiaoDichKho  AS [Mã giao dịch kho],
        MaThuoc  AS [Mã thuốc],
        LoaiGiaoDich  AS [Loại giao dịch],
        MaLo  AS [Mã lô],
        SoLuong  AS [Số lượng],
        MaChiTietDonThuoc  AS [Mã chi tiết đơn thuốc],
        GhiChu  AS [Ghi chú],
        NguoiThucHien  AS [Người thực hiện],
        ThucHienLuc  AS [Thực hiện lúc]
FROM KhoThuoc;
GO

CREATE VIEW [Hóa đơn] AS
SELECT
        MaHoaDon  AS [Mã hóa đơn],
        SoHoaDon  AS [Số hóa đơn],
        MaBenhNhan  AS [Mã bệnh nhân],
        MaLuotKham  AS [Mã lượt khám],
        MaBacSi  AS [Mã bác sĩ],
        TienKham  AS [Tiền khám],
        TienThuoc  AS [Tiền thuốc],
        TienDichVu  AS [Tiền dịch vụ],
        TamTinh  AS [Tạm tính],
        GiamGia  AS [Giảm giá],
        NguoiDuyetGiamGia  AS [Người duyệt giảm giá],
        LyDoGiamGia  AS [Lý do giảm giá],
        Thue  AS [Thuế],
        TongTien  AS [Tổng tiền],
        DaThanhToan  AS [Đã thanh toán],
        TrangThai  AS [Trạng thái],
        NgayLap  AS [Ngày lập],
        DaXoa  AS [Đã xóa],
        PhienBanDong  AS [Phiên bản dòng]
FROM HoaDon;
GO

CREATE VIEW [Chi tiết hóa đơn] AS
SELECT
        MaChiTietHoaDon  AS [Mã chi tiết hóa đơn],
        MaHoaDon  AS [Mã hóa đơn],
        LoaiKhoan  AS [Loại khoản],
        MaDichVu  AS [Mã dịch vụ],
        MaThuoc  AS [Mã thuốc],
        DienGiai  AS [Diễn giải],
        SoLuong  AS [Số lượng],
        DonGia  AS [Đơn giá],
        ThanhTien  AS [Thành tiền]
FROM ChiTietHoaDon;
GO

CREATE VIEW [Thanh toán] AS
SELECT
        MaThanhToan  AS [Mã thanh toán],
        MaHoaDon  AS [Mã hóa đơn],
        LoaiGiaoDich  AS [Loại giao dịch],
        SoTien  AS [Số tiền],
        HinhThuc  AS [Hình thức],
        TrangThai  AS [Trạng thái],
        MaThamChieu  AS [Mã tham chiếu],
        KhoaChongTrung  AS [Khóa chống trùng],
        ThanhToanLuc  AS [Thanh toán lúc],
        NguoiThu  AS [Người thu]
FROM ThanhToan;
GO

CREATE VIEW [Thông báo] AS
SELECT
        MaThongBao  AS [Mã thông báo],
        MaNguoiDung  AS [Mã người dùng],
        KenhGui  AS [Kênh gửi],
        LoaiThongBao  AS [Loại thông báo],
        NguoiNhan  AS [Người nhận],
        TieuDe  AS [Tiêu đề],
        NoiDung  AS [Nội dung],
        MaThamChieu  AS [Mã tham chiếu],
        TrangThai  AS [Trạng thái],
        HenGuiLuc  AS [Hẹn gửi lúc],
        DaGuiLuc  AS [Đã gửi lúc],
        SoLanThuLai  AS [Số lần thử lại],
        LoiGanNhat  AS [Lỗi gần nhất]
FROM ThongBao;
GO

CREATE VIEW [Nhật ký hoạt động] AS
SELECT
        MaNhatKy  AS [Mã nhật ký],
        MaTaiKhoan  AS [Mã tài khoản],
        HanhDong  AS [Hành động],
        DoiTuong  AS [Đối tượng],
        MaDoiTuong  AS [Mã đối tượng],
        MaBenhNhan  AS [Mã bệnh nhân],
        ThayDoiJSON  AS [Thay đổi JSON],
        DiaChiIP  AS [Địa chỉ IP],
        TrinhDuyet  AS [Trình duyệt thiết bị],
        MaTheoDoi  AS [Mã theo dõi],
        XayRaLuc  AS [Xảy ra lúc]
FROM NhatKyHoatDong;
GO

CREATE VIEW [Tham số hệ thống] AS
SELECT
        MaThamSo  AS [Mã tham số],
        GiaTri  AS [Giá trị],
        MoTa  AS [Mô tả],
        CapNhatLuc  AS [Cập nhật lúc]
FROM ThamSoHeThong;
GO

/* VIEW BÁO CÁO */
CREATE VIEW [Doanh thu bác sĩ theo ngày] AS
SELECT  b.MaBacSi                   AS [Mã bác sĩ],
        u.HoTen                     AS [Tên bác sĩ],
        CAST(h.NgayLap AS DATE)     AS [Ngày],
        COUNT(*)                    AS [Số hóa đơn],
        SUM(h.TongTien)             AS [Tổng doanh thu],
        SUM(h.DaThanhToan)          AS [Đã thu]
FROM HoaDon h
JOIN BacSi b     ON b.MaBacSi = h.MaBacSi
JOIN NguoiDung u ON u.MaNguoiDung = b.MaNguoiDung
WHERE h.TrangThai IN (N'Đã thanh toán', N'Thanh toán một phần')
GROUP BY b.MaBacSi, u.HoTen, CAST(h.NgayLap AS DATE);
GO

CREATE VIEW [Cảnh báo tồn kho thuốc] AS
SELECT  MaThuoc      AS [Mã thuốc],
        TenThuoc     AS [Tên thuốc],
        SoLuongTon   AS [Số lượng tồn],
        TonToiThieu  AS [Tồn tối thiểu]
FROM Thuoc
WHERE DaXoa = 0 AND SoLuongTon <= TonToiThieu;
GO

/* DỮ LIỆU KHỞI TẠO */
INSERT INTO DichVu(MaDichVu, MaSo, TenDichVu, LoaiDichVu, DonGia) VALUES
 ('DV001', N'KHAM-NTQ', N'Khám nội tổng quát',        N'Khám bệnh',          150000),
 ('DV002', N'KHAM-CK',  N'Khám chuyên khoa',          N'Khám bệnh',          250000),
 ('DV003', N'XN-CTM',   N'Xét nghiệm công thức máu',  N'Xét nghiệm',          90000),
 ('DV004', N'XN-DUONG', N'Xét nghiệm đường huyết',    N'Xét nghiệm',          50000),
 ('DV005', N'XQ-NGUC',  N'X-quang ngực thẳng',        N'Chẩn đoán hình ảnh', 180000),
 ('DV006', N'SA-BUNG',  N'Siêu âm ổ bụng',            N'Chẩn đoán hình ảnh', 200000);

INSERT INTO Thuoc(MaThuoc, MaSo, TenThuoc, HoatChat, DangBaoChe, HamLuong, DonViTinh, DonGiaBan, SoLuongTon, TonToiThieu, ThuocKeDon) VALUES
 ('T001', N'PARA500', N'Paracetamol 500mg', N'Paracetamol', N'Viên nén',  N'500 mg', N'Viên', 1000, 1000, 200, 0),
 ('T002', N'AMOX500', N'Amoxicillin 500mg', N'Amoxicillin', N'Viên nang', N'500 mg', N'Viên', 2500,  600, 150, 1),
 ('T003', N'OMEP20',  N'Omeprazol 20mg',    N'Omeprazol',   N'Viên nang', N'20 mg',  N'Viên', 1800,  400, 100, 1),
 ('T004', N'CETI10',  N'Cetirizin 10mg',    N'Cetirizin',   N'Viên nén',  N'10 mg',  N'Viên', 1200,  400, 100, 0),
 ('T005', N'ORS',     N'Oresol gói pha',    N'Điện giải',   N'Gói bột',   NULL,      N'Gói',  3000,  200,  50, 0);
GO



/* ---------------------------------------------------------------
   1. THAM SỐ HỆ THỐNG
   --------------------------------------------------------------- */
INSERT INTO ThamSoHeThong(MaThamSo, GiaTri, MoTa)
SELECT v.MaThamSo, v.GiaTri, v.MoTa
FROM (VALUES
    ('GIO_NHAC_LICH_1',            N'24', N'Nhắc lịch lần 1: số giờ trước giờ khám'),
    ('GIO_NHAC_LICH_2',            N'2',  N'Nhắc lịch lần 2: số giờ trước giờ khám'),
    ('HAN_HUY_LICH_GIO',           N'2',  N'Chỉ được hủy/đổi lịch trước giờ khám tối thiểu bao nhiêu giờ'),
    ('CHO_PHEP_NHAN_THEO_CA',      N'0',  N'1 = cho phép nhiều lịch hẹn trùng khung giờ của một bác sĩ (BR02), 0 = không'),
    ('NGAY_CANH_BAO_CAN_HAN',      N'30', N'Cảnh báo lô thuốc còn hạn dùng không quá số ngày này'),
    ('MUI_GIO_LECH',               N'7',  N'Giờ địa phương hơn UTC bao nhiêu giờ (dùng để đổi giờ hẹn nhắc lịch sang UTC)'),
    ('SO_LAN_DANG_NHAP_SAI_TOI_DA',N'5',  N'Sai mật khẩu quá số lần này thì khóa tài khoản')
) v(MaThamSo, GiaTri, MoTa)
WHERE NOT EXISTS (SELECT 1 FROM ThamSoHeThong t WHERE t.MaThamSo = v.MaThamSo);
GO

CREATE OR ALTER FUNCTION dbo.fn_ThamSoInt (@Ma VARCHAR(50), @MacDinh INT)
RETURNS INT
AS
BEGIN
    RETURN ISNULL((SELECT TRY_CAST(GiaTri AS INT) FROM ThamSoHeThong WHERE MaThamSo = @Ma), @MacDinh);
END;
GO

/* ---------------------------------------------------------------
   2. RÀNG BUỘC CÔNG THỨC HÓA ĐƠN (BR09, BR10)
   --------------------------------------------------------------- */
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_HoaDon_TamTinh' AND parent_object_id = OBJECT_ID(N'HoaDon'))
    ALTER TABLE HoaDon ADD CONSTRAINT CK_HoaDon_TamTinh CHECK (TamTinh = TienKham + TienThuoc + TienDichVu);
IF NOT EXISTS (SELECT 1 FROM sys.check_constraints WHERE name = N'CK_HoaDon_TongTien' AND parent_object_id = OBJECT_ID(N'HoaDon'))
    ALTER TABLE HoaDon ADD CONSTRAINT CK_HoaDon_TongTien CHECK (TongTien = TamTinh - GiamGia + Thue);
GO

/* ---------------------------------------------------------------
   3. TRIGGER
   --------------------------------------------------------------- */

/* 3.1 BR11 - không xóa vật lý hồ sơ y tế, đơn thuốc, hóa đơn, thanh toán; dùng DaXoa = 1 */
CREATE OR ALTER TRIGGER trg_LuotKham_ChanXoa ON LuotKham INSTEAD OF DELETE AS
BEGIN
    THROW 50020, N'BR11: không được xóa vật lý lượt khám. Hãy đặt DaXoa = 1 (và ghi nhật ký).', 1;
END;
GO
CREATE OR ALTER TRIGGER trg_DonThuoc_ChanXoa ON DonThuoc INSTEAD OF DELETE AS
BEGIN
    THROW 50021, N'BR11: không được xóa vật lý đơn thuốc. Hãy đặt DaXoa = 1 hoặc chuyển trạng thái Đã hủy.', 1;
END;
GO
CREATE OR ALTER TRIGGER trg_HoaDon_ChanXoa ON HoaDon INSTEAD OF DELETE AS
BEGIN
    THROW 50022, N'BR11: không được xóa vật lý hóa đơn. Hãy đặt DaXoa = 1 hoặc chuyển trạng thái Đã hủy.', 1;
END;
GO
CREATE OR ALTER TRIGGER trg_ThanhToan_ChanXoa ON ThanhToan INSTEAD OF DELETE AS
BEGIN
    THROW 50023, N'Không được xóa giao dịch thanh toán. Hãy tạo giao dịch Hoàn để điều chỉnh.', 1;
END;
GO

/* 3.2 Sổ kho và nhật ký: chỉ thêm, không sửa/xóa */
CREATE OR ALTER TRIGGER trg_KhoThuoc_ChiThem ON KhoThuoc INSTEAD OF UPDATE, DELETE AS
BEGIN
    THROW 50024, N'Sổ kho chỉ được thêm dòng mới; muốn sửa hãy tạo giao dịch Điều chỉnh.', 1;
END;
GO
CREATE OR ALTER TRIGGER trg_NhatKy_ChiThem ON NhatKyHoatDong INSTEAD OF UPDATE, DELETE AS
BEGIN
    THROW 50025, N'Nhật ký hoạt động chỉ được thêm, không được sửa hay xóa.', 1;
END;
GO

/* 3.3 Lịch hẹn: BR02 chống trùng/chồng lấn, nằm trong lịch làm việc của bác sĩ */
CREATE OR ALTER TRIGGER trg_LichHen_QuyTac ON LichHen AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT (UPDATE(GioBatDau) OR UPDATE(GioKetThuc) OR UPDATE(MaBacSi) OR UPDATE(TrangThai)) RETURN;

    DECLARE @td TABLE (MaLichHen VARCHAR(20) PRIMARY KEY);
    INSERT INTO @td(MaLichHen)
    SELECT i.MaLichHen
    FROM inserted i
    LEFT JOIN deleted d ON d.MaLichHen = i.MaLichHen
    WHERE i.TrangThai NOT IN (N'Đã hủy', N'Không đến')
      AND (d.MaLichHen IS NULL
           OR d.GioBatDau <> i.GioBatDau OR d.GioKetThuc <> i.GioKetThuc OR d.MaBacSi <> i.MaBacSi
           OR d.TrangThai IN (N'Đã hủy', N'Không đến'));

    -- Phải nằm trọn trong một ca làm việc của bác sĩ (Thứ 2 = 2 ... Chủ nhật = 8)
    IF EXISTS (
        SELECT 1 FROM inserted i JOIN @td t ON t.MaLichHen = i.MaLichHen
        WHERE NOT EXISTS (
            SELECT 1 FROM LichLamViec lv
            WHERE lv.MaBacSi = i.MaBacSi
              AND lv.Thu = 2 + DATEDIFF(DAY, '19000101', CAST(i.GioBatDau AS DATE)) % 7
              AND CAST(i.GioBatDau  AS TIME(0)) >= lv.GioBatDau
              AND CAST(i.GioKetThuc AS TIME(0)) <= lv.GioKetThuc
              AND CAST(i.GioBatDau AS DATE) = CAST(i.GioKetThuc AS DATE)))
        THROW 50001, N'Lịch hẹn nằm ngoài lịch làm việc của bác sĩ.', 1;

    -- BR02: không chồng lấn lịch khác của cùng bác sĩ (trừ khi phòng khám cho phép nhận theo ca)
    IF dbo.fn_ThamSoInt('CHO_PHEP_NHAN_THEO_CA', 0) = 0
       AND EXISTS (
            SELECT 1
            FROM LichHen a
            JOIN @td t ON t.MaLichHen = a.MaLichHen
            JOIN LichHen b ON b.MaBacSi = a.MaBacSi
                          AND b.MaLichHen <> a.MaLichHen
                          AND b.GioBatDau < a.GioKetThuc AND b.GioKetThuc > a.GioBatDau
                          AND b.TrangThai NOT IN (N'Đã hủy', N'Không đến'))
        THROW 50002, N'BR02: bác sĩ đã có lịch hẹn trùng/chồng khung giờ này.', 1;
END;
GO

/* 3.4 Lịch hẹn: BR03 chỉ chuyển trạng thái theo đúng vòng đời */
CREATE OR ALTER TRIGGER trg_LichHen_ChuyenTrangThai ON LichHen AFTER UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF NOT UPDATE(TrangThai) RETURN;
    IF EXISTS (
        SELECT 1
        FROM inserted i JOIN deleted d ON d.MaLichHen = i.MaLichHen
        WHERE i.TrangThai <> d.TrangThai
          AND NOT EXISTS (
              SELECT 1 FROM (VALUES
                  (N'Chờ xác nhận', N'Đã xác nhận'), (N'Chờ xác nhận', N'Đã hủy'),  (N'Chờ xác nhận', N'Không đến'),
                  (N'Đã xác nhận',  N'Đã tiếp nhận'),(N'Đã xác nhận',  N'Đã hủy'),  (N'Đã xác nhận',  N'Không đến'),
                  (N'Đã tiếp nhận', N'Đang khám'),   (N'Đã tiếp nhận', N'Đã hủy'),
                  (N'Đang khám',    N'Hoàn thành')
              ) v(tu, den) WHERE v.tu = d.TrangThai AND v.den = i.TrangThai))
        THROW 50003, N'BR03: chuyển trạng thái lịch hẹn không hợp lệ (đúng vòng đời: Chờ xác nhận > Đã xác nhận > Đã tiếp nhận > Đang khám > Hoàn thành).', 1;
END;
GO

/* 3.5 Lịch hẹn: tự xếp hàng thông báo xác nhận, nhắc 24 giờ / 2 giờ, đổi lịch, hủy lịch */
CREATE OR ALTER TRIGGER trg_LichHen_ThongBao ON LichHen AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @lech INT = dbo.fn_ThamSoInt('MUI_GIO_LECH', 7),
            @h1   INT = dbo.fn_ThamSoInt('GIO_NHAC_LICH_1', 24),
            @h2   INT = dbo.fn_ThamSoInt('GIO_NHAC_LICH_2', 2),
            @bay  DATETIME2 = SYSUTCDATETIME();

    -- (a) Vừa chuyển sang Đã xác nhận: 1 thông báo xác nhận + 2 lần nhắc (không tạo lần nhắc đã quá giờ)
    ;WITH moi AS (
        SELECT i.MaLichHen, i.MaBenhNhan, i.MaBacSi, i.GioBatDau
        FROM inserted i LEFT JOIN deleted d ON d.MaLichHen = i.MaLichHen
        WHERE i.TrangThai = N'Đã xác nhận' AND (d.MaLichHen IS NULL OR d.TrangThai <> N'Đã xác nhận')
    ), nhan AS (
        SELECT m.MaLichHen, m.GioBatDau, bn.MaNguoiDung, u.HoTen AS TenBS,
               CASE WHEN bn.Email IS NOT NULL THEN N'Email' ELSE N'SMS' END AS Kenh,
               CASE WHEN bn.Email IS NOT NULL THEN bn.Email ELSE bn.SoDienThoai END AS DiaChiNhan
        FROM moi m
        JOIN BenhNhan bn ON bn.MaBenhNhan = m.MaBenhNhan
        JOIN BacSi b     ON b.MaBacSi = m.MaBacSi
        JOIN NguoiDung u ON u.MaNguoiDung = b.MaNguoiDung
        WHERE bn.Email IS NOT NULL OR bn.SoDienThoai IS NOT NULL
    )
    INSERT INTO ThongBao(MaNguoiDung, KenhGui, LoaiThongBao, NguoiNhan, TieuDe, NoiDung, MaThamChieu, HenGuiLuc)
    SELECT n.MaNguoiDung, n.Kenh, v.Loai, n.DiaChiNhan, v.TieuDe,
           v.TieuDe + N': khám với BS ' + n.TenBS + N' lúc ' + CONVERT(NVARCHAR(16), n.GioBatDau, 120) + N'.',
           n.MaLichHen, v.Hen
    FROM nhan n
    CROSS APPLY (VALUES
        (N'Xác nhận lịch hẹn', N'Xác nhận lịch khám', @bay),
        (N'Nhắc lịch 24 giờ',  N'Nhắc lịch khám',     DATEADD(HOUR, -(@h1 + @lech), n.GioBatDau)),
        (N'Nhắc lịch 2 giờ',   N'Nhắc lịch khám',     DATEADD(HOUR, -(@h2 + @lech), n.GioBatDau))
    ) v(Loai, TieuDe, Hen)
    WHERE (v.Hen >= @bay OR v.Loai = N'Xác nhận lịch hẹn')
      AND NOT EXISTS (SELECT 1 FROM ThongBao x
                      WHERE x.LoaiThongBao = v.Loai AND x.MaThamChieu = n.MaLichHen AND x.KenhGui = n.Kenh);

    -- (b) Đổi giờ/bác sĩ khi lịch còn hiệu lực: báo đổi lịch + dời giờ các lần nhắc chưa gửi
    INSERT INTO ThongBao(MaNguoiDung, KenhGui, LoaiThongBao, NguoiNhan, TieuDe, NoiDung, MaThamChieu, HenGuiLuc)
    SELECT bn.MaNguoiDung,
           CASE WHEN bn.Email IS NOT NULL THEN N'Email' ELSE N'SMS' END,
           N'Đổi lịch hẹn',
           CASE WHEN bn.Email IS NOT NULL THEN bn.Email ELSE bn.SoDienThoai END,
           N'Lịch khám đã thay đổi',
           N'Lịch khám của bạn đã đổi sang ' + CONVERT(NVARCHAR(16), i.GioBatDau, 120) + N' với BS ' + u.HoTen + N'.',
           i.MaLichHen, @bay
    FROM inserted i
    JOIN deleted d   ON d.MaLichHen = i.MaLichHen
    JOIN BenhNhan bn ON bn.MaBenhNhan = i.MaBenhNhan
    JOIN BacSi b     ON b.MaBacSi = i.MaBacSi
    JOIN NguoiDung u ON u.MaNguoiDung = b.MaNguoiDung
    WHERE i.TrangThai IN (N'Chờ xác nhận', N'Đã xác nhận') AND d.TrangThai = i.TrangThai
      AND (d.GioBatDau <> i.GioBatDau OR d.MaBacSi <> i.MaBacSi)
      AND (bn.Email IS NOT NULL OR bn.SoDienThoai IS NOT NULL);

    UPDATE tb
    SET HenGuiLuc = DATEADD(HOUR, -(CASE tb.LoaiThongBao WHEN N'Nhắc lịch 24 giờ' THEN @h1 ELSE @h2 END + @lech), i.GioBatDau)
    FROM ThongBao tb
    JOIN inserted i ON i.MaLichHen = tb.MaThamChieu
    JOIN deleted d  ON d.MaLichHen = i.MaLichHen
    WHERE tb.TrangThai = N'Chờ gửi' AND tb.LoaiThongBao IN (N'Nhắc lịch 24 giờ', N'Nhắc lịch 2 giờ')
      AND d.GioBatDau <> i.GioBatDau;

    -- (c) Hủy lịch: báo hủy + bỏ các lần nhắc chưa gửi
    INSERT INTO ThongBao(MaNguoiDung, KenhGui, LoaiThongBao, NguoiNhan, TieuDe, NoiDung, MaThamChieu, HenGuiLuc)
    SELECT bn.MaNguoiDung,
           CASE WHEN bn.Email IS NOT NULL THEN N'Email' ELSE N'SMS' END,
           N'Hủy lịch hẹn',
           CASE WHEN bn.Email IS NOT NULL THEN bn.Email ELSE bn.SoDienThoai END,
           N'Lịch khám đã hủy',
           N'Lịch khám lúc ' + CONVERT(NVARCHAR(16), i.GioBatDau, 120) + N' đã được hủy.',
           i.MaLichHen, @bay
    FROM inserted i
    JOIN deleted d   ON d.MaLichHen = i.MaLichHen
    JOIN BenhNhan bn ON bn.MaBenhNhan = i.MaBenhNhan
    WHERE i.TrangThai = N'Đã hủy' AND d.TrangThai <> N'Đã hủy'
      AND (bn.Email IS NOT NULL OR bn.SoDienThoai IS NOT NULL);

    DELETE tb
    FROM ThongBao tb
    JOIN inserted i ON i.MaLichHen = tb.MaThamChieu
    JOIN deleted d  ON d.MaLichHen = i.MaLichHen
    WHERE i.TrangThai = N'Đã hủy' AND d.TrangThai <> N'Đã hủy'
      AND tb.TrangThai = N'Chờ gửi' AND tb.LoaiThongBao IN (N'Nhắc lịch 24 giờ', N'Nhắc lịch 2 giờ');
END;
GO

/* 3.6 Đơn thuốc: BR04 đúng bác sĩ phụ trách, vòng đời trạng thái, BR05 đủ thông tin mới được xác nhận.
       (Hàm lượng không bắt buộc ở mức DB vì có thuốc không có hàm lượng, ví dụ Oresol; ứng dụng nên cảnh báo.) */
CREATE OR ALTER TRIGGER trg_DonThuoc_QuyTac ON DonThuoc AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM inserted i JOIN LuotKham lk ON lk.MaLuotKham = i.MaLuotKham WHERE lk.MaBacSi <> i.MaBacSi)
        THROW 50010, N'BR04: chỉ bác sĩ phụ trách lượt khám mới được lập đơn thuốc cho lượt khám đó.', 1;

    IF NOT UPDATE(TrangThai) RETURN;

    IF EXISTS (
        SELECT 1
        FROM inserted i JOIN deleted d ON d.MaDonThuoc = i.MaDonThuoc
        WHERE i.TrangThai <> d.TrangThai
          AND NOT EXISTS (
              SELECT 1 FROM (VALUES
                  (N'Nháp', N'Đã xác nhận'), (N'Nháp', N'Đã hủy'),
                  (N'Đã xác nhận', N'Đã cấp phát'), (N'Đã xác nhận', N'Đã hủy')
              ) v(tu, den) WHERE v.tu = d.TrangThai AND v.den = i.TrangThai))
        THROW 50011, N'Chuyển trạng thái đơn thuốc không hợp lệ (Nháp > Đã xác nhận > Đã cấp phát | Đã hủy).', 1;

    -- BR05: khi xác nhận phải có ít nhất 1 thuốc và mỗi dòng đủ tên thuốc, số lượng, liều dùng
    IF EXISTS (
        SELECT 1
        FROM inserted i JOIN deleted d ON d.MaDonThuoc = i.MaDonThuoc
        WHERE i.TrangThai = N'Đã xác nhận' AND d.TrangThai <> N'Đã xác nhận'
          AND (NOT EXISTS (SELECT 1 FROM ChiTietDonThuoc c WHERE c.MaDonThuoc = i.MaDonThuoc AND c.TrangThai <> N'Đã hủy')
               OR EXISTS (SELECT 1
                          FROM ChiTietDonThuoc c JOIN Thuoc t ON t.MaThuoc = c.MaThuoc
                          WHERE c.MaDonThuoc = i.MaDonThuoc AND c.TrangThai <> N'Đã hủy'
                            AND (LTRIM(RTRIM(t.TenThuoc)) = N'' OR c.SoLuong <= 0
                                 OR LTRIM(RTRIM(c.LieuMoiLan)) = N''
                                 OR (c.HuongDan IS NULL AND (c.SoLanMoiNgay IS NULL OR c.SoNgayDung IS NULL))))))
        THROW 50012, N'BR05: đơn thuốc chưa đủ thông tin (tên thuốc, số lượng, liều dùng/hướng dẫn) nên chưa thể xác nhận.', 1;
END;
GO

/* 3.7 Chi tiết đơn thuốc: sau khi đơn rời trạng thái Nháp không được thêm/xóa/sửa thuốc, số lượng, giá (BR11) */
CREATE OR ALTER TRIGGER trg_ChiTietDonThuoc_Khoa ON ChiTietDonThuoc AFTER INSERT, UPDATE, DELETE AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @doi TABLE (MaDonThuoc VARCHAR(20));
    INSERT INTO @doi
    SELECT i.MaDonThuoc
    FROM inserted i LEFT JOIN deleted d ON d.MaChiTietDonThuoc = i.MaChiTietDonThuoc
    WHERE d.MaChiTietDonThuoc IS NULL
       OR d.MaThuoc <> i.MaThuoc OR d.SoLuong <> i.SoLuong OR d.DonGia <> i.DonGia
       OR ISNULL(d.LieuMoiLan, N'') <> ISNULL(i.LieuMoiLan, N'');
    INSERT INTO @doi
    SELECT d.MaDonThuoc FROM deleted d
    WHERE NOT EXISTS (SELECT 1 FROM inserted i WHERE i.MaChiTietDonThuoc = d.MaChiTietDonThuoc);

    IF EXISTS (SELECT 1 FROM DonThuoc dt WHERE dt.MaDonThuoc IN (SELECT MaDonThuoc FROM @doi) AND dt.TrangThai <> N'Nháp')
        THROW 50013, N'BR11: đơn thuốc đã xác nhận, không được thêm/xóa/sửa nội dung thuốc. Hãy hủy đơn và lập đơn mới.', 1;
END;
GO

/* 3.8 Hóa đơn: BR09 bệnh nhân của hóa đơn phải là bệnh nhân của lượt khám */
CREATE OR ALTER TRIGGER trg_HoaDon_KhopBenhNhan ON HoaDon AFTER INSERT, UPDATE AS
BEGIN
    SET NOCOUNT ON;
    IF EXISTS (SELECT 1 FROM inserted i JOIN LuotKham lk ON lk.MaLuotKham = i.MaLuotKham WHERE lk.MaBenhNhan <> i.MaBenhNhan)
        THROW 50030, N'BR09: bệnh nhân trên hóa đơn không khớp với bệnh nhân của lượt khám.', 1;
END;
GO

/* ---------------------------------------------------------------
   4. THỦ TỤC NGHIỆP VỤ
   --------------------------------------------------------------- */

/* 4.1 Nhập kho: tạo lô + ghi sổ kho + cộng tồn */
CREATE OR ALTER PROCEDURE sp_NhapKho
    @MaLo VARCHAR(20), @MaThuoc VARCHAR(20), @SoLo NVARCHAR(50), @HanDung DATE,
    @GiaNhap DECIMAL(18,2), @SoLuong INT, @MaTaiKhoan VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM TaiKhoan WHERE MaTaiKhoan = @MaTaiKhoan AND DangHoatDong = 1 AND VaiTro IN (N'Dược sĩ', N'Quản trị'))
        THROW 50040, N'Chỉ dược sĩ hoặc quản trị đang hoạt động mới được nhập kho.', 1;
    IF @SoLuong <= 0 THROW 50044, N'Số lượng nhập phải lớn hơn 0.', 1;
    IF @HanDung <= CAST(SYSDATETIME() AS DATE) THROW 50045, N'Không nhập lô đã hết hạn.', 1;

    BEGIN TRAN;
    INSERT INTO LoThuoc(MaLo, MaThuoc, SoLo, HanDung, GiaNhap, SoLuongNhap, SoLuongCon)
    VALUES (@MaLo, @MaThuoc, @SoLo, @HanDung, @GiaNhap, @SoLuong, @SoLuong);
    INSERT INTO KhoThuoc(MaThuoc, LoaiGiaoDich, MaLo, SoLuong, GhiChu, NguoiThucHien)
    VALUES (@MaThuoc, N'Nhập kho', @MaLo, @SoLuong, N'Nhập lô ' + @SoLo, @MaTaiKhoan);
    UPDATE Thuoc SET SoLuongTon = SoLuongTon + @SoLuong WHERE MaThuoc = @MaThuoc;
    COMMIT;
END;
GO

/* 4.2 Bác sĩ xác nhận đơn thuốc (trigger kiểm BR04, BR05) */
CREATE OR ALTER PROCEDURE sp_XacNhanDonThuoc @MaDonThuoc VARCHAR(20), @MaTaiKhoan VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (
        SELECT 1
        FROM DonThuoc dt
        JOIN BacSi b ON b.MaBacSi = dt.MaBacSi
        JOIN TaiKhoan tk ON tk.MaNguoiDung = b.MaNguoiDung
        WHERE dt.MaDonThuoc = @MaDonThuoc AND dt.DaXoa = 0
          AND tk.MaTaiKhoan = @MaTaiKhoan AND tk.VaiTro = N'Bác sĩ' AND tk.DangHoatDong = 1)
        THROW 50046, N'BR04: chỉ bác sĩ kê đơn (tài khoản đang hoạt động) mới được xác nhận đơn thuốc này.', 1;

    UPDATE DonThuoc SET TrangThai = N'Đã xác nhận', XacNhanLuc = SYSUTCDATETIME() WHERE MaDonThuoc = @MaDonThuoc;
END;
GO

/* 4.3 Dược sĩ cấp phát thuốc: FEFO, kiểm tồn (BR06), kiểm hạn (BR07), trừ tồn ngay (BR08), ghi sổ kho.
       Cấp phát đủ cả đơn hoặc không cấp phát gì. */
CREATE OR ALTER PROCEDURE sp_CapPhatThuoc @MaDonThuoc VARCHAR(20), @MaTaiKhoan VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM TaiKhoan WHERE MaTaiKhoan = @MaTaiKhoan AND DangHoatDong = 1 AND VaiTro = N'Dược sĩ')
        THROW 50040, N'Chỉ dược sĩ đang hoạt động mới được cấp phát thuốc.', 1;

    BEGIN TRAN;
    DECLARE @tt NVARCHAR(20);
    SELECT @tt = TrangThai FROM DonThuoc WITH (UPDLOCK, HOLDLOCK) WHERE MaDonThuoc = @MaDonThuoc AND DaXoa = 0;
    IF @tt IS NULL THROW 50041, N'Không tìm thấy đơn thuốc.', 1;
    IF @tt <> N'Đã xác nhận' THROW 50042, N'Chỉ cấp phát đơn thuốc đã được bác sĩ xác nhận và chưa cấp phát.', 1;

    DECLARE @homNay DATE = CAST(SYSDATETIME() AS DATE);
    DECLARE @ct VARCHAR(20), @thuoc VARCHAR(20), @conLai INT, @lo VARCHAR(20), @ton INT, @lay INT;

    DECLARE cur CURSOR LOCAL FAST_FORWARD FOR
        SELECT MaChiTietDonThuoc, MaThuoc, SoLuong - SoLuongDaXuat
        FROM ChiTietDonThuoc
        WHERE MaDonThuoc = @MaDonThuoc AND TrangThai IN (N'Chưa xuất', N'Đã xuất một phần')
        ORDER BY MaChiTietDonThuoc;
    OPEN cur;
    FETCH NEXT FROM cur INTO @ct, @thuoc, @conLai;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        WHILE @conLai > 0
        BEGIN
            SET @lo = NULL;
            SELECT TOP (1) @lo = MaLo, @ton = SoLuongCon
            FROM LoThuoc WITH (UPDLOCK, HOLDLOCK)
            WHERE MaThuoc = @thuoc AND SoLuongCon > 0 AND HanDung >= @homNay      -- BR07: bỏ qua lô hết hạn
            ORDER BY HanDung, MaLo;                                              -- FEFO
            IF @lo IS NULL
                THROW 50043, N'BR06/BR07: không đủ tồn kho còn hạn dùng để cấp phát đơn này.', 1;

            SET @lay = CASE WHEN @ton < @conLai THEN @ton ELSE @conLai END;
            UPDATE LoThuoc SET SoLuongCon = SoLuongCon - @lay WHERE MaLo = @lo;
            UPDATE Thuoc   SET SoLuongTon = SoLuongTon - @lay WHERE MaThuoc = @thuoc;          -- BR08
            INSERT INTO KhoThuoc(MaThuoc, LoaiGiaoDich, MaLo, SoLuong, MaChiTietDonThuoc, NguoiThucHien)
            VALUES (@thuoc, N'Xuất thuốc', @lo, -@lay, @ct, @MaTaiKhoan);
            SET @conLai = @conLai - @lay;
        END;
        UPDATE ChiTietDonThuoc SET SoLuongDaXuat = SoLuong, TrangThai = N'Đã xuất đủ' WHERE MaChiTietDonThuoc = @ct;
        FETCH NEXT FROM cur INTO @ct, @thuoc, @conLai;
    END;
    CLOSE cur; DEALLOCATE cur;

    UPDATE DonThuoc SET TrangThai = N'Đã cấp phát' WHERE MaDonThuoc = @MaDonThuoc;
    COMMIT;
END;
GO

/* 4.4 Lập hóa đơn từ một lượt khám: tiền khám + dịch vụ cận lâm sàng + thuốc ĐÃ CẤP PHÁT */
CREATE OR ALTER PROCEDURE sp_LapHoaDon
    @MaHoaDon VARCHAR(14), @MaLuotKham VARCHAR(20), @MaTaiKhoan VARCHAR(20),
    @GiamGia DECIMAL(18,2) = 0, @LyDoGiamGia NVARCHAR(255) = NULL, @NguoiDuyetGiamGia VARCHAR(20) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM TaiKhoan WHERE MaTaiKhoan = @MaTaiKhoan AND DangHoatDong = 1 AND VaiTro IN (N'Lễ tân', N'Quản trị'))
        THROW 50050, N'Chỉ lễ tân hoặc quản trị đang hoạt động mới được lập hóa đơn.', 1;
    IF @GiamGia > 0 AND NOT EXISTS (SELECT 1 FROM TaiKhoan WHERE MaTaiKhoan = @NguoiDuyetGiamGia AND DangHoatDong = 1 AND VaiTro = N'Quản trị')
        THROW 50051, N'Giảm giá phải do quản trị duyệt.', 1;

    DECLARE @bn VARCHAR(20), @bs VARCHAR(20), @ttLuot NVARCHAR(20);
    SELECT @bn = MaBenhNhan, @bs = MaBacSi, @ttLuot = TrangThai FROM LuotKham WHERE MaLuotKham = @MaLuotKham AND DaXoa = 0;
    IF @bn IS NULL THROW 50052, N'Không tìm thấy lượt khám.', 1;
    IF @ttLuot = N'Đang mở' THROW 50053, N'Lượt khám chưa được bác sĩ ký, chưa thể lập hóa đơn.', 1;
    IF EXISTS (SELECT 1 FROM DonThuoc WHERE MaLuotKham = @MaLuotKham AND DaXoa = 0 AND TrangThai IN (N'Nháp', N'Đã xác nhận'))
        THROW 50054, N'Còn đơn thuốc chưa cấp phát hoặc chưa hủy; tiền thuốc chỉ tính theo thuốc đã cấp phát.', 1;

    DECLARE @tienKham DECIMAL(18,2), @tienDV DECIMAL(18,2), @tienThuoc DECIMAL(18,2);
    SELECT @tienKham = COALESCE(b.PhiKham, ck.PhiKham)
    FROM BacSi b JOIN ChuyenKhoa ck ON ck.MaChuyenKhoa = b.MaChuyenKhoa WHERE b.MaBacSi = @bs;
    SELECT @tienDV = ISNULL(SUM(dv.DonGia), 0)
    FROM ChiDinhCanLamSang cd JOIN DichVu dv ON dv.MaDichVu = cd.MaDichVu
    WHERE cd.MaLuotKham = @MaLuotKham AND cd.TrangThai <> N'Đã hủy';
    SELECT @tienThuoc = ISNULL(SUM(ct.DonGia * ct.SoLuongDaXuat), 0)
    FROM DonThuoc dt JOIN ChiTietDonThuoc ct ON ct.MaDonThuoc = dt.MaDonThuoc
    WHERE dt.MaLuotKham = @MaLuotKham AND dt.TrangThai = N'Đã cấp phát';

    DECLARE @tam DECIMAL(18,2) = @tienKham + @tienDV + @tienThuoc;

    BEGIN TRAN;
    INSERT INTO HoaDon(MaHoaDon, SoHoaDon, MaBenhNhan, MaLuotKham, MaBacSi, TienKham, TienThuoc, TienDichVu,
                       TamTinh, GiamGia, NguoiDuyetGiamGia, LyDoGiamGia, Thue, TongTien, DaThanhToan)
    VALUES (@MaHoaDon, @MaHoaDon, @bn, @MaLuotKham, @bs, @tienKham, @tienThuoc, @tienDV,
            @tam, @GiamGia, CASE WHEN @GiamGia > 0 THEN @NguoiDuyetGiamGia END, @LyDoGiamGia, 0, @tam - @GiamGia, 0);

    INSERT INTO ChiTietHoaDon(MaChiTietHoaDon, MaHoaDon, LoaiKhoan, MaDichVu, MaThuoc, DienGiai, SoLuong, DonGia)
    SELECT @MaHoaDon + N'-K', @MaHoaDon, N'Khác', NULL, NULL, N'Tiền khám', 1, @tienKham WHERE @tienKham > 0;

    INSERT INTO ChiTietHoaDon(MaChiTietHoaDon, MaHoaDon, LoaiKhoan, MaDichVu, MaThuoc, DienGiai, SoLuong, DonGia)
    SELECT @MaHoaDon + N'-D' + CAST(ROW_NUMBER() OVER (ORDER BY cd.MaChiDinh) AS NVARCHAR(3)),
           @MaHoaDon, N'Dịch vụ', dv.MaDichVu, NULL, dv.TenDichVu, 1, dv.DonGia
    FROM ChiDinhCanLamSang cd JOIN DichVu dv ON dv.MaDichVu = cd.MaDichVu
    WHERE cd.MaLuotKham = @MaLuotKham AND cd.TrangThai <> N'Đã hủy';

    INSERT INTO ChiTietHoaDon(MaChiTietHoaDon, MaHoaDon, LoaiKhoan, MaDichVu, MaThuoc, DienGiai, SoLuong, DonGia)
    SELECT @MaHoaDon + N'-T' + CAST(ROW_NUMBER() OVER (ORDER BY ct.MaChiTietDonThuoc) AS NVARCHAR(3)),
           @MaHoaDon, N'Thuốc', NULL, ct.MaThuoc, t.TenThuoc, ct.SoLuongDaXuat, ct.DonGia
    FROM DonThuoc dt
    JOIN ChiTietDonThuoc ct ON ct.MaDonThuoc = dt.MaDonThuoc AND ct.SoLuongDaXuat > 0
    JOIN Thuoc t ON t.MaThuoc = ct.MaThuoc
    WHERE dt.MaLuotKham = @MaLuotKham AND dt.TrangThai = N'Đã cấp phát';
    COMMIT;
END;
GO

/* 4.5 Ghi nhận thanh toán: cộng DaThanhToan, đổi trạng thái hóa đơn (BR10); idempotent theo @KhoaChongTrung */
CREATE OR ALTER PROCEDURE sp_GhiNhanThanhToan
    @MaThanhToan VARCHAR(20), @MaHoaDon VARCHAR(20), @SoTien DECIMAL(18,2), @HinhThuc NVARCHAR(20),
    @MaTaiKhoan VARCHAR(20), @MaThamChieu NVARCHAR(100) = NULL, @KhoaChongTrung NVARCHAR(64) = NULL
AS
BEGIN
    SET NOCOUNT ON; SET XACT_ABORT ON;
    IF NOT EXISTS (SELECT 1 FROM TaiKhoan WHERE MaTaiKhoan = @MaTaiKhoan AND DangHoatDong = 1 AND VaiTro IN (N'Lễ tân', N'Quản trị'))
        THROW 50060, N'Chỉ lễ tân hoặc quản trị đang hoạt động mới được thu tiền.', 1;
    IF @KhoaChongTrung IS NOT NULL AND EXISTS (SELECT 1 FROM ThanhToan WHERE KhoaChongTrung = @KhoaChongTrung) RETURN;  -- gửi lại cùng một yêu cầu: bỏ qua

    BEGIN TRAN;
    DECLARE @tong DECIMAL(18,2), @da DECIMAL(18,2), @tt NVARCHAR(30);
    SELECT @tong = TongTien, @da = DaThanhToan, @tt = TrangThai
    FROM HoaDon WITH (UPDLOCK, HOLDLOCK) WHERE MaHoaDon = @MaHoaDon AND DaXoa = 0;
    IF @tong IS NULL THROW 50061, N'Không tìm thấy hóa đơn.', 1;
    IF @tt IN (N'Đã hủy', N'Đã hoàn tiền', N'Đã thanh toán') THROW 50062, N'Hóa đơn không còn ở trạng thái cần thu tiền.', 1;
    IF @SoTien <= 0 OR @SoTien > @tong - @da THROW 50063, N'Số tiền thu vượt quá số còn phải trả.', 1;

    INSERT INTO ThanhToan(MaThanhToan, MaHoaDon, LoaiGiaoDich, SoTien, HinhThuc, TrangThai, MaThamChieu, KhoaChongTrung, NguoiThu)
    VALUES (@MaThanhToan, @MaHoaDon, N'Thu', @SoTien, @HinhThuc, N'Thành công', @MaThamChieu, @KhoaChongTrung, @MaTaiKhoan);

    UPDATE HoaDon
    SET DaThanhToan = @da + @SoTien,
        TrangThai   = CASE WHEN @da + @SoTien = @tong THEN N'Đã thanh toán' ELSE N'Thanh toán một phần' END
    WHERE MaHoaDon = @MaHoaDon;
    COMMIT;
END;
GO

/* ---------------------------------------------------------------
   5. VIEW BÁO CÁO VÀ TIỆN ÍCH
   Doanh thu chỉ tính hóa đơn Đã thanh toán (BR10), tính theo NgayLap.
   --------------------------------------------------------------- */
CREATE OR ALTER VIEW [Doanh thu bác sĩ theo ngày] AS
SELECT  b.MaBacSi                    AS [Mã bác sĩ],
        u.HoTen                      AS [Tên bác sĩ],
        CAST(h.NgayLap AS DATE)      AS [Ngày],
        COUNT(*)                     AS [Số hóa đơn],
        SUM(h.TongTien)              AS [Tổng doanh thu],
        SUM(h.DaThanhToan)           AS [Đã thu]
FROM HoaDon h
JOIN BacSi b     ON b.MaBacSi = h.MaBacSi
JOIN NguoiDung u ON u.MaNguoiDung = b.MaNguoiDung
WHERE h.DaXoa = 0 AND h.TrangThai = N'Đã thanh toán'
GROUP BY b.MaBacSi, u.HoTen, CAST(h.NgayLap AS DATE);
GO

CREATE OR ALTER VIEW [Doanh thu theo ngày] AS
SELECT  CAST(NgayLap AS DATE) AS [Ngày],
        COUNT(*)              AS [Số hóa đơn],
        SUM(TienKham)         AS [Tiền khám],
        SUM(TienThuoc)        AS [Tiền thuốc],
        SUM(TienDichVu)       AS [Tiền dịch vụ],
        SUM(GiamGia)          AS [Giảm giá],
        SUM(TongTien)         AS [Tổng doanh thu]
FROM HoaDon
WHERE DaXoa = 0 AND TrangThai = N'Đã thanh toán'
GROUP BY CAST(NgayLap AS DATE);
GO

CREATE OR ALTER VIEW [Doanh thu theo tháng] AS
SELECT  YEAR(NgayLap) AS [Năm], MONTH(NgayLap) AS [Tháng],
        COUNT(*) AS [Số hóa đơn], SUM(TienKham) AS [Tiền khám], SUM(TienThuoc) AS [Tiền thuốc],
        SUM(TienDichVu) AS [Tiền dịch vụ], SUM(GiamGia) AS [Giảm giá], SUM(TongTien) AS [Tổng doanh thu]
FROM HoaDon
WHERE DaXoa = 0 AND TrangThai = N'Đã thanh toán'
GROUP BY YEAR(NgayLap), MONTH(NgayLap);
GO

CREATE OR ALTER VIEW [Doanh thu theo quý] AS
SELECT  YEAR(NgayLap) AS [Năm], DATEPART(QUARTER, NgayLap) AS [Quý],
        COUNT(*) AS [Số hóa đơn], SUM(TienKham) AS [Tiền khám], SUM(TienThuoc) AS [Tiền thuốc],
        SUM(TienDichVu) AS [Tiền dịch vụ], SUM(GiamGia) AS [Giảm giá], SUM(TongTien) AS [Tổng doanh thu]
FROM HoaDon
WHERE DaXoa = 0 AND TrangThai = N'Đã thanh toán'
GROUP BY YEAR(NgayLap), DATEPART(QUARTER, NgayLap);
GO

CREATE OR ALTER VIEW [Doanh thu theo năm] AS
SELECT  YEAR(NgayLap) AS [Năm],
        COUNT(*) AS [Số hóa đơn], SUM(TienKham) AS [Tiền khám], SUM(TienThuoc) AS [Tiền thuốc],
        SUM(TienDichVu) AS [Tiền dịch vụ], SUM(GiamGia) AS [Giảm giá], SUM(TongTien) AS [Tổng doanh thu]
FROM HoaDon
WHERE DaXoa = 0 AND TrangThai = N'Đã thanh toán'
GROUP BY YEAR(NgayLap);
GO

/* Báo cáo mẫu của đề: Bác sĩ | Số lượt khám | Doanh thu tiền khám | Doanh thu dịch vụ & thuốc | Tổng doanh thu */
CREATE OR ALTER VIEW [Doanh thu theo bác sĩ] AS
SELECT  YEAR(h.NgayLap) AS [Năm], MONTH(h.NgayLap) AS [Tháng],
        b.MaBacSi AS [Mã bác sĩ], u.HoTen AS [Bác sĩ], ck.TenChuyenKhoa AS [Chuyên khoa],
        COUNT(DISTINCT h.MaLuotKham)      AS [Số lượt khám],
        SUM(h.TienKham)                   AS [Doanh thu tiền khám],
        SUM(h.TienThuoc + h.TienDichVu)   AS [Doanh thu dịch vụ và thuốc],
        SUM(h.GiamGia)                    AS [Giảm giá],
        SUM(h.TongTien)                   AS [Tổng doanh thu]
FROM HoaDon h
JOIN BacSi b       ON b.MaBacSi = h.MaBacSi
JOIN NguoiDung u   ON u.MaNguoiDung = b.MaNguoiDung
JOIN ChuyenKhoa ck ON ck.MaChuyenKhoa = b.MaChuyenKhoa
WHERE h.DaXoa = 0 AND h.TrangThai = N'Đã thanh toán'
GROUP BY YEAR(h.NgayLap), MONTH(h.NgayLap), b.MaBacSi, u.HoTen, ck.TenChuyenKhoa;
GO

CREATE OR ALTER VIEW [Doanh thu theo chuyên khoa] AS
SELECT  YEAR(h.NgayLap) AS [Năm], MONTH(h.NgayLap) AS [Tháng],
        ck.MaChuyenKhoa AS [Mã chuyên khoa], ck.TenChuyenKhoa AS [Chuyên khoa],
        COUNT(DISTINCT h.MaLuotKham) AS [Số lượt khám],
        SUM(h.TongTien)              AS [Tổng doanh thu]
FROM HoaDon h
JOIN BacSi b       ON b.MaBacSi = h.MaBacSi
JOIN ChuyenKhoa ck ON ck.MaChuyenKhoa = b.MaChuyenKhoa
WHERE h.DaXoa = 0 AND h.TrangThai = N'Đã thanh toán'
GROUP BY YEAR(h.NgayLap), MONTH(h.NgayLap), ck.MaChuyenKhoa, ck.TenChuyenKhoa;
GO

/* Cơ cấu doanh thu theo nguồn (tỷ lệ % trên tổng trước giảm giá) */
CREATE OR ALTER VIEW [Cơ cấu doanh thu] AS
SELECT  YEAR(NgayLap) AS [Năm], MONTH(NgayLap) AS [Tháng],
        SUM(TienKham)   AS [Tiền khám],
        SUM(TienThuoc)  AS [Tiền thuốc],
        SUM(TienDichVu) AS [Tiền dịch vụ],
        CAST(100.0 * SUM(TienKham)   / NULLIF(SUM(TamTinh), 0) AS DECIMAL(5,2)) AS [% tiền khám],
        CAST(100.0 * SUM(TienThuoc)  / NULLIF(SUM(TamTinh), 0) AS DECIMAL(5,2)) AS [% tiền thuốc],
        CAST(100.0 * SUM(TienDichVu) / NULLIF(SUM(TamTinh), 0) AS DECIMAL(5,2)) AS [% tiền dịch vụ]
FROM HoaDon
WHERE DaXoa = 0 AND TrangThai = N'Đã thanh toán'
GROUP BY YEAR(NgayLap), MONTH(NgayLap);
GO

/* Thuốc tiêu thụ nhiều nhất theo tháng (Xếp hạng 1 = nhiều nhất) */
CREATE OR ALTER VIEW [Thuốc dùng nhiều nhất] AS
SELECT  YEAR(k.ThucHienLuc) AS [Năm], MONTH(k.ThucHienLuc) AS [Tháng],
        t.MaThuoc AS [Mã thuốc], t.TenThuoc AS [Tên thuốc],
        SUM(-k.SoLuong)                  AS [Số lượng xuất],
        SUM(-k.SoLuong * ct.DonGia)      AS [Giá trị xuất],
        RANK() OVER (PARTITION BY YEAR(k.ThucHienLuc), MONTH(k.ThucHienLuc) ORDER BY SUM(-k.SoLuong) DESC) AS [Xếp hạng]
FROM KhoThuoc k
JOIN Thuoc t ON t.MaThuoc = k.MaThuoc
LEFT JOIN ChiTietDonThuoc ct ON ct.MaChiTietDonThuoc = k.MaChiTietDonThuoc
WHERE k.LoaiGiaoDich = N'Xuất thuốc'
GROUP BY YEAR(k.ThucHienLuc), MONTH(k.ThucHienLuc), t.MaThuoc, t.TenThuoc;
GO

/* Lô thuốc cận hạn hoặc đã hết hạn còn tồn (ngưỡng ngày lấy từ NGAY_CANH_BAO_CAN_HAN) */
CREATE OR ALTER VIEW [Thuốc cận hạn] AS
SELECT  l.MaLo AS [Mã lô], l.MaThuoc AS [Mã thuốc], t.TenThuoc AS [Tên thuốc], l.SoLo AS [Số lô],
        l.HanDung AS [Hạn dùng],
        DATEDIFF(DAY, CAST(SYSDATETIME() AS DATE), l.HanDung) AS [Số ngày còn lại],
        l.SoLuongCon AS [Số lượng còn],
        CASE WHEN l.HanDung < CAST(SYSDATETIME() AS DATE) THEN N'Đã hết hạn' ELSE N'Sắp hết hạn' END AS [Tình trạng]
FROM LoThuoc l
JOIN Thuoc t ON t.MaThuoc = l.MaThuoc
WHERE l.SoLuongCon > 0 AND t.DaXoa = 0
  AND l.HanDung <= DATEADD(DAY, dbo.fn_ThamSoInt('NGAY_CANH_BAO_CAN_HAN', 30), CAST(SYSDATETIME() AS DATE));
GO

/* Đối chiếu tồn ghi nhận (Thuoc) với tổng các lô; chênh lệch khác 0 là có lỗi dữ liệu */
CREATE OR ALTER VIEW [Đối chiếu tồn kho] AS
SELECT  t.MaThuoc AS [Mã thuốc], t.TenThuoc AS [Tên thuốc],
        t.SoLuongTon AS [Tồn ghi nhận],
        ISNULL(l.Con, 0) AS [Tồn theo lô],
        t.SoLuongTon - ISNULL(l.Con, 0) AS [Chênh lệch],
        ISNULL(l.HetHan, 0) AS [Tồn đã hết hạn],
        ISNULL(l.Con, 0) - ISNULL(l.HetHan, 0) AS [Tồn khả dụng]
FROM Thuoc t
LEFT JOIN (SELECT MaThuoc, SUM(SoLuongCon) AS Con,
                  SUM(CASE WHEN HanDung < CAST(SYSDATETIME() AS DATE) THEN SoLuongCon ELSE 0 END) AS HetHan
           FROM LoThuoc GROUP BY MaThuoc) l ON l.MaThuoc = t.MaThuoc
WHERE t.DaXoa = 0;
GO

/* Tỷ lệ trạng thái lịch hẹn theo tháng */
CREATE OR ALTER VIEW [Thống kê lịch hẹn] AS
SELECT  YEAR(GioBatDau) AS [Năm], MONTH(GioBatDau) AS [Tháng],
        COUNT(*) AS [Tổng lịch hẹn],
        SUM(CASE WHEN TrangThai = N'Hoàn thành'  THEN 1 ELSE 0 END) AS [Hoàn thành],
        SUM(CASE WHEN TrangThai = N'Đã hủy'      THEN 1 ELSE 0 END) AS [Đã hủy],
        SUM(CASE WHEN TrangThai = N'Không đến'   THEN 1 ELSE 0 END) AS [Không đến],
        CAST(100.0 * SUM(CASE WHEN TrangThai = N'Hoàn thành' THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS DECIMAL(5,2)) AS [% hoàn thành],
        CAST(100.0 * SUM(CASE WHEN TrangThai = N'Đã hủy'     THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS DECIMAL(5,2)) AS [% đã hủy],
        CAST(100.0 * SUM(CASE WHEN TrangThai = N'Không đến'  THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0) AS DECIMAL(5,2)) AS [% không đến]
FROM LichHen
GROUP BY YEAR(GioBatDau), MONTH(GioBatDau);
GO

/* Lưu lượng bệnh nhân: lần khám đầu tiên của bệnh nhân = bệnh nhân mới, các lần sau = tái khám */
CREATE OR ALTER VIEW [Lưu lượng bệnh nhân] AS
WITH l AS (
    SELECT MaBenhNhan, NgayKham,
           ROW_NUMBER() OVER (PARTITION BY MaBenhNhan ORDER BY NgayKham, MaLuotKham) AS rn
    FROM LuotKham WHERE DaXoa = 0
)
SELECT  YEAR(NgayKham) AS [Năm], MONTH(NgayKham) AS [Tháng],
        COUNT(*) AS [Tổng lượt khám],
        SUM(CASE WHEN rn = 1 THEN 1 ELSE 0 END) AS [Bệnh nhân mới],
        SUM(CASE WHEN rn > 1 THEN 1 ELSE 0 END) AS [Bệnh nhân tái khám]
FROM l
GROUP BY YEAR(NgayKham), MONTH(NgayKham);
GO

/* Cảnh báo kê thuốc người bệnh dị ứng (khớp theo mã thuốc hoặc hoạt chất) */
CREATE OR ALTER VIEW [Cảnh báo dị ứng đơn thuốc] AS
SELECT  dt.MaDonThuoc AS [Mã đơn thuốc], lk.MaBenhNhan AS [Mã bệnh nhân], bn.HoTen AS [Bệnh nhân],
        t.MaThuoc AS [Mã thuốc], t.TenThuoc AS [Tên thuốc],
        ts.MoTa AS [Tiền sử dị ứng], ts.MucDo AS [Mức độ]
FROM DonThuoc dt
JOIN LuotKham lk ON lk.MaLuotKham = dt.MaLuotKham
JOIN BenhNhan bn ON bn.MaBenhNhan = lk.MaBenhNhan
JOIN ChiTietDonThuoc ct ON ct.MaDonThuoc = dt.MaDonThuoc AND ct.TrangThai <> N'Đã hủy'
JOIN Thuoc t ON t.MaThuoc = ct.MaThuoc
JOIN TienSuBenhLy ts ON ts.MaBenhNhan = lk.MaBenhNhan AND ts.Loai = N'Dị ứng thuốc' AND ts.DaXoa = 0
                    AND (ts.MaThuoc = t.MaThuoc OR (ts.HoatChat IS NOT NULL AND ts.HoatChat = t.HoatChat))
WHERE dt.DaXoa = 0;
GO

/* Mẫu đơn thuốc in ra: mỗi dòng một thuốc, lọc theo [Mã đơn thuốc] */
CREATE OR ALTER VIEW [Mẫu đơn thuốc] AS
SELECT  dt.MaDonThuoc AS [Mã đơn thuốc], lk.MaBenhNhan AS [Mã bệnh nhân], CAST(dt.KeLuc AS DATE) AS [Ngày kê],
        bn.HoTen AS [Họ và tên], bn.NgaySinh AS [Ngày sinh], bn.GioiTinh AS [Giới tính],
        bn.SoDienThoai AS [Số điện thoại], bn.DiaChi AS [Địa chỉ],
        ub.HoTen AS [Bác sĩ kê đơn], lk.TrieuChung AS [Triệu chứng lâm sàng], lk.ChanDoan AS [Chẩn đoán bệnh],
        ROW_NUMBER() OVER (PARTITION BY dt.MaDonThuoc ORDER BY ct.MaChiTietDonThuoc) AS [STT],
        t.TenThuoc AS [Tên thuốc], t.HoatChat AS [Hoạt chất], t.HamLuong AS [Hàm lượng], t.DangBaoChe AS [Dạng bào chế],
        ct.SoLuong AS [Số lượng], t.DonViTinh AS [Đơn vị], ct.LieuMoiLan AS [Liều mỗi lần],
        ct.SoLanMoiNgay AS [Số lần mỗi ngày], ct.SoNgayDung AS [Số ngày dùng], ct.DuongDung AS [Đường dùng],
        ct.HuongDan AS [Hướng dẫn], lk.HuongDieuTri AS [Lời dặn của bác sĩ], lk.NgayTaiKham AS [Ngày tái khám]
FROM DonThuoc dt
JOIN LuotKham lk ON lk.MaLuotKham = dt.MaLuotKham
JOIN BenhNhan bn ON bn.MaBenhNhan = lk.MaBenhNhan
JOIN BacSi b ON b.MaBacSi = dt.MaBacSi
JOIN NguoiDung ub ON ub.MaNguoiDung = b.MaNguoiDung
JOIN ChiTietDonThuoc ct ON ct.MaDonThuoc = dt.MaDonThuoc AND ct.TrangThai <> N'Đã hủy'
JOIN Thuoc t ON t.MaThuoc = ct.MaThuoc
WHERE dt.DaXoa = 0;
GO

/* ---------------------------------------------------------------
   6. DỮ LIỆU MẪU (> 2.000 bản ghi). Chỉ chạy khi chưa có BN000001 / LH000001.
   - Người dùng/tài khoản: chỉ tạo 8 bác sĩ (NguoiDung, không có tài khoản đăng nhập) và 3 tài khoản hệ thống
     TK900 (Dược sĩ), TK901 (Lễ tân), TK902 (Quản trị) để khóa ngoại của sổ kho/thanh toán hợp lệ.
     3 tài khoản này ĐANG TẮT (DangHoatDong = 0) và mật khẩu là chuỗi giữ chỗ, không đăng nhập được;
     tài khoản thật phải tạo bằng chương trình của ứng dụng (băm mật khẩu đúng thuật toán của API).
   - Tồn của 5 thuốc T001-T005 trong file gốc được tính lại theo tổng các lô mẫu để sổ kho khớp.
   - Giờ hẹn dùng giờ địa phương của máy chủ SQL.
   --------------------------------------------------------------- */
SET NOCOUNT ON;
DECLARE @homNay DATE = CAST(SYSDATETIME() AS DATE);
DECLARE @bay DATETIME2(0) = SYSDATETIME();
DECLARE @thu2 DATE = DATEADD(DAY, -(DATEDIFF(DAY, '19000101', @homNay) % 7), @homNay);
DECLARE @batDau DATE = DATEADD(DAY, -35, @thu2);       -- thứ hai của 5 tuần trước

IF EXISTS (SELECT 1 FROM BenhNhan WHERE MaBenhNhan = 'BN000001')
   OR EXISTS (SELECT 1 FROM LichHen WHERE MaLichHen = 'LH000001')
    PRINT N'Đã có dữ liệu mẫu, bỏ qua mục 6.';
ELSE
BEGIN
    BEGIN TRY
        BEGIN TRAN;
        DISABLE TRIGGER trg_LichHen_ThongBao ON LichHen;
        DISABLE TRIGGER trg_ChiTietDonThuoc_Khoa ON ChiTietDonThuoc;

        -- 6.1 Người dùng: 8 bác sĩ + 3 người dùng hệ thống
        INSERT INTO NguoiDung(MaNguoiDung, HoTen, Email, SoDienThoai)
        SELECT v.Ma, v.Ten, v.Email, v.Sdt
        FROM (VALUES
            ('ND001', N'Nguyễn Văn An',     N'bs001@phongkham.example', N'0901000001'),
            ('ND002', N'Trần Thị Bình',     N'bs002@phongkham.example', N'0901000002'),
            ('ND003', N'Lê Minh Châu',      N'bs003@phongkham.example', N'0901000003'),
            ('ND004', N'Phạm Quốc Dũng',    N'bs004@phongkham.example', N'0901000004'),
            ('ND005', N'Hoàng Thu Hà',      N'bs005@phongkham.example', N'0901000005'),
            ('ND006', N'Vũ Đức Huy',        N'bs006@phongkham.example', N'0901000006'),
            ('ND007', N'Đặng Thanh Lan',    N'bs007@phongkham.example', N'0901000007'),
            ('ND008', N'Bùi Anh Khoa',      N'bs008@phongkham.example', N'0901000008'),
            ('ND900', N'Dược sĩ hệ thống (mẫu)',  N'duocsi.mau@phongkham.example', NULL),
            ('ND901', N'Lễ tân hệ thống (mẫu)',   N'letan.mau@phongkham.example',  NULL),
            ('ND902', N'Quản trị hệ thống (mẫu)', N'quantri.mau@phongkham.example', NULL)
        ) v(Ma, Ten, Email, Sdt)
        WHERE NOT EXISTS (SELECT 1 FROM NguoiDung x WHERE x.MaNguoiDung = v.Ma);

        INSERT INTO TaiKhoan(MaTaiKhoan, MaNguoiDung, VaiTro, MatKhauBam, DangHoatDong)
        SELECT v.Ma, v.Nd, v.VaiTro, N'!KHONG-DANG-NHAP-DUOC', 0
        FROM (VALUES ('TK900', 'ND900', N'Dược sĩ'), ('TK901', 'ND901', N'Lễ tân'), ('TK902', 'ND902', N'Quản trị')) v(Ma, Nd, VaiTro)
        WHERE NOT EXISTS (SELECT 1 FROM TaiKhoan x WHERE x.MaTaiKhoan = v.Ma);

        -- 6.2 Chuyên khoa, bác sĩ, lịch làm việc (Thứ 2-6; ca sáng 08:00-12:00, ca chiều 13:30-17:30; 30 phút/lượt)
        INSERT INTO ChuyenKhoa(MaChuyenKhoa, TenChuyenKhoa, PhiKham)
        SELECT v.Ma, v.Ten, v.Phi
        FROM (VALUES
            ('CK001', N'Nội tổng quát', 150000), ('CK002', N'Nhi khoa', 180000), ('CK003', N'Tai mũi họng', 200000),
            ('CK004', N'Da liễu', 220000), ('CK005', N'Tim mạch', 300000), ('CK006', N'Răng hàm mặt', 200000)
        ) v(Ma, Ten, Phi)
        WHERE NOT EXISTS (SELECT 1 FROM ChuyenKhoa x WHERE x.MaChuyenKhoa = v.Ma);

        INSERT INTO BacSi(MaBacSi, MaNguoiDung, MaChuyenKhoa, HocHamHocVi, SoChungChiHanhNghe, PhiKham)
        SELECT v.Ma, v.Nd, v.Ck, v.Hv, v.Cc, v.Phi
        FROM (VALUES
            ('BS001', 'ND001', 'CK001', N'BSCKI',   N'CCHN-000001', NULL),
            ('BS002', 'ND002', 'CK001', N'ThS.BS',  N'CCHN-000002', NULL),
            ('BS003', 'ND003', 'CK002', N'BSCKII',  N'CCHN-000003', NULL),
            ('BS004', 'ND004', 'CK003', N'BSCKI',   N'CCHN-000004', NULL),
            ('BS005', 'ND005', 'CK005', N'TS.BS',   N'CCHN-000005', 350000),
            ('BS006', 'ND006', 'CK004', N'ThS.BS',  N'CCHN-000006', NULL),
            ('BS007', 'ND007', 'CK006', N'BSCKI',   N'CCHN-000007', NULL),
            ('BS008', 'ND008', 'CK001', N'BS',      N'CCHN-000008', NULL)
        ) v(Ma, Nd, Ck, Hv, Cc, Phi)
        WHERE NOT EXISTS (SELECT 1 FROM BacSi x WHERE x.MaBacSi = v.Ma);

        INSERT INTO LichLamViec(MaLichLamViec, MaBacSi, Thu, GioBatDau, GioKetThuc, SoPhutMoiLuot)
        SELECT 'LV' + b.MaBacSi + '-' + CAST(t.Thu AS VARCHAR(1)) + s.K, b.MaBacSi, t.Thu, s.Gb, s.Gk, 30
        FROM BacSi b
        CROSS JOIN (VALUES (2), (3), (4), (5), (6)) t(Thu)
        CROSS JOIN (VALUES ('S', CAST('08:00' AS TIME(0)), CAST('12:00' AS TIME(0))),
                           ('C', CAST('13:30' AS TIME(0)), CAST('17:30' AS TIME(0)))) s(K, Gb, Gk)
        WHERE NOT EXISTS (SELECT 1 FROM LichLamViec x WHERE x.MaBacSi = b.MaBacSi AND x.Thu = t.Thu AND x.GioBatDau = s.Gb);

        -- 6.3 Bệnh nhân (1.000)
        ;WITH n AS (SELECT TOP (1000) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS i
                    FROM sys.all_objects a CROSS JOIN sys.all_objects b)
        INSERT INTO BenhNhan(MaBenhNhan, HoTen, NgaySinh, GioiTinh, SoDienThoai, Email, DiaChi, SoCCCD, SoTheBaoHiem, NhomMau, NgayTao)
        SELECT 'BN' + RIGHT('000000' + CAST(i AS VARCHAR(6)), 6),
               CHOOSE(1 + i % 10, N'Nguyễn', N'Trần', N'Lê', N'Phạm', N'Hoàng', N'Huỳnh', N'Phan', N'Vũ', N'Đặng', N'Bùi')
                 + N' ' + CASE WHEN i % 2 = 0 THEN N'Văn' ELSE N'Thị' END + N' '
                 + CHOOSE(1 + (i / 3) % 12, N'An', N'Bình', N'Chi', N'Dũng', N'Hà', N'Hạnh', N'Khoa', N'Lan', N'Minh', N'Nam', N'Phúc', N'Trang'),
               DATEADD(DAY, -(3650 + (i * 131) % 24000), @homNay),
               CASE WHEN i % 2 = 0 THEN N'Nam' ELSE N'Nữ' END,
               N'09' + RIGHT('00000000' + CAST(10000000 + (i * 7919) % 89999999 AS VARCHAR(8)), 8),
               CASE WHEN i % 3 = 0 THEN NULL ELSE N'bn' + CAST(i AS NVARCHAR(6)) + N'@mail.example' END,
               N'Số ' + CAST(1 + i % 200 AS NVARCHAR(3)) + N', Đường ' + CAST(1 + i % 30 AS NVARCHAR(2)) + N', TP. Hồ Chí Minh',
               N'079' + RIGHT('000000000' + CAST(100000 + i * 7 AS VARCHAR(9)), 9),
               CASE WHEN i % 2 = 0 THEN N'HS4' + RIGHT('0000000000' + CAST(i * 97 AS VARCHAR(10)), 10) END,
               CHOOSE(1 + i % 8, N'A+', N'B+', N'O+', N'AB+', N'A-', N'B-', N'O-', N'AB-'),
               DATEADD(DAY, -(i % 365), SYSUTCDATETIME())
        FROM n;

        -- 6.4 Thuốc: thêm T006-T015; lô thuốc; sổ nhập kho
        INSERT INTO Thuoc(MaThuoc, MaSo, TenThuoc, HoatChat, DangBaoChe, HamLuong, DonViTinh, DonGiaBan, SoLuongTon, TonToiThieu, ThuocKeDon)
        SELECT v.*
        FROM (VALUES
            ('T006', N'IBU400',  N'Ibuprofen 400mg',   N'Ibuprofen',    N'Viên nén',  N'400 mg', N'Viên', 1500, 0, 100, 0),
            ('T007', N'LORA10',  N'Loratadin 10mg',    N'Loratadin',    N'Viên nén',  N'10 mg',  N'Viên', 1100, 0, 100, 0),
            ('T008', N'METF500', N'Metformin 500mg',   N'Metformin',    N'Viên nén',  N'500 mg', N'Viên', 1300, 0, 150, 1),
            ('T009', N'AMLO5',   N'Amlodipin 5mg',     N'Amlodipin',    N'Viên nén',  N'5 mg',   N'Viên', 1600, 0, 150, 1),
            ('T010', N'SALB2',   N'Salbutamol 2mg',    N'Salbutamol',   N'Viên nén',  N'2 mg',   N'Viên',  900, 0, 100, 1),
            ('T011', N'AZIT250', N'Azithromycin 250mg',N'Azithromycin', N'Viên nang', N'250 mg', N'Viên', 6500, 0,  80, 1),
            ('T012', N'CEFU500', N'Cefuroxim 500mg',   N'Cefuroxim',    N'Viên nén',  N'500 mg', N'Viên', 7500, 0,  80, 1),
            ('T013', N'LOPE2',   N'Loperamid 2mg',     N'Loperamid',    N'Viên nang', N'2 mg',   N'Viên', 1400, 0,  60, 0),
            ('T014', N'DOMP10',  N'Domperidon 10mg',   N'Domperidon',   N'Viên nén',  N'10 mg',  N'Viên', 1700, 0, 100, 0),
            ('T015', N'VITC500', N'Vitamin C 500mg',   N'Acid ascorbic',N'Viên nén',  N'500 mg', N'Viên',  800, 0, 200, 0)
        ) v(MaThuoc, MaSo, TenThuoc, HoatChat, DangBaoChe, HamLuong, DonViTinh, DonGiaBan, SoLuongTon, TonToiThieu, ThuocKeDon)
        WHERE NOT EXISTS (SELECT 1 FROM Thuoc x WHERE x.MaThuoc = v.MaThuoc);

        -- mỗi thuốc: lô -1 cận hạn (25 ngày, 200 viên), lô -2 hạn dài (540 ngày, 6000 viên); T005/T010/T015 thêm lô -0 đã hết hạn
        INSERT INTO LoThuoc(MaLo, MaThuoc, SoLo, HanDung, GiaNhap, SoLuongNhap, SoLuongCon, NgayNhap)
        SELECT 'L' + t.MaThuoc + '-' + s.K, t.MaThuoc, N'LOT-' + t.MaThuoc + N'-' + s.K,
               DATEADD(DAY, s.Ngay, @homNay), CAST(ROUND(t.DonGiaBan * 0.6, 0) AS DECIMAL(18,2)), s.Sl, s.Sl,
               DATEADD(DAY, -60, SYSUTCDATETIME())
        FROM Thuoc t
        CROSS JOIN (VALUES ('0', -15, 60), ('1', 25, 200), ('2', 540, 6000)) s(K, Ngay, Sl)
        WHERE t.DaXoa = 0 AND (s.K <> '0' OR t.MaThuoc IN ('T005', 'T010', 'T015'))
          AND NOT EXISTS (SELECT 1 FROM LoThuoc x WHERE x.MaLo = 'L' + t.MaThuoc + '-' + s.K);

        INSERT INTO KhoThuoc(MaThuoc, LoaiGiaoDich, MaLo, SoLuong, GhiChu, NguoiThucHien, ThucHienLuc)
        SELECT l.MaThuoc, N'Nhập kho', l.MaLo, l.SoLuongNhap, N'Dữ liệu mẫu', 'TK900', l.NgayNhap
        FROM LoThuoc l;

        -- 6.5 Tiền sử bệnh lý: 300 bệnh nền + 150 dị ứng thuốc
        ;WITH n AS (SELECT TOP (300) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS i FROM sys.all_objects)
        INSERT INTO TienSuBenhLy(MaTienSu, MaBenhNhan, Loai, MoTa)
        SELECT 'TS' + RIGHT('000000' + CAST(i AS VARCHAR(6)), 6), 'BN' + RIGHT('000000' + CAST(i AS VARCHAR(6)), 6), N'Bệnh nền',
               CHOOSE(1 + i % 5, N'Tăng huyết áp', N'Đái tháo đường type 2', N'Hen phế quản', N'Viêm dạ dày mạn', N'Rối loạn mỡ máu')
        FROM n;

        ;WITH n AS (SELECT TOP (150) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS i FROM sys.all_objects)
        INSERT INTO TienSuBenhLy(MaTienSu, MaBenhNhan, Loai, MoTa, MaThuoc, MucDo)
        SELECT 'TS' + CAST(1000 + i AS VARCHAR(6)), 'BN' + RIGHT('000000' + CAST(i * 5 + 1 AS VARCHAR(6)), 6), N'Dị ứng thuốc',
               N'Dị ứng ' + t.TenThuoc, t.MaThuoc, CASE WHEN i % 6 = 0 THEN N'Nặng' WHEN i % 2 = 0 THEN N'Trung bình' ELSE N'Nhẹ' END
        FROM n JOIN Thuoc t ON t.MaThuoc = CHOOSE(1 + i % 3, 'T002', 'T006', 'T001');

        -- 6.6 Lịch hẹn (1.300): 8 bác sĩ, mỗi bác sĩ 4 lượt/ngày làm việc, trải từ 5 tuần trước đến vài tuần tới
        ;WITH n AS (SELECT TOP (1300) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS i FROM sys.all_objects a CROSS JOIN sys.all_objects b),
        t AS (SELECT i, (i - 1) % 8 + 1 AS d, (i - 1) / 8 AS q FROM n),
        g AS (SELECT i, d, q / 4 AS w, (q % 4) * 4 + (q / 4) % 4 AS sl FROM t),
        h AS (SELECT i, d,
                     DATEADD(MINUTE, CASE WHEN sl < 8 THEN 480 + sl * 30 ELSE 810 + (sl - 8) * 30 END,
                             CAST(DATEADD(DAY, (w / 5) * 7 + w % 5, @batDau) AS DATETIME2(0))) AS gio
              FROM g),
        x AS (SELECT i, d, gio,
                     CASE WHEN gio < @bay THEN CASE WHEN i % 10 = 0 THEN N'Đã hủy' WHEN i % 10 = 1 THEN N'Không đến' ELSE N'Hoàn thành' END
                          ELSE CASE WHEN i % 3 = 0 THEN N'Chờ xác nhận' ELSE N'Đã xác nhận' END END AS tt
              FROM h)
        INSERT INTO LichHen(MaLichHen, MaBenhNhan, MaBacSi, GioBatDau, GioKetThuc, TrangThai, LyDoKham, KenhDat, TiepNhanLuc, LyDoHuy, HuyLuc, NgayTao)
        SELECT 'LH' + RIGHT('000000' + CAST(i AS VARCHAR(6)), 6),
               'BN' + RIGHT('000000' + CAST((i * 7) % 1000 + 1 AS VARCHAR(6)), 6),
               'BS' + RIGHT('000' + CAST(d AS VARCHAR(3)), 3),
               gio, DATEADD(MINUTE, 30, gio), tt,
               CHOOSE(1 + i % 6, N'Sốt, ho', N'Đau bụng', N'Đau đầu, chóng mặt', N'Khám sức khỏe định kỳ', N'Tái khám', N'Nổi mẩn ngứa'),
               CHOOSE(1 + i % 3, N'Tại quầy', N'Trực tuyến', N'Điện thoại'),
               CASE WHEN tt = N'Hoàn thành' THEN DATEADD(MINUTE, -10, gio) END,
               CASE WHEN tt = N'Đã hủy' THEN N'Bệnh nhân bận đột xuất' END,
               CASE WHEN tt = N'Đã hủy' THEN DATEADD(DAY, -1, gio) END,
               DATEADD(DAY, -3, gio)
        FROM x;

        -- 6.7 Lượt khám: mỗi lịch Hoàn thành một lượt (đã ký) + 120 lượt khám vãng lai
        INSERT INTO LuotKham(MaLuotKham, MaLichHen, MaBenhNhan, MaBacSi, NgayKham, LyDoKham, TrieuChung, NhietDo, HuyetAp, NhipTim, NhipTho,
                             CanNang, ChieuCao, KhamTheChat, ChanDoan, MaICD, HuongDieuTri, NgayTaiKham, TrangThai, KyLuc)
        SELECT 'LK' + RIGHT('000000' + CAST(a.num AS VARCHAR(6)), 6), lh.MaLichHen, lh.MaBenhNhan, lh.MaBacSi, lh.GioBatDau, lh.LyDoKham,
               CHOOSE(1 + a.num % 8, N'Sốt cao 2 ngày, ho có đờm', N'Đau thượng vị sau ăn', N'Đau đầu kèm chóng mặt', N'Ngứa, nổi mẩn đỏ',
                      N'Chảy mũi, nghẹt mũi', N'Tiêu chảy 3 ngày', N'Khó thở khi gắng sức', N'Mệt mỏi, chán ăn'),
               CAST(36.4 + (a.num % 12) / 10.0 AS DECIMAL(4,1)),
               CAST(105 + a.num % 35 AS VARCHAR(3)) + '/' + CAST(65 + a.num % 25 AS VARCHAR(3)),
               60 + a.num % 40, 14 + a.num % 8, CAST(45 + a.num % 40 + 0.5 AS DECIMAL(5,1)), CAST(150 + a.num % 35 AS DECIMAL(5,1)),
               N'Khám thực thể chưa ghi nhận bất thường nặng',
               CHOOSE(1 + a.num % 8, N'Viêm đường hô hấp trên', N'Viêm dạ dày', N'Đau đầu căng thẳng', N'Viêm da dị ứng',
                      N'Viêm mũi dị ứng', N'Rối loạn tiêu hóa', N'Hen phế quản', N'Suy nhược cơ thể'),
               CHOOSE(1 + a.num % 8, N'J06', N'K29', N'G44', N'L20', N'J30', N'K59', N'J45', N'R53'),
               N'Uống thuốc đúng liều, nghỉ ngơi, uống nhiều nước',
               CASE WHEN a.num % 5 = 0 THEN DATEADD(DAY, 14, CAST(lh.GioBatDau AS DATE)) END,
               N'Đã ký', DATEADD(MINUTE, 25, lh.GioBatDau)
        FROM LichHen lh
        CROSS APPLY (SELECT CAST(SUBSTRING(lh.MaLichHen, 3, 6) AS INT) AS num) a
        WHERE lh.TrangThai = N'Hoàn thành';

        ;WITH n AS (SELECT TOP (120) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS i FROM sys.all_objects)
        INSERT INTO LuotKham(MaLuotKham, MaLichHen, MaBenhNhan, MaBacSi, NgayKham, LyDoKham, TrieuChung, NhietDo, HuyetAp, NhipTim, NhipTho,
                             CanNang, ChieuCao, ChanDoan, MaICD, HuongDieuTri, TrangThai, KyLuc)
        SELECT 'LK' + RIGHT('000000' + CAST(5000 + i AS VARCHAR(6)), 6), NULL,
               'BN' + RIGHT('000000' + CAST((i * 11) % 1000 + 1 AS VARCHAR(6)), 6),
               'BS' + RIGHT('000' + CAST(i % 8 + 1 AS VARCHAR(3)), 3),
               DATEADD(HOUR, 9 + i % 8, CAST(DATEADD(DAY, -(1 + i % 30), @homNay) AS DATETIME2)),
               N'Khám vãng lai', N'Đau họng, ho khan', CAST(36.8 + (i % 8) / 10.0 AS DECIMAL(4,1)),
               CAST(110 + i % 25 AS VARCHAR(3)) + '/' + CAST(70 + i % 15 AS VARCHAR(3)),
               65 + i % 30, 16 + i % 5, CAST(50 + i % 35 AS DECIMAL(5,1)), CAST(155 + i % 30 AS DECIMAL(5,1)),
               N'Viêm họng cấp', N'J02', N'Súc họng nước muối, uống thuốc theo đơn', N'Đã ký',
               DATEADD(MINUTE, 25, DATEADD(HOUR, 9 + i % 8, CAST(DATEADD(DAY, -(1 + i % 30), @homNay) AS DATETIME2)))
        FROM n;

        -- 6.8 Cận lâm sàng: 1/3 lượt khám
        INSERT INTO ChiDinhCanLamSang(MaChiDinh, MaLuotKham, MaDichVu, TrangThai, ChiDinhLuc, KetQua, KhoangThamChieu, CoKetQuaLuc)
        SELECT 'CD' + RIGHT('000000' + CAST(a.num AS VARCHAR(6)), 6), lk.MaLuotKham, 'DV00' + CAST(3 + a.num % 4 AS VARCHAR(1)),
               N'Đã có kết quả', DATEADD(MINUTE, 10, lk.NgayKham),
               CASE WHEN a.num % 5 = 0 THEN N'Có bất thường nhẹ, cần theo dõi' ELSE N'Trong giới hạn bình thường' END,
               CHOOSE(1 + a.num % 4, N'WBC 4-10 G/L', N'Glucose 3,9-6,4 mmol/L', NULL, NULL),
               DATEADD(MINUTE, 70, lk.NgayKham)
        FROM LuotKham lk
        CROSS APPLY (SELECT CAST(SUBSTRING(lk.MaLuotKham, 3, 6) AS INT) AS num) a
        WHERE a.num % 3 = 0;

        -- 6.9 Đơn thuốc (3/4 lượt khám), mỗi đơn 2 thuốc; đơn có số thứ tự chia hết cho 97 để ở trạng thái Đã xác nhận (hàng đợi dược sĩ)
        INSERT INTO DonThuoc(MaDonThuoc, MaLuotKham, MaBacSi, TrangThai, KeLuc, XacNhanLuc)
        SELECT 'DT' + RIGHT('000000' + CAST(a.num AS VARCHAR(6)), 6), lk.MaLuotKham, lk.MaBacSi,
               CASE WHEN a.num % 97 = 0 THEN N'Đã xác nhận' ELSE N'Đã cấp phát' END,
               DATEADD(MINUTE, 20, lk.NgayKham), DATEADD(MINUTE, 25, lk.NgayKham)
        FROM LuotKham lk
        CROSS APPLY (SELECT CAST(SUBSTRING(lk.MaLuotKham, 3, 6) AS INT) AS num) a
        WHERE a.num % 4 <> 0;

        INSERT INTO ChiTietDonThuoc(MaChiTietDonThuoc, MaDonThuoc, MaThuoc, SoLuong, LieuMoiLan, SoLanMoiNgay, SoNgayDung,
                                    DuongDung, HuongDan, DonGia, SoLuongDaXuat, TrangThai)
        SELECT dt.MaDonThuoc + '.' + CAST(l.n AS VARCHAR(1)), dt.MaDonThuoc, th.MaThuoc, q.sl,
               N'1 ' + LOWER(th.DonViTinh), 2 + a.num % 2, 3 + a.num % 5, N'Uống', N'Uống sau ăn', th.DonGiaBan,
               CASE WHEN dt.TrangThai = N'Đã cấp phát' THEN q.sl ELSE 0 END,
               CASE WHEN dt.TrangThai = N'Đã cấp phát' THEN N'Đã xuất đủ' ELSE N'Chưa xuất' END
        FROM DonThuoc dt
        CROSS APPLY (VALUES (1), (2)) l(n)
        CROSS APPLY (SELECT CAST(SUBSTRING(dt.MaDonThuoc, 3, 6) AS INT) AS num) a
        JOIN Thuoc th ON th.MaThuoc = 'T' + RIGHT('000' + CAST(1 + ((a.num + (l.n - 1) * 5) % 15) AS VARCHAR(3)), 3)
        CROSS APPLY (SELECT 6 + (a.num % 9) * 2 AS sl) q;

        -- 6.10 Sổ kho xuất thuốc cho các đơn đã cấp phát (xuất từ lô -2), rồi tính lại tồn các lô và tồn thuốc
        INSERT INTO KhoThuoc(MaThuoc, LoaiGiaoDich, MaLo, SoLuong, MaChiTietDonThuoc, GhiChu, NguoiThucHien, ThucHienLuc)
        SELECT ct.MaThuoc, N'Xuất thuốc', 'L' + ct.MaThuoc + '-2', -ct.SoLuongDaXuat, ct.MaChiTietDonThuoc, N'Dữ liệu mẫu', 'TK900',
               DATEADD(MINUTE, 15, dt.XacNhanLuc)
        FROM ChiTietDonThuoc ct JOIN DonThuoc dt ON dt.MaDonThuoc = ct.MaDonThuoc
        WHERE ct.TrangThai = N'Đã xuất đủ';

        UPDATE l SET SoLuongCon = l.SoLuongNhap - x.sl
        FROM LoThuoc l
        JOIN (SELECT MaLo, -SUM(SoLuong) AS sl FROM KhoThuoc WHERE LoaiGiaoDich = N'Xuất thuốc' GROUP BY MaLo) x ON x.MaLo = l.MaLo;

        UPDATE t SET SoLuongTon = ISNULL((SELECT SUM(l.SoLuongCon) FROM LoThuoc l WHERE l.MaThuoc = t.MaThuoc), 0)
        FROM Thuoc t;

        UPDATE Thuoc SET TonToiThieu = SoLuongTon + 10 WHERE MaThuoc IN ('T004', 'T013');   -- để view cảnh báo tồn thấp có dữ liệu

        -- 6.11 Hóa đơn cho mọi lượt khám + chi tiết + thanh toán
        ;WITH b AS (
            SELECT lk.MaLuotKham, lk.MaBenhNhan, lk.MaBacSi, lk.NgayKham,
                   CAST(SUBSTRING(lk.MaLuotKham, 3, 6) AS INT) AS num,
                   COALESCE(bs.PhiKham, ck.PhiKham) AS tk,
                   ISNULL((SELECT SUM(dv.DonGia) FROM ChiDinhCanLamSang cd JOIN DichVu dv ON dv.MaDichVu = cd.MaDichVu
                           WHERE cd.MaLuotKham = lk.MaLuotKham AND cd.TrangThai <> N'Đã hủy'), 0) AS dv,
                   ISNULL((SELECT SUM(ct.DonGia * ct.SoLuongDaXuat) FROM DonThuoc dt JOIN ChiTietDonThuoc ct ON ct.MaDonThuoc = dt.MaDonThuoc
                           WHERE dt.MaLuotKham = lk.MaLuotKham AND dt.TrangThai = N'Đã cấp phát'), 0) AS th
            FROM LuotKham lk
            JOIN BacSi bs ON bs.MaBacSi = lk.MaBacSi
            JOIN ChuyenKhoa ck ON ck.MaChuyenKhoa = bs.MaChuyenKhoa
            WHERE lk.DaXoa = 0
        ), c AS (
            SELECT b.*, b.tk + b.dv + b.th AS tam,
                   CASE WHEN b.num % 10 = 0 THEN ROUND((b.tk + b.dv + b.th) * 0.1, -3) ELSE CAST(0 AS DECIMAL(18,2)) END AS gg
            FROM b
        ), d AS (
            SELECT c.*, c.tam - c.gg AS tong,
                   CASE WHEN c.num % 12 = 0 THEN CAST(0 AS DECIMAL(18,2))
                        WHEN c.num % 15 = 1 THEN ROUND((c.tam - c.gg) / 2, -3)
                        ELSE c.tam - c.gg END AS dathu
            FROM c
        )
        INSERT INTO HoaDon(MaHoaDon, SoHoaDon, MaBenhNhan, MaLuotKham, MaBacSi, TienKham, TienThuoc, TienDichVu, TamTinh, GiamGia,
                           NguoiDuyetGiamGia, LyDoGiamGia, Thue, TongTien, DaThanhToan, TrangThai, NgayLap)
        SELECT 'HD' + RIGHT('000000' + CAST(num AS VARCHAR(6)), 6),
               N'HD' + CAST(YEAR(NgayKham) AS NVARCHAR(4)) + RIGHT('0000' + CAST(num AS VARCHAR(4)), 4),
               MaBenhNhan, MaLuotKham, MaBacSi, tk, th, dv, tam, gg,
               CASE WHEN gg > 0 THEN 'TK902' END, CASE WHEN gg > 0 THEN N'Ưu đãi bệnh nhân thân thiết' END,
               0, tong, dathu,
               CASE WHEN dathu = 0 AND tong > 0 THEN N'Chưa thanh toán' WHEN dathu = tong THEN N'Đã thanh toán' ELSE N'Thanh toán một phần' END,
               DATEADD(MINUTE, 40, NgayKham)
        FROM d;

        INSERT INTO ChiTietHoaDon(MaChiTietHoaDon, MaHoaDon, LoaiKhoan, MaDichVu, MaThuoc, DienGiai, SoLuong, DonGia)
        SELECT h.MaHoaDon + '-K', h.MaHoaDon, N'Khác', NULL, NULL, N'Tiền khám', 1, h.TienKham
        FROM HoaDon h WHERE h.TienKham > 0;

        INSERT INTO ChiTietHoaDon(MaChiTietHoaDon, MaHoaDon, LoaiKhoan, MaDichVu, MaThuoc, DienGiai, SoLuong, DonGia)
        SELECT h.MaHoaDon + '-D' + CAST(ROW_NUMBER() OVER (PARTITION BY h.MaHoaDon ORDER BY cd.MaChiDinh) AS VARCHAR(2)),
               h.MaHoaDon, N'Dịch vụ', dv.MaDichVu, NULL, dv.TenDichVu, 1, dv.DonGia
        FROM HoaDon h
        JOIN ChiDinhCanLamSang cd ON cd.MaLuotKham = h.MaLuotKham AND cd.TrangThai <> N'Đã hủy'
        JOIN DichVu dv ON dv.MaDichVu = cd.MaDichVu;

        INSERT INTO ChiTietHoaDon(MaChiTietHoaDon, MaHoaDon, LoaiKhoan, MaDichVu, MaThuoc, DienGiai, SoLuong, DonGia)
        SELECT h.MaHoaDon + '-T' + RIGHT(ct.MaChiTietDonThuoc, 1), h.MaHoaDon, N'Thuốc', NULL, ct.MaThuoc, t.TenThuoc, ct.SoLuongDaXuat, ct.DonGia
        FROM HoaDon h
        JOIN DonThuoc dt ON dt.MaLuotKham = h.MaLuotKham AND dt.TrangThai = N'Đã cấp phát'
        JOIN ChiTietDonThuoc ct ON ct.MaDonThuoc = dt.MaDonThuoc AND ct.SoLuongDaXuat > 0
        JOIN Thuoc t ON t.MaThuoc = ct.MaThuoc;

        INSERT INTO ThanhToan(MaThanhToan, MaHoaDon, LoaiGiaoDich, SoTien, HinhThuc, TrangThai, ThanhToanLuc, NguoiThu)
        SELECT 'TT' + SUBSTRING(h.MaHoaDon, 3, 6), h.MaHoaDon, N'Thu', h.DaThanhToan,
               CHOOSE(1 + CAST(SUBSTRING(h.MaHoaDon, 3, 6) AS INT) % 3, N'Tiền mặt', N'Thẻ', N'Chuyển khoản'),
               N'Thành công', DATEADD(MINUTE, 10, h.NgayLap), 'TK901'
        FROM HoaDon h WHERE h.DaThanhToan > 0;

        ENABLE TRIGGER trg_LichHen_ThongBao ON LichHen;
        ENABLE TRIGGER trg_ChiTietDonThuoc_Khoa ON ChiTietDonThuoc;
        COMMIT;
        PRINT N'Đã nạp dữ liệu mẫu.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK;
        THROW;
    END CATCH
END;
GO

/* ---------------------------------------------------------------
   7. KIỂM TRA NHANH (chạy tay)
   --------------------------------------------------------------- */
-- Số dòng các bảng chính
SELECT N'BenhNhan' AS Bang, COUNT(*) AS SoDong FROM BenhNhan UNION ALL
SELECT N'LichHen', COUNT(*) FROM LichHen UNION ALL
SELECT N'LuotKham', COUNT(*) FROM LuotKham UNION ALL
SELECT N'DonThuoc', COUNT(*) FROM DonThuoc UNION ALL
SELECT N'ChiTietDonThuoc', COUNT(*) FROM ChiTietDonThuoc UNION ALL
SELECT N'KhoThuoc', COUNT(*) FROM KhoThuoc UNION ALL
SELECT N'HoaDon', COUNT(*) FROM HoaDon UNION ALL
SELECT N'ChiTietHoaDon', COUNT(*) FROM ChiTietHoaDon UNION ALL
SELECT N'ThanhToan', COUNT(*) FROM ThanhToan;
GO
