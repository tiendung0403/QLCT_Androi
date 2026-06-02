# 💰 CuoiKiAndroi - Ứng dụng Quản lý Chi tiêu Cá nhân

Chào mừng đến với dự án Quản lý Chi tiêu Cá nhân đa nền tảng. Dự án được xây dựng dựa trên kiến trúc **Client-Server** chuẩn mực, cung cấp cả Ứng dụng di động (Mobile App) cho người dùng cuối và Giao diện Web (Web Dashboard) cho Quản trị viên (Admin), sử dụng cùng một mã nguồn giao diện (Flutter).

---

## 🎯 1. Tổng quan & Nghiệp vụ (Business Logic)

Hệ thống xoay quanh nghiệp vụ theo dõi dòng tiền cá nhân, giúp người dùng biết được tiền của mình đi về đâu, đồng thời cung cấp giới hạn ngân sách để tránh "cháy túi".

### 👨‍💻 Dành cho Người dùng (User App)
- **Xác thực (Auth):** Đăng ký, Đăng nhập an toàn bằng JWT.
- **Quản lý Giao dịch:** Thêm các khoản Thu/Chi. Hỗ trợ nhập liệu Đa tiền tệ (USD, EUR, VND...) và tự động gọi API quy đổi về tỷ giá gốc.
- **Thống kê (Dashboard):** Giao diện tổng quan hiển thị Tổng số dư, Tổng Thu, Tổng Chi và Biểu đồ vành khuyên (Pie Chart) chia theo danh mục.
- **Ngân sách (Budgets):** Đặt hạn mức chi tiêu cho từng danh mục. Tự động so sánh số tiền đã tiêu và hạn mức để cảnh báo qua thanh Tiến trình (Xanh/Cam/Đỏ).

### 👑 Dành cho Quản trị viên (Admin Web)
- **Tự động nhận diện:** Đăng nhập bằng tài khoản Admin trên nền tảng Web sẽ tự động truy cập vào Bảng điều khiển riêng (Admin Dashboard).
- **Quản lý tài khoản:** Xem danh sách toàn bộ người dùng, quyền hạn (Role) và trạng thái. 
- **Khóa tài khoản:** Cấm (Ban) một người dùng bất kỳ. Người dùng bị cấm sẽ lập tức bị chặn không thể đăng nhập vào App di động.

---

## 📂 2. Cấu trúc thư mục (Directory Structure)

Dự án được chia làm 2 phần chính độc lập: `server` (Backend Node.js) và `client` (Frontend Flutter).

```text
CuoiKiAndroi/
│
├── server/                    # 🟢 BACKEND NODE.JS (API)
│   ├── config/                # Cấu hình hệ thống (MongoDB kết nối)
│   ├── controllers/           # Logic xử lý API (Xử lý dữ liệu trước khi trả về)
│   │   ├── authController.js       # Xử lý đăng ký, đăng nhập
│   │   ├── transactionController.js# Xử lý thêm, xóa giao dịch
│   │   ├── statisticsController.js # Tính toán số dư, vẽ data cho biểu đồ
│   │   └── adminController.js      # Logic riêng cho quyền Admin
│   ├── middlewares/           # Bộ chặn kiểm tra quyền (Xác thực Token, Check Admin)
│   ├── models/                # Schema Database (MongoDB / Mongoose)
│   ├── routes/                # Cấu hình các đường dẫn API
│   └── server.js              # Điểm khởi chạy Server
│
└── client/                    # 🔵 FRONTEND FLUTTER (Mobile & Web)
    ├── lib/
    │   ├── core/              # Các thành phần cốt lõi (Mạng, Tiện ích, Constants)
    │   │   └── network/       # Cấu hình API Client (Dio), tự động đính kèm Token
    │   ├── features/          # Chia cấu trúc theo tính năng (Feature-based)
    │   │   ├── admin/         # Màn hình cho Admin Web Dashboard
    │   │   ├── auth/          # Màn hình Đăng ký, Đăng nhập
    │   │   ├── budgets/       # Màn hình Quản lý ngân sách
    │   │   ├── dashboard/     # Màn hình Trang chủ, Điều hướng chính
    │   │   └── transactions/  # Màn hình Nhập giao dịch và Lịch sử
    │   └── main.dart          # Điểm khởi chạy của App Flutter
    └── pubspec.yaml           # Cấu hình thư viện Flutter
```

