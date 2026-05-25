`timescale 1ns / 1ps

module fp_approximate_multiplier_wrapper(
    input [31:0] a,
    input [31:0] b,
    output [31:0] result
);
    fp_approximate_multiplier u_fplm(.sA(a[31]), 
	.sB(b[31]),
    .eA(a[30:23]),
    .eB(b[30:23]),
	.mA(a[22:0]),
    .mB(b[22:0]),
    .sP(result[31]),
	.eP(result[30:23]),
	.mP(result[22:0]));
endmodule

module log_multiplier (
    input [22:0] mA, mB,
    output [22:0] mP,
    output msb_ab);
    
    wire [23:0] mALog = (mA[22] == 1'b0) ? {1'b0, mA[22:0]} : {2'b11, mA[22:1]};
    wire [23:0] mBLog = (mB[22] == 1'b0) ? {1'b0, mB[22:0]} : {2'b11, mB[22:1]};
    
    wire [23:0] mABLog = mALog + mBLog;
    
    assign mP = (mABLog[23] == 0) ? mABLog[22:0] : {mABLog[21:0], 1'b0};
    assign msb_ab = mABLog[23];
    
endmodule

module log_carry (
    input msb_a, msb_b, msb_ab,
    output carry
);
    assign carry = ~(~(msb_a & msb_b) & (~(msb_a | msb_b) | msb_ab));
endmodule

module fp_approximate_multiplier_multiply(
    input [22:0] mA, mB,
    
    output [22:0] mP,
    output carry
    );
    
    wire msb_ab;
    log_multiplier u_logm(.mA(mA), .mB(mB), .mP(mP), .msb_ab(msb_ab));
    
    log_carry u_carry(.msb_a(mA[22]), .msb_b(mB[22]), .msb_ab(msb_ab), 
    .carry(carry));
endmodule

module fp_approximate_multiplier(
    input sA,
    input sB,
    input [7:0] eA,
    input [7:0] eB,
    input [22:0] mA,
    input [22:0] mB,
    
    output sP,
    output [7:0] eP,
    output [22:0] mP
    );
    
    wire carry;
    wire [22:0] mRes;
    wire [7:0] eRes;
    wire exception;
    
    fp_multiplier_exponent u_exponent(.exponentA(eA), .exponentB(eB), .carry(carry),
    .exponent(eRes));
    
    fp_approximate_multiplier_multiply u_mul(.mA(mA), .mB(mB), .carry(carry), .mP(mRes));
    fp_multiplier_exception u_exception(.mA(mA), .mB(mB), .eA(eA), .eB(eB), .out_exception(exception));

    assign sP = sA ^ sB;
    assign eP = exception ? 8'd0 : eRes;
    assign mP = exception ? 23'd0 : mRes;
endmodule