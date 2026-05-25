`timescale 1ns / 1ps

module rounding_up (
    input  wire guard,
    input  wire round,
    input  wire sticky,
    input  wire m0,
    output wire roundUp
);
	assign roundUp = guard && (round || sticky || m0);
endmodule

module mantissa_aligner (
    input  wire [47:0] mI,
    output wire [22:0] mUnrounded,
    output wire        guard,
    output wire        round,
    output wire        sticky
);
    assign mUnrounded = mI[47] ? mI[47:24] : mI[46:23];

    assign guard = mI[47] ? mI[23] : mI[22];
    assign round = mI[47] ? mI[22] : mI[21];

    assign sticky = mI[47] ? (|mI[21:0]) : (|mI[20:0]);
endmodule

module final_adder (
    input  wire [22:0] mUnrounded,
    input  wire        roundUp,
    output wire [22:0] mRounded,
    output wire        overflow
);

    wire [23:0] rounded_sum;

    assign rounded_sum = {1'b0, mUnrounded} + roundUp;
    
    assign mRounded = rounded_sum[22:0];
    assign overflow = rounded_sum[23];

endmodule

module fp_exact_multiplier_rounding(
    input [47:0] mI,
    output [22:0] mRounded,
    output overflow 
);

    wire [22:0] mUnrounded;
    wire        guard;
    wire        round;
    wire        sticky;
    wire        roundUp;

    mantissa_aligner u_aligner (
        .mI                 (mI),
        .mUnrounded (mUnrounded),
        .guard          (guard),
        .round          (round),
        .sticky         (sticky)
    );

    rounding_up u_roundUp (
        .guard    (guard),
        .round    (round),
        .sticky   (sticky),
        .m0 (mUnrounded[0]),
        .roundUp     (roundUp)
    );

    final_adder u_adder (
        .mUnrounded (mUnrounded),
        .roundUp           (roundUp),
        .mRounded           (mRounded),
        .overflow           (overflow)
    );

endmodule

module fp_exact_multiplier_multiply (
    input [22:0] mA, mB,
    output [22:0] mP,
    
    output carry
);
    wire [47:0] mRes = {1'b1, mA} * {1'b1, mB};
    wire overflow;
    
    assign carry = mRes[47] | overflow;
    fp_exact_multiplier_rounding u_rounding (
    .mI(mRes), 
    .mRounded(mP), 
    .overflow(overflow));
endmodule

module fp_exact_multiplier_wrapper (
	input wire [31:0] a,
	input wire [31:0] b,
	output wire [31:0] result
);

	fp_exact_multiplier u_fpem (
	.sA(a[31]), 
	.sB(b[31]),
    .eA(a[30:23]),
    .eB(b[30:23]),
	.mA(a[22:0]),
    .mB(b[22:0]),
    .sP(result[31]),
	.eP(result[30:23]),
	.mP(result[22:0]));
endmodule

module fp_exact_multiplier(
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
    
    fp_exact_multiplier_multiply u_mul(.mA(mA), .mB(mB), .carry(carry), .mP(mRes));
    fp_multiplier_exception u_exception(.mA(mA), .mB(mB), .eA(eA), .eB(eB), .out_exception(exception));

    assign sP = sA ^ sB;
    assign eP = exception ? 8'd0 : eRes;
    assign mP = exception ? 23'd0 : mRes;
endmodule
