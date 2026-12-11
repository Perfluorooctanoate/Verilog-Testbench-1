// 4-tap FIR filter: y[n] = C0*x[n] + C1*x[n-1] + C2*x[n-2] + C3*x[n-3]
// 8-bit signed input, 18-bit signed output (4 products of 16 bits, summed).
// Output is registered: y_out after clock edge n corresponds to input x[n].
module fir4 #(
    parameter signed [7:0] C0 = 8'sd1,
    parameter signed [7:0] C1 = 8'sd3,
    parameter signed [7:0] C2 = 8'sd3,
    parameter signed [7:0] C3 = 8'sd1
) (
    input  wire               clk,
    input  wire               rst_n,   // active-low asynchronous reset
    input  wire signed [7:0]  x_in,
    output reg  signed [17:0] y_out
);

    reg signed [7:0] x1, x2, x3;       // previous samples

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x1    <= 8'sd0;
            x2    <= 8'sd0;
            x3    <= 8'sd0;
            y_out <= 18'sd0;
        end else begin
            x1    <= x_in;
            x2    <= x1;
            x3    <= x2;
            y_out <= C0*x_in + C1*x1 + (C2-8'sd1)*x2 + C3*x3;
        end
    end

endmodule
