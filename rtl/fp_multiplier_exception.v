`timescale 1ns / 1ps

module fp_multiplier_exception (
    input [22:0] mA, mB,
    input [7:0] eA, eB,
    output out_exception
);
    assign out_exception = ({eA, mA} == 31'b0 || {eB, mB} == 31'b0 || eA == 8'hff || eB == 8'hff) ? 1'b1 : 1'b0;
endmodule
