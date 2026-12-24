`timescale 1ns/1ps

module matrix_multiplier_tb;
    localparam integer N = 4;
    localparam integer DATA_W = 8;
    localparam integer ACC_W = 32;

    logic clk = 1'b0;
    logic reset = 1'b1;
    logic start = 1'b0;
    logic [N*N*DATA_W-1:0] a_flat = '0;
    logic [N*N*DATA_W-1:0] b_flat = '0;
    logic [N*N*ACC_W-1:0] result_flat;
    logic [31:0] cycle_count;
    logic busy;
    logic done;

    integer signed a_values [0:N*N-1];
    integer signed b_values [0:N*N-1];
    integer signed expected [0:N*N-1];
    integer signed sum;
    integer i;
    integer j;
    integer k;

    always #5 clk = ~clk;

    matrix_multiplier #(.N(N), .DATA_W(DATA_W), .ACC_W(ACC_W)) dut (
        .clk(clk),
        .reset(reset),
        .start(start),
        .a_flat(a_flat),
        .b_flat(b_flat),
        .result_flat(result_flat),
        .cycle_count(cycle_count),
        .busy(busy),
        .done(done)
    );

    task automatic run_and_check;
        begin
            for (i = 0; i < N; i = i + 1) begin
                for (j = 0; j < N; j = j + 1) begin
                    sum = 0;
                    for (k = 0; k < N; k = k + 1) begin
                        sum = sum + a_values[i*N+k] * b_values[k*N+j];
                    end
                    expected[i*N+j] = sum;
                end
            end

            @(negedge clk);
            start = 1'b1;
            @(negedge clk);
            start = 1'b0;
            wait (done);
            #1;
            if (cycle_count !== 32'd5) begin
                $fatal(1, "expected 5 launch-to-completion cycles, got %0d", cycle_count);
            end
            if (busy !== 1'b0) begin
                $fatal(1, "busy remained asserted after completion");
            end
            for (i = 0; i < N*N; i = i + 1) begin
                if ($signed(result_flat[i*ACC_W +: ACC_W]) !== expected[i]) begin
                    $fatal(1, "result[%0d] expected %0d, got %0d",
                           i, expected[i], $signed(result_flat[i*ACC_W +: ACC_W]));
                end
            end
            @(negedge clk);
        end
    endtask

    initial begin
        #12;
        reset = 1'b0;

        a_values[0] = 1;   a_values[1] = 2;   a_values[2] = 3;   a_values[3] = 4;
        a_values[4] = -1;  a_values[5] = 0;   a_values[6] = 1;   a_values[7] = 2;
        a_values[8] = 127; a_values[9] = -128; a_values[10] = 1; a_values[11] = -1;
        a_values[12] = -4; a_values[13] = -3; a_values[14] = -2; a_values[15] = -1;
        b_values[0] = 5;   b_values[1] = 1;    b_values[2] = 0;  b_values[3] = -2;
        b_values[4] = 0;   b_values[5] = 3;    b_values[6] = 1;  b_values[7] = 1;
        b_values[8] = -1;  b_values[9] = 2;    b_values[10] = 4; b_values[11] = 0;
        b_values[12] = 2;  b_values[13] = -1;  b_values[14] = -3; b_values[15] = 1;
        for (i = 0; i < N*N; i = i + 1) begin
            a_flat[i*DATA_W +: DATA_W] = a_values[i][DATA_W-1:0];
            b_flat[i*DATA_W +: DATA_W] = b_values[i][DATA_W-1:0];
        end
        run_and_check();

        for (i = 0; i < N*N; i = i + 1) begin
            a_values[i] = (i % 2 == 0) ? -128 : 127;
            b_values[i] = (i % 3 == 0) ? 127 : -128;
            a_flat[i*DATA_W +: DATA_W] = a_values[i][DATA_W-1:0];
            b_flat[i*DATA_W +: DATA_W] = b_values[i][DATA_W-1:0];
        end
        run_and_check();

        $display("PASS: signed 4x4 matrix multiplication and cycle count");
        $finish;
    end
endmodule
