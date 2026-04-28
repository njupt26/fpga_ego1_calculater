`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: alu
// Description: 算术逻辑单元 - 实现定点数四则运算
//              - 定点数格式：32位有符号整数，实际值 = 寄存器值 / 10000
//              - 支持加法、减法、乘法、除法
//              - 运算精度：±0.0001（保留4位小数）
//              - 流水线设计，多周期完成运算
//////////////////////////////////////////////////////////////////////////////////
`define N(n)                       [(n)-1:0]
`define XLEN   32

module alu(
    input           clk,        // 系统时钟
    input           rst_n,      // 异步复位，低电平有效
    
    input           start,      // 启动运算（脉冲信号）
    input   [31:0]  operand_a,  // 操作数A（定点数×10000）
    input   [31:0]  operand_b,  // 操作数B（定点数×10000）
    input   [2:0]   operator,   // 运算符：0=加，1=减，2=乘，3=除
    
    output  reg     busy,       // 运算中标志
    output  reg [31:0] result,  // 运算结果（定点数×10000）
    output  reg     ready,      // 结果有效标志（脉冲）
    output  reg     error       // 运算错误标志（除零、溢出等）
);

    // ============================================================
    // 参数定义
    // ============================================================
    localparam SCALE = 32'd10000;  // 定点数缩放因子
    
    // 运算符编码
    localparam OP_ADD = 3'd0;
    localparam OP_SUB = 3'd1;
    localparam OP_MUL = 3'd2;
    localparam OP_DIV = 3'd3;
    
    // 运算状态机
    localparam IDLE      = 3'd0;
    localparam ADD_SUB   = 3'd1;
    localparam MUL_STAGE1= 3'd2;
    localparam MUL_STAGE2= 3'd3;
    localparam DIV_STAGE1= 3'd4;
    localparam DIV_STAGE2= 3'd5;
    localparam DIV_STAGE3= 3'd6;
    localparam DONE      = 3'd7;
    
    localparam  STAGE_LIST = 32'h0101_0101;//32'b00000000_00000000_00000000_00000000;
    
    // ============================================================
    // 内部信号定义
    // ============================================================
    reg [2:0]   state, next_state;
    reg [2:0]   op_reg;             // 暂存运算符
    reg [31:0]  a_reg, b_reg;       // 暂存操作数
    
    // 乘法相关信号
    reg [63:0]  mul_temp;
    reg [31:0]  mul_result;
    
    // 除法相关信号
    reg `N(`XLEN)    dividend, divisor;
    reg              vld; 
    wire             ack;
	wire `N(`XLEN)   quo,rem;
	
    // 加减法结果
    reg [31:0]  addsub_result;
    reg         addsub_overflow;
    
    // ============================================================
    // 状态机：时序逻辑
    // ============================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state <= IDLE;
        end else begin
            state <= next_state;
        end
    end
    
    // ============================================================
    // 状态机：组合逻辑（状态转移）
    // ============================================================
    always @(*) begin
        next_state = state;
        case (state)
            IDLE: begin
                if (start) begin
                    case (operator)
                        OP_ADD, OP_SUB: next_state = ADD_SUB;
                        OP_MUL:         next_state = MUL_STAGE1;
                        OP_DIV: begin   
                          if(b_reg==0)  
                             next_state = DONE;   
                          else 
                             next_state = DIV_STAGE1;
                        end
                        default:      next_state = IDLE;
                       
                    endcase
                end
            end
            
            ADD_SUB:    next_state = DONE;
            
            MUL_STAGE1: next_state = MUL_STAGE2;
            MUL_STAGE2: next_state = DONE;
            
            DIV_STAGE1: next_state = DIV_STAGE2;
            DIV_STAGE2: next_state = DIV_STAGE3;
            DIV_STAGE3: if(ack) next_state = DONE;
            
            DONE:       next_state = IDLE;
            
            default:    next_state = IDLE;
        endcase
    end
    
    // ============================================================
    // 输入锁存
    // ============================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_reg <= 32'd0;
            b_reg <= 32'd0;
            op_reg <= 3'd0;
        end else if (start && state == IDLE) begin
            a_reg <= operand_a;
            b_reg <= operand_b;
            op_reg <= operator;
        end
    end
    
    // ============================================================
    // 加法/减法运算
    // ============================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            addsub_result <= 32'd0;
            addsub_overflow <= 1'b0;
        end else if (state == ADD_SUB) begin
            if (op_reg == OP_ADD) begin
                {addsub_overflow, addsub_result} <= {1'b0, a_reg} + {1'b0, b_reg};
            end else begin
                {addsub_overflow, addsub_result} <= {1'b0, a_reg} - {1'b0, b_reg};
            end
        end
    end
    
    // ============================================================
    // 乘法运算
    // ============================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mul_temp <= 64'd0;
            mul_result <= 32'd0;
        end else begin
            case (state)
                MUL_STAGE1: begin
                    mul_temp <= $signed(a_reg) * $signed(b_reg);
                end
                
                MUL_STAGE2: begin
                    if (mul_temp[63] == 1'b1) begin
                        mul_result <= -(((-mul_temp) + SCALE/2) / SCALE);
                    end else begin
                        mul_result <= mul_temp[31:0];
                    end
                end
                
                default: begin
                    mul_temp <= 64'd0;
                    mul_result <= 32'd0;
                end
            endcase
        end
    end
    
    // ============================================================
    // 除法运算 - 使用非阻塞赋值的正确实现
    // ============================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            vld<=1'b0;
            dividend<=0;
            divisor<=0;
        end else begin
            case (state)
                DIV_STAGE1: begin
                  dividend<=a_reg;
                  divisor<=b_reg; 
                  vld<=1'b1;                
                end
                
                DIV_STAGE2: begin
                  vld<=1'b0;    
                end
                
                default: begin
                    // 保持状态
                end
            endcase
        end
    end
    
    // ============================================================
    // 结果输出
    // ============================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            result <= 32'd0;
            error <= 1'b0;
        end else begin
            case (state)
                DONE: begin
                    case (op_reg)
                        OP_ADD, OP_SUB: begin
                            result <= addsub_result;
                            error <= addsub_overflow;
                        end
                        OP_MUL: begin
                            result <= mul_result;
                            error <= 1'b0;
                        end
                        OP_DIV: begin
                           if(b_reg==0) begin
                            result <= 0;
                            error <= 1'b1;
                           end
                           else begin
                             result <= quo[31:0];
                             error <= 1'b0;                          
                           end
                        end
                        default: begin
                            result <= 32'd0;
                            error <= 1'b0;
                        end
                    endcase
                end
            endcase
        end
    end
    
    // ============================================================
    // 状态标志输出
    // ============================================================
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            busy <= 1'b0;
            ready <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    busy <= 1'b0;
                    ready <= 1'b0;
                end
                
                DONE: begin
                    busy <= 1'b0;
                    ready <= 1'b1;
                end
                
                default: begin
                    busy <= 1'b1;
                    ready <= 1'b0;
                end
            endcase
        end
    end
    
divfunc 
	#(
	    .XLEN         (    `XLEN                                       ),
		.STAGE_LIST   (    STAGE_LIST                                  )
	
	) i_div (
	    .clk          (    clk                                         ),
		.rst          (    ~rst_n                                         ),
		
		.a            (    dividend                                    ),
		.b            (    divisor                                     ),
		.vld          (    vld                                         ),
		
		.quo          (    quo                                         ),
		.rem          (    rem                                         ),
        .ack          (    ack                                         )		
	
	);

endmodule