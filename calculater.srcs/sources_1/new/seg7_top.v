`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 2026/04/17 10:03:13
// Design Name: 
// Module Name: seg7_top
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


module seg7_top(
        input clk,
        input rst_n,
        input [31:0] dis_data,
        input  [7:0] dp_pos,
        
       output [7:0] seg_cs_pin,
       output [7:0] seg_data_0_pin,
       output [7:0] seg_data_1_pin
        );

wire      [6:0] seg7_0_7bit;
wire      [6:0] seg7_1_7bit;
wire      [3:0] seg7_0_an;
wire      [3:0] seg7_1_an;
wire            seg7_0_dp;
wire            seg7_1_dp;

assign seg_data_0_pin={seg7_0_dp,seg7_0_7bit};    
assign seg_data_1_pin={seg7_1_dp,seg7_1_7bit}; 
assign seg_cs_pin={seg7_0_an,seg7_1_an};
     
  seg7decimal seg7_0(
    .x          (dis_data[31:16]),
    .clk        (clk),
    .clr        (~rst_n),
    .dp_pos     (dp_pos[7:4]),
    .a_to_g     (seg7_0_7bit),
    .an         (seg7_0_an),
    .dp         (seg7_0_dp)
    );

  seg7decimal seg7_1(
    .x          (dis_data[15:0]),
    .clk        (clk),
    .clr        (~rst_n),
    .dp_pos     (dp_pos[3:0]),
    .a_to_g     (seg7_1_7bit),
    .an         (seg7_1_an),
    .dp         (seg7_1_dp)
    );
endmodule
