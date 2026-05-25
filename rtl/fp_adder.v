`timescale 1ns / 1ps

module alignment_swap(
    input [31:0] A, B,
    output [30:0] nSmall, nBig,
    output sO
); 

    wire sA = A[31];
    wire sB = B[31];
    
    wire [7:0] eA = A[30:23];
    wire [7:0] eB = B[30:23];
    
    wire [22:0] mA = A[22:0];
    wire [22:0] mB = B[22:0];
    
    wire swap = (eA < eB) || ((eA == eB) && (mA < mB));
    
    assign nSmall = swap ? A[30:0] : B[30:0];
    assign nBig = swap ? B[30:0] : A[30:0];
    assign sO = swap ? sB : sA;
endmodule

module alignment_shift (
    input [7:0] eBig, eSmall,
    input [23:0] mSmall,
    
    output [49:0] mSmall_shifted
);

    wire [7:0] eDiff = eBig - eSmall;
    
    assign mSmall_shifted = {mSmall, 26'b0} >> eDiff;
endmodule

module alignment_pack(
    input [23:0] mBig_in,
    input [49:0] mSmall_shifted,
    
    output [26:0] mBig_out,
    output [26:0] mSmall_out
);

    wire sticky = |mSmall_shifted[22:0];
    
    assign mBig_out = {mBig_in, 3'b0};
    assign mSmall_out = {mSmall_shifted[49:24], mSmall_shifted[23] | sticky};

endmodule

module fp_adder_alignment (
	input sA, sB,
	input [7:0] eA, eB, 
	input [22:0] mA, mB,
	
	output sO, 
	output [7:0] eRef,
	output [26:0] mBig, mSmall
);

    wire [30:0] nSmall, nBig;
    wire [49:0] mSmall_shifted;
    wire hbSmall = !(nSmall[30:23] == 8'd0);
    wire hbBig = !(nBig[30:23] == 8'd0);

    alignment_swap u_swap (.A({sA, eA, mA}), .B({sB, eB, mB}), .nSmall(nSmall),
    .nBig(nBig), .sO(sO));
    
    alignment_shift u_shift(.eBig(nBig[30:23]), .eSmall(nSmall[30:23]),
    .mSmall({hbSmall, nSmall[22:0]}), .mSmall_shifted(mSmall_shifted));
    
    alignment_pack u_pack(.mBig_in({hbBig, nBig[22:0]}),
    .mSmall_shifted(mSmall_shifted), .mBig_out(mBig),
    .mSmall_out(mSmall));
  
    assign eRef = nBig[30:23];
endmodule

module lod_stage #(parameter IN_WIDTH = 32) (
    input [IN_WIDTH - 1:0] in,
    output shift,
    output [IN_WIDTH/2-1:0] out
);
    localparam HALF = IN_WIDTH / 2;
    
    wire highbits_zero = (in[IN_WIDTH-1:HALF] == 0);
    
    assign shift = highbits_zero;
    assign out = highbits_zero ? in[HALF-1:0] : in[IN_WIDTH-1:HALF];
endmodule

module normalize_lod(
    input [31:0] in,
    output [4:0] shift_total
);
    wire [15:0] w16;
    wire [7:0] w8;
    wire [3:0] w4;
    wire [1:0] w2;
    wire [0:0] w1;
    
    wire s16, s8, s4, s2, s1;
    
    lod_stage #(.IN_WIDTH(32)) u_st32 (
        .in(in), 
        .shift(s16), 
        .out(w16)
    );

    lod_stage #(.IN_WIDTH(16)) u_st16 (
        .in(w16), 
        .shift(s8), 
        .out(w8)
    );

    lod_stage #(.IN_WIDTH(8)) u_st8 (
        .in(w8), 
        .shift(s4), 
        .out(w4)
    );

    lod_stage #(.IN_WIDTH(4)) u_st4 (
        .in(w4), 
        .shift(s2), 
        .out(w2)
    );

    lod_stage #(.IN_WIDTH(2)) u_st2 (
        .in(w2), 
        .shift(s1), 
        .out(w1)
    );

    assign shift_total = {s16, s8, s4, s2, s1} + 5'd1;
endmodule

module normalize_norm (
    input [27:0] sum,
    input [7:0] exp,
    input [4:0] shift_total, // Input from LZD
    
    output reg [26:0] mO,
    output reg [7:0] eO
);

    always @(*) begin       
        if(sum[27]) begin
            mO = {sum[27:2], sum[1] | sum[0]};
            eO = exp + 1'b1;
        end 
        else if(sum[26]) begin
            mO = sum[26:0];
            eO = exp;
        end 
        else begin
            if(sum == 0) begin
                mO = 27'd0;
                eO = 8'd0;
            end else begin
                mO = sum[26:0] << shift_total;
                eO = exp - shift_total;
            end
        end
    end
endmodule

module fp_adder_normalize (
	input [27:0] sum,
	input [7:0] exp,
	
	output [26:0] mO,
	output [7:0] eO
);

    wire [4:0] shift_total;
    
    normalize_lod u_lod (
        .in({sum[25:0], 6'b0}),
        .shift_total(shift_total)
    );

    normalize_norm u_norm (
        .sum(sum),
        .exp(exp),
        .shift_total(shift_total),
        .mO(mO),
        .eO(eO)
    );
endmodule

module rounding_roundup(
    input [26:0] mI,
    output [24:0] mRounded
);
    wire g = mI[2];
    wire r = mI[1];
    wire s = mI[0];
    
    wire roundUp = g && (r || s || mI[3]);
    assign mRounded = {1'b0, mI[26:3]} + roundUp;
endmodule

module rounding_norm(
    input [24:0] mRounded,
    input [7:0] eI,
    input mZero,
    output reg [22:0] mO,
    output reg [7:0] eO
);
    always @(*) begin
        if(mRounded[24]) begin
            mO = mRounded[23:1];
            eO = eI + 1'b1;
        end else begin
            mO = mRounded[22:0];
            eO = eI;
        end
        
        if(mZero) begin
            mO = 0;
            eO = 0;
        end
    end
endmodule

module fp_adder_rounding (
    input [26:0] mI,
    input [7:0] eI,
    input sI,
    
    output [22:0] mO,
    output [7:0] eO,
    output sO
);
    wire [24:0] mRounded;
    wire mZero = mI == 26'b0;
    
    rounding_roundup u_roundup (
        .mI(mI),
        .mRounded(mRounded)
    );
    
     rounding_norm u_norm (
    .mRounded(mRounded),
    .eI(eI),
    .mZero(mZero),
    .mO(mO),
    .eO(eO));
    
    assign sO = mZero ? 0 : sI;
endmodule

module fp_adder_add (
    input [26:0] mBig,
    input [26:0] mSmall,
    input op,
    
    output [27:0] sum
);
    assign sum = op ? mBig - mSmall : mBig + mSmall;
endmodule

module fp_adder (
    input sA,
    input sB,
    input [7:0] eA,
    input [7:0] eB,
    input [22:0] mA,
    input [22:0] mB,
    
    output sO,
    output [7:0] eO,
    output [22:0] mO
);

	wire [7:0] eTmp;
	wire [26:0] mBig;
	wire [26:0] mSmall;
	wire [27:0] sum;
	wire sTmp;
	
	wire [26:0] mNorm;
	wire [7:0] eNorm;
	
	fp_adder_alignment u_align (
	.sA(sA), .sB(sB), .eA(eA), .eB(eB), .mA(mA), .mB(mB),
	.sO(sTmp), .eRef(eTmp), .mBig(mBig), .mSmall(mSmall)
	);
	
	fp_adder_add u_add (
	.mBig(mBig),
	.mSmall(mSmall),
	.op(sA ^ sB),
	
	.sum(sum));
	
	fp_adder_normalize u_norm(
	.sum(sum),
	.exp(eTmp),
	
	.mO(mNorm),
	.eO(eNorm));
	
	fp_adder_rounding u_round(.mI(mNorm), .eI(eNorm), .sI(sTmp), 
	               .mO(mO), .eO(eO), .sO(sO));
endmodule

module fp_adder_wrapper(
	input wire [31:0] a,
	input wire [31:0] b,
	output wire [31:0] result
);
	
	fp_adder fp_a (
	.sA(a[31]),
    .sB(b[31]),
    .eA(a[30:23]),
    .eB(b[30:23]),
    .mA(a[22:0]),
    .mB(b[22:0]),
    .sO(result[31]),
    .eO(result[30:23]),
    .mO(result[22:0]));
endmodule