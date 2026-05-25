`timescale 1ns / 1ps

module fp_approximate_mac_sim();
    reg clk = 0;
    reg [31:0] a = 32'd0;
    reg [31:0] b = 32'd0;
    reg ena = 0;
    wire done;
    wire [31:0] result;
    reg reset = 1;

    reg [31:0] display_count = 0;

    shortreal accumulator = 0.0;
    task reset_mac();
    begin
        accumulator = 0.0;
        @(posedge clk);
        reset = 1;
        @(posedge clk);
        reset = 0;
        $display("MAC is reset");
    end
    endtask

    task run_mac(input [31:0] in1, in2, output [31:0] out);
    begin
    bit check_var;
    shortreal tmp;
    
    tmp = $bitstoshortreal(result);
    a = in1;
    b = in2;
    @(posedge clk);

    ena = 1;
    @(posedge clk);
    ena = 0;

    @(posedge done);

    out = result;
    accumulator = accumulator + ($bitstoshortreal(a) * $bitstoshortreal(b));
    
    $display("%d: (%f * %f) + %f = %f (%f actual)", ++display_count,
        $bitstoshortreal(a), 
        $bitstoshortreal(b), tmp, $bitstoshortreal(result), accumulator);
    end
    endtask

    initial begin
    shortreal c;
        $dumpfile("build/waves.vcd");
        $dumpvars(0, fp_approximate_mac_sim);
        reset_mac();
        $display("Start the fp approximate mac test");
        run_mac($shortrealtobits(0.25), $shortrealtobits(0.5), c);
        run_mac($shortrealtobits(0.334), $shortrealtobits(0.095), c);
        run_mac($shortrealtobits(25.94), $shortrealtobits(0.5), c);
        reset_mac();
        run_mac($shortrealtobits(-4.53), $shortrealtobits(0.45), c);
        run_mac($shortrealtobits(0.0), $shortrealtobits(1.255), c);
        run_mac($shortrealtobits(-2.4), $shortrealtobits(-1.75), c);
        
        $finish;
    end

    fp_approximate_mac u_fp_approximate_mac(
	.a(a),
	.b(b),
	.result(result),
	.done(done),
	.clk(clk),
	.reset(reset),
	.ena(ena)
    );

    always #1 clk = ~clk;
endmodule