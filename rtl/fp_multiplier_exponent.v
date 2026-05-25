`timescale 1ns / 1ps

module fp_multiplier_exponent (
    input [7:0] exponentA,
    input [7:0] exponentB,
    input carry,
    output [7:0] exponent 
);

    wire [8:0] add_exponent = exponentA + exponentB;
    reg [7:0] tmp_exponent;
    reg [8:0] norm_exponent;
    
    always @(*) begin
        if(add_exponent[8:7] == 2'b00) begin
            tmp_exponent = 8'd0; // underflow
            norm_exponent = 9'd0;
        end else begin
            norm_exponent = add_exponent - 9'd127;
            
            if(norm_exponent[8]) tmp_exponent = 8'hff; // overflow
            else tmp_exponent = norm_exponent + carry;   
        end
    end
    
    assign exponent = tmp_exponent;
endmodule
