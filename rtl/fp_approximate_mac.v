`timescale 1ns / 1ps

module fp_approximate_mac(
	input [31:0] a,
	input [31:0] b,
	output [31:0] result,
	output reg done,
	
	input clk,
	input reset,
	input ena
);
	wire [31:0] adder_res;
	wire [31:0] mul_res;
	
	reg [31:0] mul_res_reg;
	reg [31:0] sum;
	
	localparam IDLE = 1'd0, START = 1'd1;
	reg state = IDLE;
	
	always @(posedge clk) begin
	   if(reset) begin 
	    	sum <= 32'd0;
			done <= 1'd0;
			state <= IDLE;
	   end else begin
	       if(state == IDLE) begin
	           if(ena) begin
	               state <= START;

				   mul_res_reg <= mul_res;
	           end
			done = 1'd0;
			end if (state == START) begin
				sum <= adder_res;

				state <= IDLE;
				done <= 1'd1;
			end
	   end
	end
	
	fp_approximate_multiplier_wrapper mul(.a(a), .b(b), .result(mul_res));
	fp_adder_wrapper add(.a(mul_res_reg), .b(sum), .result(adder_res));
	
	assign result = sum;
endmodule