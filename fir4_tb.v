`timescale 1ns/1ps

// Self-checking testbench for fir4.
// A behavioral reference model computes the expected output for every input
// and compares it to the DUT. Prints PASS or FAIL and writes fir4.vcd.
module fir4_tb;

    localparam signed [7:0] C0 = 8'sd1, C1 = 8'sd3, C2 = 8'sd3, C3 = 8'sd1;

    reg                clk   = 1'b0;
    reg                rst_n = 1'b0;
    reg  signed [7:0]  x_in  = 8'sd0;
    wire signed [17:0] y_out;

    fir4 #(.C0(C0), .C1(C1), .C2(C2), .C3(C3)) dut (
        .clk(clk), .rst_n(rst_n), .x_in(x_in), .y_out(y_out)
    );

    always #5 clk = ~clk;              // 100 MHz clock

    // Reference model state: hist[0] is the newest sample
    reg signed [7:0]  hist [0:3];
    reg signed [17:0] expected;
    integer errors = 0;
    integer checks = 0;
    integer i;

    // Drive one sample, update the model, and check the registered output
    task apply_and_check(input signed [7:0] val);
        begin
            @(negedge clk);
            x_in    = val;
            hist[3] = hist[2];
            hist[2] = hist[1];
            hist[1] = hist[0];
            hist[0] = val;
            expected = C0*hist[0] + C1*hist[1] + C2*hist[2] + C3*hist[3];
            @(posedge clk);
            #1;                        // let nonblocking assignments settle
            checks = checks + 1;
            if (y_out !== expected) begin
                errors = errors + 1;
                $display("FAIL t=%0t x=%0d expected=%0d got=%0d",
                         $time, val, expected, y_out);
            end
        end
    endtask

    initial begin
        $dumpfile("fir4.vcd");
        $dumpvars(0, fir4_tb);

        hist[0] = 0; hist[1] = 0; hist[2] = 0; hist[3] = 0;

        // Reset for three cycles, release away from the clock edge
        repeat (3) @(posedge clk);
        @(negedge clk);
        rst_n = 1'b1;

        // 1. Impulse: output should equal the coefficients 1,3,3,1 then 0
        apply_and_check(8'sd1);
        repeat (5) apply_and_check(8'sd0);

        // 2. Step: output should settle at 8*10 = 80
        repeat (8) apply_and_check(8'sd10);

        // 3. Extremes: most negative and most positive inputs (width check)
        repeat (4) apply_and_check(8'sh80);   // -128
        repeat (4) apply_and_check(8'sd127);

        // 4. Random inputs
        for (i = 0; i < 200; i = i + 1)
            apply_and_check($random);

        if (errors == 0)
            $display("PASS: %0d checks, 0 errors", checks);
        else
            $display("FAIL: %0d errors in %0d checks", errors, checks);

        $finish;
    end

endmodule
