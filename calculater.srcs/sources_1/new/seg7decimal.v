`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Modified seg7decimal module with decimal point control
//////////////////////////////////////////////////////////////////////////////////

module seg7decimal(
    input [15:0] x,
    input clk,
    input clr,
    input [3:0] dp_pos,      // 小数点位置（新增）
    output reg [6:0] a_to_g,
    output reg [3:0] an,
    output reg dp            // 改为reg类型，可控制
);

    wire [1:0] s;     
    reg [3:0] digit;
    wire [3:0] aen;
    reg [19:0] clkdiv;
    
    // 小数点控制
    reg dp_ctrl;
    
    assign s = clkdiv[19:18];
    assign aen = 4'b1111;
    
    // 小数点位置控制
    always @(*) begin
        case (s)
            2'd0: dp_ctrl = (dp_pos == 4'd0) ? 1'b1 : 1'b0;
            2'd1: dp_ctrl = (dp_pos == 4'd1) ? 1'b1 : 1'b0;
            2'd2: dp_ctrl = (dp_pos == 4'd2) ? 1'b1 : 1'b0;
            2'd3: dp_ctrl = (dp_pos == 4'd3) ? 1'b1 : 1'b0;
            default: dp_ctrl = 1'b0;
        endcase
    end
    
    // 4选1多路选择器
    always @(posedge clk or posedge clr) begin
        if (clr) begin
            digit <= 4'd0;
        end else begin
            case(s)
                0: digit <= x[15:12];
                1: digit <= x[11:8];
                2: digit <= x[7:4];
                3: digit <= x[3:0];
                default: digit <= x[3:0];
            endcase
        end
    end
    
    // 7段译码
    always @(*) begin
        case(digit)
            4'h0: a_to_g = 7'b0111111;
            4'h1: a_to_g = 7'b0000110;
            4'h2: a_to_g = 7'b1011011;
            4'h3: a_to_g = 7'b1001111;
            4'h4: a_to_g = 7'b1100110;
            4'h5: a_to_g = 7'b1101101;
            4'h6: a_to_g = 7'b1111101;
            4'h7: a_to_g = 7'b0000111;
            4'h8: a_to_g = 7'b1111111;
            4'h9: a_to_g = 7'b1101111;
            4'hA: a_to_g = 7'b1110111;
            4'hB: a_to_g = 7'b1111100;
            4'hC: a_to_g = 7'b1110011;
            4'hD: a_to_g = 7'b1011110;
            4'hE: a_to_g = 7'b1111001;
            4'hF: a_to_g = 7'b1110001;
            default: a_to_g = 7'b1111111;
        endcase
    end
    
    // 位选信号
    always @(*) begin
        an = 4'b0000;
        if (aen[s] == 1)
            an[s] = 1;
    end
    
    // 小数点输出
    always @(*) begin
        dp = dp_ctrl;
    end
    
    // 时钟分频
    always @(posedge clk or posedge clr) begin
        if (clr)
            clkdiv <= 0;
        else
            clkdiv <= clkdiv + 1;
    end

endmodule