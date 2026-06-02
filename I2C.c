#include <reg52.h>

// --- Định nghĩa chân phần cứng ---
sbit SCL     = P2^0; // Chân xung nhịp I2C
sbit SDA     = P2^1; // Chân dữ liệu I2C
sbit ADC_RD  = P3^7; // Chân đọc dữ liệu ADC (Đọc/Read)
sbit ADC_WR  = P3^6; // Chân ghi dữ liệu ADC (Bắt đầu chuyển đổi/Write)
sbit ADC_INT = P3^3; // Chân ngắt báo hiệu đo xong (INTR)

#define PCF_ADDR 0x40 // Địa chỉ I2C của PCF8574 (Dịch trái 1 bit)

// --- BẢNG TRA CỨU NHIỆT ĐỘ (LOOK-UP TABLE) ---
// Mảng phần nguyên (Có chứa số âm nên dùng kiểu signed char)
const char code LUT_TEMP_INT[256] = {
    0, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99, 99,
    99, 99, 99, 99, 99, 99, 99, 99, 98, 98, 97, 96, 96, 95, 95, 94,
    94, 93, 93, 92, 91, 91, 90, 90, 89, 89, 88, 88, 87, 87, 86, 86,
    85, 85, 84, 84, 83, 83, 82, 82, 81, 81, 80, 80, 79, 79, 78, 78,
    77, 77, 76, 76, 75, 75, 74, 74, 73, 73, 72, 72, 71, 71, 70, 70,
    69, 69, 68, 67, 67, 66, 66, 65, 65, 64, 64, 63, 63, 62, 62, 61,
    61, 60, 60, 59, 59, 58, 58, 57, 57, 56, 55, 55, 54, 54, 53, 53,
    52, 52, 51, 50, 50, 49, 49, 48, 47, 47, 46, 45, 45, 44, 44, 43,
    42, 42, 41, 40, 40, 39, 38, 37, 37, 36, 35, 34, 34, 33, 32, 31,
    30, 29, 28, 27, 27, 26, 25, 24, 23, 21, 20, 19, 18, 17, 15, 14,
    12, 11,  9,  8,  6,  4,  2,  0, -2, -5, -9,-13,-18,-24,-35,  0
};

// Mảng phần thập phân
const unsigned char code LUT_TEMP_DEC[256] = {
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
    0, 0, 0, 0, 0, 0, 0, 0, 6, 0, 5, 9, 3, 8, 2, 7,
    1, 6, 0, 5, 9, 4, 9, 3, 8, 3, 7, 2, 7, 2, 6, 1,
    6, 1, 6, 1, 6, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0,
    5, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0, 5, 0,
    5, 0, 5, 9, 4, 9, 4, 9, 4, 9, 4, 9, 3, 8, 3, 8,
    3, 7, 2, 7, 1, 6, 1, 5, 0, 4, 9, 3, 8, 2, 7, 1,
    5, 0, 4, 8, 2, 6, 0, 4, 8, 2, 6, 9, 3, 7, 0, 4,
    7, 0, 3, 7, 0, 3, 5, 8, 1, 3, 6, 8, 0, 2, 3, 5,
    6, 8, 9, 9, 0, 0, 0, 0, 0, 9, 7, 6, 3, 1, 8, 4,
    9, 4, 8, 1, 2, 3, 1, 1, 7, 7, 0, 0, 0, 7, 3, 0
};

// --- CÁC HÀM TRỄ (DELAY) ---
void Delay_10us() {
    unsigned char i = 5; while(i--);
}
void Delay_50us() {
    unsigned char i = 25; while(i--);
}
void Delay_100us() {
    unsigned char i = 50; while(i--);
}
void Delay_100ms() {
    unsigned char i = 100, j;
    while(i--) { j = 250; while(j--); }
}
void Delay_500ms() {
    unsigned char i = 5;
    while(i--) { Delay_100ms(); }
}

// --- CÁC HÀM GIAO TIẾP I2C BẰNG PHẦN MỀM ---
void I2C_Start() {
    SDA = 1; SCL = 1; Delay_10us();
    SDA = 0; Delay_10us();
    SCL = 0;
}

void I2C_Stop() {
    SDA = 0; SCL = 1; Delay_10us();
    SDA = 1; Delay_10us();
}

