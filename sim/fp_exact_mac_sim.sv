`timescale 1ns / 1ps

module fp_exact_mac_sim();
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

    task check_valid(input [31:0] a, input [31:0] b, input [31:0] check, output c);

    shortreal result_sim;
    begin
        result_sim = ($bitstoshortreal(a) * $bitstoshortreal(b));
        accumulator = accumulator + result_sim; 
        c = $shortrealtobits(accumulator) == (check) ? 1 : 0;
        
        if(c == 0) begin
            $display("Predicted:\t%b", accumulator);
            $display("Actual:\t%b", check);
        end 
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
    
    check_valid(in1, in2, out, check_var);
    $display("%d: (%f * %f) + %f = %f is %s", ++display_count,
        $bitstoshortreal(a), 
        $bitstoshortreal(b), tmp, $bitstoshortreal(result),
        check_var == 1 ? "valid" : "invalid");
    end
    endtask

    initial begin
    shortreal c;
        $dumpfile("build/waves.vcd");
        $dumpvars(0, fp_exact_mac_sim);
        reset_mac();
        $display("Start the fp exact mac test");
        run_mac($shortrealtobits(0.25), $shortrealtobits(0.5), c);
        run_mac($shortrealtobits(0.334), $shortrealtobits(0.095), c);
        run_mac($shortrealtobits(25.94), $shortrealtobits(0.5), c);
        reset_mac();
        run_mac($shortrealtobits(-4.53), $shortrealtobits(0.45), c);
        run_mac($shortrealtobits(0.0), $shortrealtobits(1.255), c);
        run_mac($shortrealtobits(-2.4), $shortrealtobits(-1.75), c);
        
        $finish;
    end

    fp_exact_mac u_fp_exact_mac(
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