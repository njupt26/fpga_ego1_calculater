`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Module Name: input_control
// Description: 输入控制模块 - 管理计算器的输入状态机
//              - 支持数字输入（整数+小数）
//              - 支持小数点输入（最多4位小数）
//              - 支持四则运算
//              - 支持清零和等号运算
//////////////////////////////////////////////////////////////////////////////////

//
//3.14+2.86 =6.00
//(314+286) 
//3.14+2
//314+200

module input_control(
    input           clk,        // 系统时钟
    input           rst_n,      // 异步复位，低电平有效
    
    // 按键输入（来自key_encode模块，脉冲信号）
    input           key_num0, key_num1, key_num2, key_num3, key_num4,
    input           key_num5, key_num6, key_num7, key_num8, key_num9,
    input           key_dot,    // 小数点
    input           key_add,    // 加法
    input           key_sub,    // 减法
    input           key_mult,   // 乘法
    input           key_div,    // 除法
    input           key_clr,    // 清零
    input           key_eq,     // 等号
    
    // 运算模块接口
    input           calc_ready,     // 运算完成标志
    input   [31:0]  calc_result,    // 运算结果（定点数×10000）
    input           calc_error,     // 运算错误（如除零）
    
    output      calc_start,     // 启动运算
    output  reg [31:0] operand_a,   // 操作数A（定点数×10000）
    output  reg [31:0] operand_b,   // 操作数B（定点数×10000）
    output  reg [2:0]  operator,    // 运算符：0=加，1=减，2=乘，3=除
    
    // 显示接口
    output   [31:0] disp_data,   // 待显示数据（定点数×10000） 9999.9999
    output   [7:0]  disp_dp_pos, // 小数点位置（0-3，表示小数位数）
    output  reg [3:0]  disp_status  // 显示状态：0=输入A，1=输入B，2=显示结果
);

    // ============================================================
    // 状态机定义
    // ============================================================
    localparam  IDLE        = 4'd0;  // 空闲/等待输入
    localparam  INPUT_A     = 4'd1;  // 输入第一个操作数
    localparam  INPUT_A_DOT  = 4'd2; // 输入第一个操作数（小数点后）
    localparam  WAIT_OP     = 4'd3;  // 等待运算符
    localparam  INPUT_B     = 4'd4;  // 输入第二个操作数
    localparam  INPUT_B_DOT  = 4'd5; // 输入第二个操作数（小数点后）
    localparam  CALC        = 4'd6;  // 计算中
    localparam  SHOW_RESULT = 4'd7;  // 显示结果
    localparam  ERROR       = 4'd8;  // 错误状态

    reg [3:0]   state, next_state;
    
    // ============================================================
    // 内部寄存器
    // ============================================================
    // 操作数寄存器（整数形式，小数点后4位）
    reg [31:0]  a_reg, b_reg;       // 操作数A和B（×10000）
    reg [31:0]  result_reg;         // 结果寄存器
    
    // 小数位计数
    reg [2:0]   dot_cntA;            // 已输入的小数位数（0-4）
    reg         dot_flagA;           // 小数点标志（是否已输入小数点）

    reg [2:0]   dot_cntB;            // 已输入的小数位数（0-4）
    reg         dot_flagB;           // 小数点标志（是否已输入小数点）    
    // 运算符暂存
    reg [2:0]   op_reg;             // 暂存的运算符
    
    // 显示相关
    reg [31:0]  disp_reg;           // 显示数据寄存器
    reg [7:0]   dp_pos_reg;         // 小数点位置寄存器
    
    // 按键脉冲锁存（避免重复触发）
    reg         calc_start_reg;
    
    // ============================================================
    // 组合逻辑：数字按键合并
    // ============================================================
    wire [3:0] key_num;
    assign key_num = {key_num9, key_num8, key_num7, key_num6, key_num5,
                      key_num4, key_num3, key_num2, key_num1, key_num0};
    
    wire key_digit;
    assign key_digit = (key_num0 | key_num1 | key_num2 | key_num3 | key_num4 |
                        key_num5 | key_num6 | key_num7 | key_num8 | key_num9);
    
    // ============================================================
    // 获取按下的数字值
    // ============================================================
    reg [3:0] pressed_num;
    always @(posedge clk or negedge rst_n) begin
       if (!rst_n) begin
         pressed_num = 4'd0;
       end
       else begin
        if (key_num0) pressed_num = 4'd0;
        else if (key_num1) pressed_num = 4'd1;
        else if (key_num2) pressed_num = 4'd2;
        else if (key_num3) pressed_num = 4'd3;
        else if (key_num4) pressed_num = 4'd4;
        else if (key_num5) pressed_num = 4'd5;
        else if (key_num6) pressed_num = 4'd6;
        else if (key_num7) pressed_num = 4'd7;
        else if (key_num8) pressed_num = 4'd8;
        else if (key_num9) pressed_num = 4'd9;
      end
    end
    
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
                if (key_digit || key_dot)
                    next_state = INPUT_A;
                else if (key_clr)
                    next_state = IDLE;
            end
            
            INPUT_A: begin
                if (key_digit)
                    next_state = INPUT_A;
                else if (key_dot && !dot_flagA && dot_cntA < 4)
                    next_state = INPUT_A_DOT;
                else if (key_add || key_sub || key_mult || key_div)
                    next_state = WAIT_OP;
                else if (key_clr)
                    next_state = IDLE;
                else if (key_eq && a_reg != 32'd0)
                    next_state = SHOW_RESULT;
            end
            
            INPUT_A_DOT: begin
                if (key_digit)
                    next_state = INPUT_A_DOT;
                else if (key_add || key_sub || key_mult || key_div)
                    next_state = WAIT_OP;
                else if (key_clr)
                    next_state = IDLE;
                else if (key_eq)
                    next_state = SHOW_RESULT;
            end
            
            WAIT_OP: begin
                if (key_digit)
                    next_state = INPUT_B;
                else if (key_dot )
                    next_state = IDLE;
                else if (key_clr)
                    next_state = IDLE;
            end
            
            INPUT_B: begin
                if (key_digit)
                    next_state = INPUT_B;
                else if (key_dot && !dot_flagB && dot_cntB < 4)
                    next_state = INPUT_B_DOT;
                else if (key_eq)
                    next_state = CALC;
                else if (key_clr)
                    next_state = IDLE;
            end
            
            INPUT_B_DOT: begin
                if (key_digit)
                    next_state = INPUT_B_DOT;
                else if (key_eq)
                    next_state = CALC;
                else if (key_clr)
                    next_state = IDLE;
            end
            
            CALC: begin
                if (calc_ready)
                    next_state = SHOW_RESULT;
            end
            
            SHOW_RESULT: begin
                if (key_digit || key_dot)
                    next_state = INPUT_A;
                else if (key_add || key_sub || key_mult || key_div) begin
                    // 连续运算：结果作为第一个操作数
                    next_state = WAIT_OP;
                end else if (key_clr)
                    next_state = IDLE;
            end
            
            ERROR: begin
                if (key_clr)
                    next_state = IDLE;
            end
            
            default: next_state = IDLE;
        endcase
    end
    
    // ============================================================
    // 状态机：数据操作
    // ============================================================
    // 小数点位置计算
    reg [3:0] dp_pos_calc;
    reg [3:0] dp_pos_calcA;
    reg [3:0] dp_pos_calcB;
    reg [3:0] dp_pos_calcC;
    reg       dp_mulA;
    reg       dp_mulB;
    wire   [9:0] mulAB;
    
    assign mulAB=(dp_pos_calcC==0)?1:
                 (dp_pos_calcC==1)?10:
                 (dp_pos_calcC==2)?100:1000;
    always @(posedge clk or negedge rst_n) begin
      if(!rst_n)begin
        dp_pos_calc<=0;
        dp_pos_calcA<=0;
        dp_pos_calcB<=0;
        dp_pos_calcC<=0;
        dp_mulA<=1'b0;
        dp_mulB<=1'b0;
      end
      else begin
        if(key_clr) begin
          dp_pos_calcA<=0;
          dp_pos_calcB<=0;
        end
        else begin
          dp_pos_calcA<=dot_cntA;
          dp_pos_calcB<=dot_cntB;       
        end 
        
        case(operator[1:0])
          2'b00,2'b01:begin
            if(dp_pos_calcA>dp_pos_calcB)begin
              dp_pos_calc<=dp_pos_calcA;
              dp_pos_calcC<=dp_pos_calcA-dp_pos_calcB;
              dp_mulB<=1'b1;
            end
            else  if(dp_pos_calcA<dp_pos_calcB)begin
              dp_pos_calc<=dp_pos_calcB;
              dp_pos_calcC<=dp_pos_calcB-dp_pos_calcA;
              dp_mulA<=1'b1;
            end
            else begin
              dp_pos_calc<=dp_pos_calcA;
              dp_pos_calcC<=0;
              dp_mulB<=1'b0;    
              dp_mulA<=1'b0;    
            end
          end
          2'b10:begin
             dp_pos_calc<=dp_pos_calcA+dp_pos_calcB;
             dp_mulB<=1'b0;    
             dp_mulA<=1'b0;  
             dp_pos_calcC<=0;
          end
          2'b11:begin
             if(dp_pos_calcA>dp_pos_calcB)
                dp_pos_calc<=dp_pos_calcA-dp_pos_calcB;
             else if(dp_pos_calcA<dp_pos_calcB)
                dp_pos_calc<=dp_pos_calcB-dp_pos_calcA;
             else
                dp_pos_calc<=0;
                
             dp_mulB<=1'b0;    
             dp_mulA<=1'b0;  
             dp_pos_calcC<=0;         
          end
        endcase
     end
    end
    
    // 更新操作数A
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            a_reg <= 32'd0;
            dot_cntA <= 3'd0;
            dot_flagA <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    dot_cntA <= 3'd0;
                    dot_flagA <= 1'b0;
                    if (key_clr) begin
                        a_reg <= 32'd0;

                    end
                    if (key_digit) begin
                       a_reg <={28'd0, pressed_num};
                    end
                end
                
                INPUT_A, INPUT_A_DOT: begin
                    if (key_digit) begin
                         a_reg <= a_reg * 32'd10 + {28'd0, pressed_num};                       
                         if (dot_cntA < 4&&dot_flagA) dot_cntA <= dot_cntA + 1;
                    end else if (key_dot && !dot_flagA && !key_digit) begin
                        dot_flagA <= 1'b1;
                        dot_cntA <= 3'd0;
                    end
                    else begin
                      a_reg <= a_reg;
                    end
                end
                
                WAIT_OP: begin
                    // 保持A的值不变
                end
                
                SHOW_RESULT: begin
                    if (key_add || key_sub || key_mult || key_div) begin
                        // 连续运算：结果作为新的操作数A
                        a_reg <= result_reg;
                    end else if (key_digit) begin
                        // 新输入：清零并开始新输入
                        a_reg <= 32'd0;
                        dot_cntA <= 3'd0;
                        dot_flagA <= 1'b0;
                    end
                end
            endcase
        end
    end
    
    // 更新操作数B
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            b_reg <= 32'd0;
            dot_cntB <= 3'd0;
            dot_flagB <= 1'b0;
        end else begin
            case (state)
                IDLE: begin
                    dot_cntB <= 3'd0;
                    dot_flagB <= 1'b0;
                    if (key_clr) begin
                      b_reg <= 32'd0;

                    end
                end
                
                WAIT_OP: begin
                    if (key_digit) begin
                       b_reg <={28'd0, pressed_num};
                    end
                    dot_cntB <= 3'd0;
                    dot_flagB <= 1'b0;
                end
                
                INPUT_B, INPUT_B_DOT: begin
                    if (key_digit) begin
                            b_reg <= b_reg * 32'd10 + {28'd0, pressed_num};
                            if (dot_cntB < 4&&dot_flagB) dot_cntB <= dot_cntB + 1;
                    end else if (key_dot && !dot_flagB && !key_digit) begin
                        dot_flagB <= 1'b1;
                        dot_cntB <= 3'd0;
                    end
                    else begin
                      b_reg <=b_reg;
                    end
                end
            endcase
        end
    end
    
    // 运算符暂存
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            op_reg <= 3'd0;
        end else begin
            case (state)
                INPUT_A, INPUT_A_DOT: begin
                    if (key_add) op_reg <= 3'd0;
                    else if (key_sub) op_reg <= 3'd1;
                    else if (key_mult) op_reg <= 3'd2;
                    else if (key_div) op_reg <= 3'd3;
                end
                WAIT_OP: begin
                    if (key_add) op_reg <= 3'd0;
                    else if (key_sub) op_reg <= 3'd1;
                    else if (key_mult) op_reg <= 3'd2;
                    else if (key_div) op_reg <= 3'd3;
                end
            endcase
        end
    end
    
    // 结果寄存器
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            result_reg <= 32'd0;
        end else if (calc_ready) begin
            result_reg <= calc_result;
        end else if (key_clr) begin
            result_reg <= 32'd0;
        end
    end
    
    // 运算启动信号
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            calc_start_reg <= 1'b0;
        end else begin
            if (state == CALC && !calc_start_reg) begin
                calc_start_reg <= 1'b1;
            end else begin
                calc_start_reg <= 1'b0;
            end
        end
    end
    
    // ============================================================
    // 输出赋值
    // ============================================================
    // 运算模块接口
    assign calc_start = calc_start_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            operand_a <= 32'd0;
            operand_b <= 32'd0;
            operator <= 3'd0;
        end else begin
        
            if (state == CALC && !calc_start_reg) begin
                operand_a <= (dp_mulA==1'b1)?a_reg*mulAB:a_reg;
                operand_b <= (dp_mulB==1'b1)?b_reg*mulAB:b_reg;
                operator <= op_reg;
            end
            else if(key_clr)begin
                operand_a <= 32'd0;
                operand_b <= 32'd0;
                operator <= 3'd0;           
            end
        end
    end
    
    // 显示接口
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            disp_reg <= 32'd0;
            dp_pos_reg <= 8'd0;
            disp_status <= 4'd0;
        end else begin
            case (state)
                IDLE:begin
                  disp_reg <= 32'd0;
                  dp_pos_reg <= 8'd0;
                  disp_status <= 4'd0;              
                end
                INPUT_A, INPUT_A_DOT: begin
                    disp_reg <= a_reg;
                    dp_pos_reg <= dp_pos_calcA;
                    disp_status <= 4'd0;  // 显示操作数A
                end
                
                WAIT_OP, INPUT_B, INPUT_B_DOT: begin
                    disp_reg <= b_reg;
                    dp_pos_reg <= dp_pos_calcB;
                    disp_status <= 4'd1;  // 显示操作数B
                end
                
                SHOW_RESULT: begin
                    if (calc_error) begin
                        disp_reg <= 32'd0;
                        disp_status <= 4'd3;  // 错误状态
                    end else begin
                        disp_reg <= result_reg;
                        dp_pos_reg <= dp_pos_calc;   // 固定4位小数显示
                        disp_status <= 4'd2;  // 显示结果
                    end
                end
                
                ERROR: begin
                    disp_reg <= 32'd0;
                    disp_status <= 4'd3;
                end
                
                default: begin
                    disp_reg <= disp_reg;
                    dp_pos_reg <= dp_pos_reg;
                    disp_status <= disp_status;
                end
            endcase
        end
    end
    
    assign disp_data = disp_reg;
    assign disp_dp_pos = dp_pos_reg;

endmodule