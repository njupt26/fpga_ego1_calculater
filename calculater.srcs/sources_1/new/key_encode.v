`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/04/17 11:05:25
// Design Name: 
// Module Name: key_encode
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 键盘编码模块 - 将键值解码为具体的按键信号
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// - 输入键值范围: 0-15
// - 按键布局：
//   col0: 1(0),4(1),7(2),*(3)
//   col1: 2(4),5(5),8(6),0(7)
//   col2: 3(8),6(9),9(10),#(11)
//   col3: A(12),B(13),C(14),D(15)
// - 编码规则: 
//   0-9→数字0-9, 
//   10→加(A), 11→减(B), 12→乘(C), 13→除(D), 
//   14→等号(#), 15→清零(*), 16→小数点(新增)
// - 输出为脉冲信号，持续一个时钟周期
//////////////////////////////////////////////////////////////////////////////////

module key_encode(
    input           clk,        // 系统时钟
    input           rst_n,      // 异步复位，低电平有效
    
    input           Key_Flag,   // 按键有效标志（脉冲信号）
    input [3:0]     Key_Value,  // 键值输入（0-15）
    
    // 数字按键输出（0-9）
    output reg      key_num0,
    output reg      key_num1,
    output reg      key_num2,
    output reg      key_num3,
    output reg      key_num4,
    output reg      key_num5,
    output reg      key_num6,
    output reg      key_num7,
    output reg      key_num8,
    output reg      key_num9,
    
    // 运算符按键输出
    output reg      key_add,    // 加法 + (A键)
    output reg      key_sub,    // 减法 - (B键)
    output reg      key_mult,   // 乘法 × (C键)
    output reg      key_div,    // 除法 ÷ (D键)
    
    // 控制按键输出
    output reg      key_clr,    // 清零/复位 (*键)
    output reg      key_eq,     // 等号 = (#键)
    output reg      key_dot     // 小数点 . (新增)
);

    // 按键编码规则
    // Key_Value: 0-9 → 数字按键
    // Key_Value: 10  → 加法 (A)
    // Key_Value: 11  → 减法 (B)
    // Key_Value: 12  → 乘法 (C)
    // Key_Value: 13  → 除法 (D)
    // Key_Value: 14  → 等号 (#)
    // Key_Value: 15  → 清零 (*)
    // Key_Value: 16  → 小数点 (新增，需要扩展Key_Value位宽)

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            // 复位时所有输出清零
            key_num0 <= 1'b0;
            key_num1 <= 1'b0;
            key_num2 <= 1'b0;
            key_num3 <= 1'b0;
            key_num4 <= 1'b0;
            key_num5 <= 1'b0;
            key_num6 <= 1'b0;
            key_num7 <= 1'b0;
            key_num8 <= 1'b0;
            key_num9 <= 1'b0;
            key_add  <= 1'b0;
            key_sub  <= 1'b0;
            key_mult <= 1'b0;
            key_div  <= 1'b0;
            key_clr  <= 1'b0;
            key_eq   <= 1'b0;
            key_dot  <= 1'b0;
        end else begin
            // 仅在按键有效标志有效时进行解码
            if (Key_Flag) begin
                case (Key_Value)
                    // 数字按键 0-9
                    //   col0: 1(0),4(1),7(2),*(3)
                    //   col1: 2(4),5(5),8(6),0(7)
                    //   col2: 3(8),6(9),9(10),#(11)
                    //   col3: A(12),B(13),C(14),D(15)
                    4'd7: key_num0 <= 1'b1;
                    4'd0: key_num1 <= 1'b1;
                    4'd1: key_num2 <= 1'b1;
                    4'd2: key_num3 <= 1'b1;
                    4'd4: key_num4 <= 1'b1;
                    4'd5: key_num5 <= 1'b1;
                    4'd6: key_num6 <= 1'b1;
                    4'd8: key_num7 <= 1'b1;
                    4'd9: key_num8 <= 1'b1;
                    4'd10: key_num9 <= 1'b1;
                    
                    // 运算符按键
                    4'd12: key_add  <= 1'b1;  // A键 - 加法
                    4'd13: key_sub  <= 1'b1;  // B键 - 减法
                    4'd14: key_mult <= 1'b1;  // C键 - 乘法
                    4'd15: key_div  <= 1'b1;  // D键 - 除法
                    
                    // 控制按键
                    4'd3: key_eq   <= 1'b1;  // #键 - 等号
                    4'd11: key_clr  <= 1'b1;  // *键 - 清零
                    
                    default: ; // 无效键值，无输出
                endcase
            end else begin
                // 默认所有输出为0（无按键）
                key_num0 <= 1'b0;
                key_num1 <= 1'b0;
                key_num2 <= 1'b0;
                key_num3 <= 1'b0;
                key_num4 <= 1'b0;
                key_num5 <= 1'b0;
                key_num6 <= 1'b0;
                key_num7 <= 1'b0;
                key_num8 <= 1'b0;
                key_num9 <= 1'b0;
                key_add  <= 1'b0;
                key_sub  <= 1'b0;
                key_mult <= 1'b0;
                key_div  <= 1'b0;
                key_clr  <= 1'b0;
                key_eq   <= 1'b0;
                key_dot  <= 1'b0;
            end
        end
    end

endmodule