void I2C_Write(unsigned char dat) {
    unsigned char i;
    for(i = 0; i < 8; i++) {
        SDA = (dat & 0x80) ? 1 : 0; // Đưa bit cao nhất ra chân SDA
        SCL = 1; Delay_10us();
        SCL = 0; Delay_10us();
        dat <<= 1;                  // Dịch bit để xuất tiếp
    }
    SDA = 1; SCL = 1; Delay_10us(); SCL = 0; // Xung ACK giả
}

// --- CÁC HÀM ĐIỀU KHIỂN LCD QUA MẠCH I2C ---
void LCD_Send(unsigned char dat, unsigned char rs) {
    unsigned char h = (dat & 0xF0) | 0x08 | rs;       // Nửa byte cao + Đèn nền + RS
    unsigned char l = ((dat << 4) & 0xF0) | 0x08 | rs; // Nửa byte thấp + Đèn nền + RS
    
    I2C_Start();
    I2C_Write(PCF_ADDR);
    
    // Xuất nửa byte cao kèm xung chốt (Enable)
    I2C_Write(h | 0x04); 
    I2C_Write(h & 0xFB); 
    
    // Xuất nửa byte thấp kèm xung chốt
    I2C_Write(l | 0x04); 
    I2C_Write(l & 0xFB); 
    
    I2C_Stop();
}

void LCD_Init() {
    Delay_100ms();
    LCD_Send(0x33, 0); 
    LCD_Send(0x32, 0); 
    LCD_Send(0x28, 0); // Giao tiếp 4-bit (via I2C), 2 dòng
    LCD_Send(0x0C, 0); // Bật hiển thị, tắt con trỏ
    LCD_Send(0x01, 0); // Xóa màn hình
    Delay_100ms();
}

// ===================================================================
// CHƯƠNG TRÌNH CHÍNH
// ===================================================================
void main() {
    unsigned char raw_val;
    signed char temp_i;
    unsigned char temp_d;
    
    LCD_Init();

    while(1) {
        P1 = 0xFF; // Nạp 0xFF để thiết lập Port 1 làm chân Đọc (Input)

        // 1. Phát xung Start Conversion cho ADC0804
        ADC_WR = 0;
        Delay_50us();
        ADC_WR = 1;

        Delay_100us();

        // 2. Chờ ADC xử lý xong (Cờ ngắt INTR rơi về 0)
        while(ADC_INT == 1);

        Delay_100ms();

        // 3. Đọc dữ liệu (RD)
        ADC_RD = 0;
        Delay_500ms();  // Tôn trọng hàm delay mô phỏng hiệu ứng dài của bản Assembly
        raw_val = P1;   // Chốt dữ liệu
        ADC_RD = 1;

        // 4. Nội suy nhiệt độ từ Bảng tra (LUT)
        temp_i = LUT_TEMP_INT[raw_val];
        temp_d = LUT_TEMP_DEC[raw_val];

        // ===============================================================
        // 5. HIỂN THỊ KẾT QUẢ RA LCD
        // ===============================================================
        
        // --- Dòng 1: In T: XX.X C ---
        LCD_Send(0x80, 0); 
        LCD_Send('T', 1);
        LCD_Send(':', 1);

        // Xử lý nhiệt độ âm
        if (temp_i < 0) {
            LCD_Send('-', 1);
            temp_i = -temp_i; // Chuyển bù 2 thành trị tuyệt đối để tách số
        } else {
            LCD_Send(' ', 1); // Thêm khoảng trắng để LCD không bị lệch
        }

        // Tách số và in: Hàng chục, hàng đơn vị, dấu phẩy, thập phân
        LCD_Send((temp_i / 10) + '0', 1);
        LCD_Send((temp_i % 10) + '0', 1);
        LCD_Send('.', 1);
        LCD_Send(temp_d + '0', 1);
        LCD_Send(' ', 1);
        LCD_Send('C', 1);

        // --- Dòng 2: In BIT: XXX ---
        LCD_Send(0xC0, 0); 
        LCD_Send('B', 1);
        LCD_Send('I', 1);
        LCD_Send('T', 1);
        LCD_Send(':', 1);
        LCD_Send(' ', 1);

        // Tách và in giá trị RAW
        LCD_Send((raw_val / 100) + '0', 1);
        LCD_Send(((raw_val / 10) % 10) + '0', 1);
        LCD_Send((raw_val % 10) + '0', 1);

        Delay_500ms();
    }
}