# pwm4_ip – Khối IP 4 kênh PWM 8 bit độc lập điều khiển 4 LED trên Arty A7-35T

Đề tài 19 – môn **Thiết kế hệ thống nhúng**, Học viện Kỹ thuật Mật mã.

- Sinh viên: **Nguyễn Văn Công Anh** – DT070103
- Giảng viên hướng dẫn: **ThS. Nguyễn Thanh Ngọc**
- Công cụ: Vivado / Vitis **2019.2**
- Kit: Digilent **Arty A7-35T** (`xc7a35ticsg324-1L`)

Khối IP `pwm4_ip` có giao tiếp **AXI4-Lite slave** và tạo 4 kênh PWM 8 bit độc lập để điều khiển độ sáng LD4–LD7. MicroBlaze đọc nút nhấn và công tắc qua AXI GPIO rồi ghi giá trị duty vào IP. Kết quả được in ra cổng UART.

![Sơ đồ khối hệ thống](docs/images/sodo_khoi_he_thong.png)

## Cấu trúc thư mục

```
pwm4_ip/
├── ip_repo/               # Khối IP pwm4_ip đã đóng gói (Create & Package IP)
├── manage_ip/             # Project quản lý/đóng gói IP
├── pwm4_core_sim/         # Project mô phỏng khối lõi pwm4_core
├── pwm4_ip_test/          # Project kiểm tra IP qua AXI VIP
├── pwm4_hw/               # Project hệ thống MicroBlaze + pwm4_ip (có bitstream trong runs/impl_1)
├── vitis_src/             # Mã nguồn chương trình C chạy trên MicroBlaze (Vitis)
├── docs/                  # Báo cáo PDF và hình ảnh
├── pwm4.xsa               # File phần cứng xuất cho Vitis
├── pwm4_core.vhd          # Mã nguồn khối lõi PWM
└── README.md
```

Mở project: Vivado 2019.2 → Open Project → chọn file `.xpr` trong thư mục tương ứng.
Khi mở `pwm4_hw`, vào Settings → IP → Repository và trỏ tới thư mục `ip_repo`.

## Thiết kế khối IP

![Sơ đồ nội bộ IP](docs/images/sodo_noibo_ip.png)

- Một bộ chia tần dùng chung 16 bit và một bộ đếm 8 bit đếm từ 0 đến 254 (chu kỳ gồm N = 255 bước).
- Mỗi kênh có thanh ghi đệm `duty_sh`, chỉ cập nhật khi bộ đếm đạt 254, nên đổi duty không gây xung lỗi (glitch).
- Có 4 bộ so sánh: `pwm[i] = en[i] AND (cnt < duty_sh[i])`.
- Tần số PWM: `f_PWM = f_clk / ((PRESCALE + 1) · 255)`. Với `PRESCALE = 391` thì f_PWM ≈ **1000,4 Hz**.

### Bảng thanh ghi (địa chỉ gốc `0x44A0_0000`)

| Offset | Tên | Quyền | Mô tả |
|---|---|---|---|
| `0x00` | CTRL | R/W | bit[3:0]: bật/tắt kênh 0–3 |
| `0x04` | PRESCALE | R/W | Hệ số chia tần (16 bit) |
| `0x08` | DUTY0 | R/W | Duty kênh 0 (0–255) |
| `0x0C` | DUTY1 | R/W | Duty kênh 1 |
| `0x10` | DUTY2 | R/W | Duty kênh 2 |
| `0x14` | DUTY3 | R/W | Duty kênh 3 |
| `0x18` | STATUS | R | bit[3:0]: trạng thái 4 ngõ ra PWM |
| `0x1C` | ID | R | `0x50574D34` ("PWM4") |

## Mô phỏng

| Testbench | Nội dung |
|---|---|
| `pwm4_core_sim` | Kiểm tra khối lõi: đo số chu kỳ mức 1 của từng kênh với nhiều giá trị duty và PRESCALE |
| `pwm4_ip_test` | Kiểm tra cả IP qua AXI VIP: ghi/đọc thanh ghi, đọc ID |

Mở project `pwm4_core_sim` hoặc `pwm4_ip_test` rồi chọn **Run Simulation → Run Behavioral Simulation**.

![Dạng sóng mô phỏng](docs/images/mophong_core_tongquan.png)

## Hệ thống trên Vivado

MicroBlaze dùng 64 KB local memory, không có DDR. Hệ thống gồm AXI GPIO (4 nút BTN và 4 công tắc SW), AXI UART Lite 9600 baud, `pwm4_ip` và Clocking Wizard 100 MHz.

![Block design](docs/images/block_design.png)

### Kết quả timing và tài nguyên (100 MHz)

| Thông số | Giá trị |
|---|---|
| WNS / TNS | 1,694 ns / 0 ns |
| WHS / THS | 0,030 ns / 0 ns |
| f<sub>max</sub> ước tính | ≈ 120,4 MHz |
| Slice LUT | 1563 / 20800 (7,5 %) |
| Slice Register | 1714 / 41600 (4,1 %) |
| Block RAM Tile | 16 / 50 (32 %) |
| Riêng `pwm4_ip` | ~134 LUT, ~297 FF |

## Phần mềm (Vitis)

Mã nguồn trong thư mục `vitis_src/`:

- **SW0 = 0, chế độ tay:** nhấn BTNi để tăng độ sáng LED i qua 6 mức, rồi quay vòng.
- **SW0 = 1, chế độ tự động:** 4 LED sáng dần rồi tối dần ("thở"), lệch pha nhau tạo hiệu ứng sóng.
- **SW1 = 1:** tắt cả 4 kênh bằng cách ghi CTRL = 0.

Cách tạo lại project Vitis:

1. Tạo Platform Project từ file `pwm4.xsa` (chọn standalone, microblaze_0).
2. Tạo Application Project mẫu *Hello World*, rồi chép các file trong `vitis_src/` vào thư mục `src` của ứng dụng.
3. Build, nạp bitstream, rồi Run As → Launch on Hardware. Mở terminal 9600 baud.

![Kết quả UART](docs/images/uart_chedo_tay.png)

## Kết quả trên kit

![LED trên kit](docs/images/board_khoidong.png)

Khi chạy trên kit, đọc ID cho kết quả đúng, PRESCALE = 391, cả hai chế độ tay và tự động đều hoạt động, và bật SW1 thì tắt được toàn bộ LED.

## Báo cáo

Toàn văn báo cáo: [`docs/Bao_cao_pwm4_ip.pdf`](docs/Bao_cao_pwm4_ip.pdf).