---

## 🔌 3. Danh sách API (Endpoints)

Toàn bộ các logic nặng nề (như tính toán tổng tiền, thống kê phần trăm) đều được dồn xuống Server xử lý để App chạy mượt mà nhất.

### 🔐 Xác thực (Auth)
- `POST /api/auth/register`: Đăng ký tài khoản.
- `POST /api/auth/login`: Đăng nhập, trả về thẻ Token (JWT).
- `GET /api/auth/me`: Lấy thông tin cá nhân của người dùng đang đăng nhập.

### 🏷️ Danh mục (Categories)
- `GET /api/categories`: Lấy danh sách danh mục (Mặc định + Tự tạo).
- `POST /api/categories`: Thêm một danh mục mới.

### 💸 Giao dịch (Transactions)
- `GET /api/transactions`: Lấy toàn bộ lịch sử thu/chi của User.
- `POST /api/transactions`: Thêm giao dịch (Hệ thống tự động quy đổi ngoại tệ nếu có).
- `DELETE /api/transactions/:id`: Xóa một giao dịch, hoàn lại số tiền vào số dư.

### 📊 Thống kê (Statistics)
- `GET /api/statistics`: (API quan trọng nhất) Trả về TẤT CẢ các chỉ số: Số dư, Tổng thu, Tổng chi, và Mảng dữ liệu đã tính toán sẵn để App vẽ Biểu đồ (Pie Chart).

### 💰 Ngân sách (Budgets)
- `GET /api/budgets`: Lấy các hạn mức chi tiêu đã cài đặt.
- `POST /api/budgets`: Thiết lập hạn mức mới cho một danh mục.

### 👑 Quản trị (Admin)
- `GET /api/admin/users`: (Chỉ Admin) Lấy toàn bộ danh sách User.
- `PUT /api/admin/users/:id/status`: (Chỉ Admin) Khóa hoặc Mở khóa tài khoản User.

---

## 🚀 4. Hướng dẫn Chạy Dự Án (How to Run)

Để hệ thống hoạt động hoàn chỉnh, bạn cần khởi chạy cả **Cơ sở dữ liệu**, **Server** và **Client**.

### Bước 1: Khởi động Cơ sở dữ liệu (MongoDB)
*Đảm bảo bạn đã cài đặt MongoDB Community Server trên máy.*
- Bật Service MongoDB hoặc chạy script/command để start MongoDB ở cổng `27017`.

### Bước 2: Khởi chạy Backend Server (Node.js)
Mở một Terminal (Command Prompt / PowerShell) mới:
```bash
cd D:\androi\CuoiKiAndroi\server
npm install     # Tải thư viện
npm start       # Chạy Server ở cổng 3000
```
*(Nếu thành công, Terminal sẽ báo "Server running on port 3000" và "MongoDB Connected")*

### Bước 3: Khởi chạy App cho Người Dùng (Mobile App)
Mở một Terminal thứ hai:
```bash
cd D:\androi\CuoiKiAndroi\client
flutter pub get # Tải thư viện Flutter
flutter run     # Khởi chạy lên máy ảo Android (Emulator) hoặc điện thoại thật
```
- Bạn có thể tạo 1 tài khoản và nhập chi tiêu để kiểm tra.

### Bước 4: Khởi chạy Admin Dashboard (Web App)
Mở một Terminal thứ ba (hoặc tắt Mobile App đi chạy lại lệnh sau):
```bash
cd D:\androi\CuoiKiAndroi\client
flutter run -d chrome
```
- Truy cập bằng tài khoản Đặc quyền:
  - **Email:** `admin@gmail.com`
  - **Mật khẩu:** `admin123`
- Giao diện sẽ tự động thích ứng để trở thành một trang Web quản trị rộng rãi.

---
*Bản quyền dự án thuộc về sinh viên phát triển. Được tối ưu hóa giao diện đa nền tảng bằng Flutter.*
