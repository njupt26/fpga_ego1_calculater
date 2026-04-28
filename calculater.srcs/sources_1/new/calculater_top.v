`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/04/17 09:56:06
// Design Name: 
// Module Name: calculater_top
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module calculater_top(
       input sys_clk_in,
       input sys_rst_n,
       
       input       key_dot_in,
       
       input [3:0]  Key_Board_Row_i,
	   output[3:0]  Key_Board_Col_o,
       
       output [7:0] seg_cs_pin,
       output [7:0] seg_data_0_pin,
       output [7:0] seg_data_1_pin
    );
    
wire  Key_Flag;
wire  [3:0]Key_Value;
 
wire [31:0] dis_data;  

// key_encode 模块输出信号（数字按键）
wire        key_num0, key_num1, key_num2, key_num3, key_num4;
wire        key_num5, key_num6, key_num7, key_num8, key_num9;
    
// key_encode 模块输出信号（运算符和控制按键）
wire        key_add, key_sub, key_mult, key_div;
wire        key_clr, key_eq;

wire        key_dot;


 // input_control 与 ALU 之间的信号
 wire        calc_start;     // 启动运算
 wire [31:0] operand_a;      // 操作数A
 wire [31:0] operand_b;      // 操作数B
 wire [2:0]  operator;       // 运算符
    
 // ALU 输出信号
 wire        calc_ready;     // 运算完成
 wire [31:0] calc_result;    // 运算结果
 wire        calc_error;     // 运算错误
    
 // 显示接口信号
 wire [7:0]  disp_dp_pos;    // 小数点位置
 wire [3:0]  disp_status;    // 显示状态（可选）

key_filter Ukey_filter(
			.Clk(sys_clk_in),      //50M时钟输入
			.Rst_n(sys_rst_n),    //模块复位
			.key_in(key_dot_in),   //按键输入
		    .key_en(key_dot)
		);
		
Key_Board UKey_Board(
          .Clk(sys_clk_in),
          .Rst_n(sys_rst_n),
          .Key_Board_Row_i(Key_Board_Row_i),
          .Key_Board_Col_o(Key_Board_Col_o),
          .Key_Flag(Key_Flag),
          .Key_Value(Key_Value)
          );
          
// ============================================================
    // 键盘编码模块例化
    // ============================================================
    key_encode u_key_encode (
        .clk       (sys_clk_in),
        .rst_n     (sys_rst_n),
        .Key_Flag  (Key_Flag),
        .Key_Value (Key_Value),
        
        // 数字按键输出
        .key_num0  (key_num0),
        .key_num1  (key_num1),
        .key_num2  (key_num2),
        .key_num3  (key_num3),
        .key_num4  (key_num4),
        .key_num5  (key_num5),
        .key_num6  (key_num6),
        .key_num7  (key_num7),
        .key_num8  (key_num8),
        .key_num9  (key_num9),
        
        // 运算符按键输出
        .key_add   (key_add),
        .key_sub   (key_sub),
        .key_mult  (key_mult),
        .key_div   (key_div),
        
        // 控制按键输出
        .key_clr   (key_clr),
        .key_eq    (key_eq)
    );
    
// ============================================================
    // 输入控制模块例化
    // ============================================================
    input_control u_input_control (
        .clk         (sys_clk_in),
        .rst_n       (sys_rst_n),
        
        // 按键输入
        .key_num0    (key_num0),
        .key_num1    (key_num1),
        .key_num2    (key_num2),
        .key_num3    (key_num3),
        .key_num4    (key_num4),
        .key_num5    (key_num5),
        .key_num6    (key_num6),
        .key_num7    (key_num7),
        .key_num8    (key_num8),
        .key_num9    (key_num9),
        .key_dot     (key_dot),
        .key_add     (key_add),
        .key_sub     (key_sub),
        .key_mult    (key_mult),
        .key_div     (key_div),
        .key_clr     (key_clr),
        .key_eq      (key_eq),
        
        // 运算模块接口
        .calc_ready  (calc_ready),
        .calc_result (calc_result),
        .calc_error  (calc_error),
        .calc_start  (calc_start),
        .operand_a   (operand_a),
        .operand_b   (operand_b),
        .operator    (operator),
        
        // 显示接口
        .disp_data   (dis_data),
        .disp_dp_pos (disp_dp_pos),
        .disp_status (disp_status)
    );
    
// 在顶层模块中的例化
alu u_alu (
    .clk        (sys_clk_in),
    .rst_n      (sys_rst_n),
    .start      (calc_start),
    .operand_a  (operand_a),
    .operand_b  (operand_b),
    .operator   (operator),
    .busy       (alu_busy),
    .result     (calc_result),
    .ready      (calc_ready),
    .error      (calc_error)
);
 
seg7_top Useg7_top(
         .clk(sys_clk_in),
         .rst_n(sys_rst_n),
         .dis_data(dis_data),
         .dp_pos(disp_dp_pos),
        
         .seg_cs_pin(seg_cs_pin),
         .seg_data_0_pin(seg_data_0_pin),
         .seg_data_1_pin(seg_data_1_pin)
        );
endmodule
