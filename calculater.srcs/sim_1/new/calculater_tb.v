`timescale 1ns/1ps
//////////////////////////////////////////////////////////////////////////////////
// Testbench: calculater_tb
// Description: 计算器系统整体仿真测试（使用Key_Board_model模拟按键）
// 测试内容：
//   1. 简单加法：1 + 2 = 3
//   2. 简单减法：5 - 3 = 2
//   3. 简单乘法：2 × 3 = 6
//   4. 简单除法：8 ÷ 2 = 4
//   5. 连续运算：3 + 4 = 7，再 + 2 = 9
//   6. 清零功能测试
//   7. 复合数字输入：12 + 34 = 46
//////////////////////////////////////////////////////////////////////////////////

module calculater_tb();

    // ============================================================
    // 信号定义
    // ============================================================
    reg         Clk;
    reg         Rst_n;
    reg [3:0]   Key_Row;
    wire [3:0]  Key_Col;
    reg         key_dot_in;
    wire        Key_Flag;
    wire [3:0]  Key_Value;
    
    wire [7:0]  seg_cs_pin;
    wire [7:0]  seg_data_0_pin;
    wire [7:0]  seg_data_1_pin;
    
    // ============================================================
    // 实例化被测模块
    // ============================================================
    calculater_top uut (
        .sys_clk_in         (Clk),
        .sys_rst_n          (Rst_n),
        .key_dot_in         (key_dot_in),
        .Key_Board_Row_i    (Key_Row),
        .Key_Board_Col_o    (Key_Col),
        .seg_cs_pin         (seg_cs_pin),
        .seg_data_0_pin     (seg_data_0_pin),
        .seg_data_1_pin     (seg_data_1_pin)
    );
    
    // ============================================================
    // 实例化按键仿真模型
    // ============================================================
    /*
    Key_Board_model Key_Board_model_inst (
        .Key_Col (Key_Col),
        .Key_Row (Key_Row)
    );
    */
    // ============================================================
    // 提取内部信号用于监控（通过层次化引用）
    // ============================================================
    wire [31:0] uut_disp_data = uut.dis_data;
    wire [15:0]  uut_disp_dp_pos = (uut.u_input_control.disp_dp_pos==0)?1:
                                   (uut.u_input_control.disp_dp_pos==1)?10:
                                   (uut.u_input_control.disp_dp_pos==2)?100:
                                   (uut.u_input_control.disp_dp_pos==3)?1000:10000;
    wire [3:0]  uut_disp_status = uut.disp_status;
    wire        uut_calc_start = uut.calc_start;
    wire [31:0] uut_operand_a = uut.operand_a;
    wire [31:0] uut_operand_b = uut.operand_b;
    wire [2:0]  uut_operator = uut.operator;
    wire        uut_calc_ready = uut.calc_ready;
    wire [31:0] uut_calc_result = uut.calc_result;
    wire        uut_calc_error = uut.calc_error;
    wire [9:0]   uut_dot_cntA= (uut.u_input_control.dot_cntA==0)?1:
                              (uut.u_input_control.dot_cntA==1)?10:
                              (uut.u_input_control.dot_cntA==2)?100:1000;
    wire [9:0]  uut_dot_cntB= (uut.u_input_control.dot_cntB==0)?1:
                               (uut.u_input_control.dot_cntB==1)?10:
                               (uut.u_input_control.dot_cntB==2)?100:1000;
    // ============================================================
    // 时钟生成（100MHz）
    // ============================================================
    initial Clk = 1;
    always #5 Clk = ~Clk;  // 10ns周期，100MHz
    
    // ============================================================
    // 按键按下任务（使用row/col坐标）
    // row: 0-3, col: 0-3
    // ============================================================
    reg [15:0] myrand;
	reg [3:0] Key_Row_r;
	reg key_row_sel;
	reg [1:0]now_col,now_row;
	
    initial begin
		now_col = 0;
		now_row = 0;
		key_row_sel = 0;
		myrand = 0;	
	end
	
  always@(*)
	if(key_row_sel)
		case(now_row)
			2'd0:Key_Row = {1'b1,1'b1,1'b1,Key_Col[now_col]};
			2'd1:Key_Row = {1'b1,1'b1,Key_Col[now_col],1'b1};
			2'd2:Key_Row = {1'b1,Key_Col[now_col],1'b1,1'b1};
			2'd3:Key_Row = {Key_Col[now_col],1'b1,1'b1,1'b1};
		endcase	
    else
		Key_Row = Key_Row_r;
	
    task press_key;
		input [1:0]row,col;
		begin
			key_row_sel = 0;
			Key_Row_r = 4'b1111;
			Key_Row_r[row] = 0;
			now_row = row;
			repeat(20)begin
				myrand = {$random} % 65536;
				#myrand Key_Row_r[row] = ~Key_Row_r[row];
			end
			key_row_sel = 1;
			now_col = col;
			#22000000;
			key_row_sel = 0;
			Key_Row_r = 4'b1111;
			repeat(20)begin
				myrand = {$random} % 65536;
				#myrand Key_Row_r[row] = ~Key_Row_r[row];
			end
			Key_Row_r = 4'b1111;			
			#22000000;		
		end
	endtask
    
    // ============================================================
    // 简化按键任务（使用小梅哥开发板按键布局）
    // 按键布局假设：
    //   col0: 1,4,7,*
    //   col1: 2,5,8,0
    //   col2: 3,6,9,#
    //   col3: A,B,C,D
                     //   col0: 1(0),4(1),7(2),*(3)
                    //   col1: 2(4),5(5),8(6),0(7)
                    //   col2: 3(8),6(9),9(10),#(11)
                    //   col3: A(12),B(13),C(14),D(15)
    // ============================================================
    
    // 数字按键
    task press_1; begin press_key(2'd0, 2'd0); end endtask
    task press_2; begin press_key(2'd0, 2'd1); end endtask
    task press_3; begin press_key(2'd0, 2'd2); end endtask
    task press_4; begin press_key(2'd1, 2'd0); end endtask
    task press_5; begin press_key(2'd1, 2'd1); end endtask
    task press_6; begin press_key(2'd1, 2'd2); end endtask
    task press_7; begin press_key(2'd2, 2'd0); end endtask
    task press_8; begin press_key(2'd2, 2'd1); end endtask
    task press_9; begin press_key(2'd2, 2'd2); end endtask
    task press_0; begin press_key(2'd3, 2'd1); end endtask
    
    // 运算符按键（根据实际映射调整）
    task press_add; begin press_key(2'd3, 2'd0); end endtask  // A键
    task press_sub; begin press_key(2'd3, 2'd1); end endtask  // B键
    task press_mul; begin press_key(2'd3, 2'd2); end endtask  // C键
    task press_div; begin press_key(2'd3, 2'd3); end endtask  // D键
    task press_eq;  begin press_key(2'd0, 2'd3); end endtask  // #键
    task press_clr; begin press_key(2'd2, 2'd3); end endtask  // *键
    
        // 小数点按键任务（独立按键，非矩阵键盘）
    task press_dot;
        begin
            // 按下小数点
            key_dot_in = 0;
            // 模拟按键抖动（随机延时）
            repeat(20) begin
                myrand = {$random} % 65536;
                #myrand;
            end
            // 保持按下状态（20ms左右，即20000000ps）
            #22000000;
            // 释放小数点
            key_dot_in = 1;
            // 释放抖动
            repeat(20) begin
                myrand = {$random} % 65536;
                #myrand;
            end
            // 等待按键稳定
            #22000000;
        end
    endtask
    // ============================================================
    // 输入数字序列任务
    // ============================================================
    task input_number;
        input [15:0] num;
        reg [15:0] temp;
        reg [3:0] digit;
        integer i;
        begin
            temp = num;
            // 将数字转换为字符串逐位输入
            // 简化处理：直接按顺序输入各位数字
            // 这里需要根据实际数字位数处理
            case (num)
                0: press_0();
                1: press_1();
                2: press_2();
                3: press_3();
                4: press_4();
                5: press_5();
                6: press_6();
                7: press_7();
                8: press_8();
                9: press_9();
                10: begin press_1(); press_0(); end
                12: begin press_1(); press_2(); end
                23: begin press_2(); press_3(); end
                34: begin press_3(); press_4(); end
                46: begin press_4(); press_6(); end
                50: begin press_5(); press_0(); end
                100: begin press_1(); press_0(); press_0(); end
                default: begin
                    // 逐位输入
                    i = 0;
                    temp = num;
                    while (temp > 0) begin
                        digit = temp % 10;
                        case (digit)
                            0: press_0();
                            1: press_1();
                            2: press_2();
                            3: press_3();
                            4: press_4();
                            5: press_5();
                            6: press_6();
                            7: press_7();
                            8: press_8();
                            9: press_9();
                        endcase
                        temp = temp / 10;
                        i = i + 1;
                    end
                end
            endcase
        end
    endtask
    
    // ============================================================
    // 显示结果检查任务
    // ============================================================
    task check_result;
        input [31:0] expected_value;
        input [3:0]  expected_dp;
        integer wait_cnt;
        begin
            // 等待计算完成（最多等待5ms）
            wait_cnt = 0;
            while (!uut_calc_ready && wait_cnt < 500) begin
                #10000;
                wait_cnt = wait_cnt + 1;
            end
            
            #100000;  // 等待显示稳定
            
            if (uut_disp_data == expected_value && uut_disp_dp_pos == expected_dp) begin
                $display("? PASS: %d (×10000) = %.4f, DP=%d", 
                         expected_value, expected_value/10000.0, expected_dp);
            end else begin
                $display("? FAIL: Expected %d (%.4f), Got %d (%.4f)", 
                         expected_value, expected_value/10000.0,
                         uut_disp_data, uut_disp_data/10000.0);
                $display("  DP: Expected %d, Got %d", expected_dp, uut_disp_dp_pos);
            end
        end
    endtask
    
    // ============================================================
    // 显示当前状态任务
    // ============================================================
    task show_status;
        begin
            $display("----------------------------------------");
            $display("Time = %t", $time);
            $display("State = %d, Status = %d", uut.u_input_control.state, uut_disp_status);
            $display("A = %d (%f)", uut_operand_a,$itor(uut_operand_a)/uut_dot_cntA);
            $display("B = %d (%f)", uut_operand_b, $itor(uut_operand_b)/uut_dot_cntB);
            $display("Result = %d (%f)", uut_calc_result, $itor(uut_calc_result)/uut_disp_dp_pos);
            $display("Display = %d (%f)", uut_disp_data,  $itor(uut_disp_data)/uut_disp_dp_pos);
            $display("----------------------------------------");
        end
    endtask
    
    // ============================================================
    // 主测试流程
    // ============================================================
    initial begin
        Key_Row_r = 4'b1111;
        Rst_n = 0;
        key_dot_in = 1;      // 添加这一行
        #200 Rst_n = 1;
        $display("\n========== 计算器仿真测试开始 ==========\n");
        $display("注意：需要确保键盘映射与实际按键一致\n");
        // 等待复位完成
        #20000;
        /*
        $display("\n========== 按键测试 ==========\n");
        press_0();
        #20000000;
        press_1();
        #20000000;
        press_2();
        #20000000;
        press_3();
        #20000000;
        press_4();
        #20000000;
        press_5();
        #20000000;
        press_6();
        #20000000;
        press_7();
        #20000000;
        press_8();
        #20000000;
        press_9();
        #20000000;   
        press_add();
        #20000000;
        press_sub();
        #20000000;
        press_mul();
        #20000000;
        press_div();
        #20000000;
        press_eq();
        #20000000;
        press_clr();
        #20000000;   
        */   
        /*  
        // ========================================================
        // 测试1：简单加法 1 + 2 = 3
        // ========================================================
        #20000000;
        $display("\n>>> 测试1: 1 + 2 = 3");
        press_1();
        #20000000;
        press_add();
        #20000000;
        press_2();
        #20000000;
        press_eq();
        #500000;
        check_result(32'd30000, 4'd0);  // 3 × 10000 = 30000
        show_status();
        
        press_clr();
        #50000000;
        
        // ========================================================
        // 测试2：简单减法 5 - 3 = 2
        // ========================================================
        $display("\n>>> 测试2: 5 - 3 = 2");
        press_5();
        #20000000;
        press_sub();
        #20000000;
        press_3();
        #20000000;
        press_eq();
        #500000;
        check_result(32'd20000, 4'd0);  // 2 × 10000 = 20000
        show_status();
        
        press_clr();
        #50000000;
        
        // ========================================================
        // 测试3：简单乘法 2 × 3 = 6
        // ========================================================
        $display("\n>>> 测试3: 2 × 3 = 6");
        press_2();
        #20000000;
        press_mul();
        #20000000;
        press_3();
        #20000000;
        press_eq();
        #500000;
        check_result(32'd60000, 4'd0);  // 6 × 10000 = 60000
        show_status();
        
        press_clr();
        #50000000;
        
        // ========================================================
        // 测试4：简单除法 8 ÷ 2 = 4
        // ========================================================
        $display("\n>>> 测试4: 8 ÷ 2 = 4");
        press_8();
        #20000000;
        press_div();
        #20000000;
        press_2();
        #20000000;
        press_eq();
        #500000;
        check_result(32'd40000, 4'd0);  // 4 × 10000 = 40000
        show_status();
        
        press_clr();
        #50000000;
        
        // ========================================================
        // 测试5：复合数字 12 + 34 = 46
        // ========================================================
        $display("\n>>> 测试5: 12 + 34 = 46");
        press_1();
        #20000000;
        press_2();
        #20000000;
        press_add();
        #20000000;
        press_3();
        #20000000;
        press_4();
        #20000000;
        press_eq();
        #500000;
        check_result(32'd460000, 4'd0);  // 46 × 10000 = 460000
        show_status();
        
        press_clr();
        #50000000;
        
        // ========================================================
        // 测试6：连续运算 3 + 4 = 7，再 + 2 = 9
        // ========================================================
        $display("\n>>> 测试6: 连续运算 3 + 4 = 7, 再 + 2 = 9");
        press_3();
        #20000000;
        press_add();
        #20000000;
        press_4();
        #20000000;
        press_eq();
        #500000;
        check_result(32'd70000, 4'd0);  // 7 × 10000 = 70000
        show_status();
        
        // 继续运算
        press_add();
        #20000000;
        press_2();
        #20000000;
        press_eq();
        #500000;
        check_result(32'd90000, 4'd0);  // 9 × 10000 = 90000
        show_status();
        
        press_clr();
        #50000000;
        
    
       // ========================================================
        // 测试7：小数点功能 3.14 + 2.86 = 6.00
        // ========================================================
        $display("\n>>> 测试7: 小数点功能 3.14 + 2.86 = 6.00");
        press_3();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_4();
        #20000000;
        press_add();
        #20000000;
        press_2();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_8();
        #20000000;
        press_6();
        #20000000;
        press_eq();
        #500000;
        // 期望结果：6.00 → 600（如果设计采用固定小数点2位表示）
       // check_result(32'd600, 4'd2);  // 注意小数点位置可能需要调整
        show_status();
        
        press_clr();
        #50000000;
      // ========================================================
        // 测试8：小数点功能 3.14 -2.86 = 0.28
        // ========================================================
        $display("\n>>> 测试8: 小数点功能 3.14 + 2.86 = 0.28");
        press_3();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_4();
        #20000000;
        press_sub();
        #20000000;
        press_2();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_8();
        #20000000;
        press_6();
        #20000000;
        press_eq();
        #500000;
        // 期望结果：6.00 → 600（如果设计采用固定小数点2位表示）
       // check_result(32'd600, 4'd2);  // 注意小数点位置可能需要调整
        show_status();
        
        press_clr();
        #50000000; 
        
       // ========================================================
        // 测试9：小数点功能 3.14 x2.86 = 8.9804
        // ========================================================
        $display("\n>>> 测试9: 小数点功能 3.14 x 2.86 = 8.9804");
        press_3();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_4();
        #20000000;
        press_mul();
        #20000000;
        press_2();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_8();
        #20000000;
        press_6();
        #20000000;
        press_eq();
        #500000;
        // 期望结果：6.00 → 600（如果设计采用固定小数点2位表示）
       // check_result(32'd600, 4'd2);  // 注意小数点位置可能需要调整
        show_status();
        
        press_clr();
        #50000000;  
        
        // ========================================================
        // 测试10：小数点功能 3.14 +2 = 5.14
        // ========================================================
        $display("\n>>> 测试10: 小数点功能 3.14 + 2 = 5.14");
        press_3();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_4();
        #20000000;
        press_add();
        #20000000;
        press_2();
        #20000000;
        press_eq();
        #500000;
        show_status();
        
        press_clr();
        #50000000;   
        
        // ========================================================
        // 测试11：小数点功能 3.14 -2.1 = 1.04
        // ========================================================
        $display("\n>>> 测试11: 小数点功能 3.14 - 2.1 = 1.04");
        press_3();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_4();
        #20000000;
        press_sub();
        #20000000;
        press_2();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_eq();
        #500000;
        show_status();
        
        press_clr();
        #50000000;  
        
        // ========================================================
        // 测试12：小数点功能 3.14 *2.1 = 6.594
        // ========================================================
        $display("\n>>> 测试12: 小数点功能 3.14 * 2.1 = 6.594");
        press_3();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_4();
        #20000000;
        press_mul();
        #20000000;
        press_2();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_eq();
        #500000;
        show_status();
        
        press_clr();
        #50000000;  
        */ 
        // ========================================================
        // 测试13：小数点功能 3.14 /2 = 1.57
        // ========================================================
        $display("\n>>> 测试13: 小数点功能 3.14 / 2 =1.57");
        press_3();
        #20000000;
        press_dot();          // 小数点
        #20000000;
        press_1();
        #20000000;
        press_4();
        #20000000;
        press_div();
        #20000000;
        press_2();
        #20000000;
        press_eq();
        #500000;
        show_status();
        
        press_clr();
        #50000000;                         
        // ========================================================
        // 测试完成
        // ========================================================
        $display("\n========== 仿真测试完成 ==========\n");
        $finish;
    end

    

    
    // ============================================================
    // 实时监控显示
    // ============================================================
    /*
    always @(posedge Clk) begin
        if (uut_calc_ready) begin
            $display("@%t: Calculation complete - Result = %d (%.4f)", 
                     $time, uut_calc_result, uut_calc_result/10000.0);
        end
        if (uut_calc_error) begin
            $display("@%t: ERROR detected!", $time);
        end
        if (Key_Flag) begin
            $display("@%t: Key pressed - Value = %d", $time, Key_Value);
        end
    end
   */
endmodule