`timescale 1ns/1ps

module matrix_multiplier #(
    parameter integer N = 4,
    parameter integer DATA_W = 8,
    parameter integer ACC_W = 32
) (
    input  logic                       clk,
    input  logic                       reset,
    input  logic                       start,
    input  logic [N*N*DATA_W-1:0]      a_flat,
    input  logic [N*N*DATA_W-1:0]      b_flat,
    output logic [N*N*ACC_W-1:0]       result_flat,
    output logic [31:0]                cycle_count,
    output logic                       busy,
    output logic                       done
);
    localparam integer PRODUCT_W = 2 * DATA_W;
    localparam integer K_W = (N > 1) ? $clog2(N) : 1;

    logic signed [ACC_W-1:0] accum [0:N-1][0:N-1];
    logic signed [PRODUCT_W-1:0] product [0:N-1][0:N-1];
    logic [K_W-1:0] k_index;
    logic running;

    genvar row;
    genvar col;
    generate
        for (row = 0; row < N; row = row + 1) begin : gen_rows
            for (col = 0; col < N; col = col + 1) begin : gen_cols
                assign product[row][col] =
                    $signed(a_flat[((row*N + k_index)*DATA_W) +: DATA_W]) *
                    $signed(b_flat[((k_index*N + col)*DATA_W) +: DATA_W]);
            end
        end
    endgenerate

    assign busy = running;

    integer i;
    integer j;
    always_ff @(posedge clk) begin
        if (reset) begin
            running <= 1'b0;
            done <= 1'b0;
            k_index <= '0;
            cycle_count <= '0;
            result_flat <= '0;
            for (i = 0; i < N; i = i + 1) begin
                for (j = 0; j < N; j = j + 1) begin
                    accum[i][j] <= '0;
                end
            end
        end else begin
            done <= 1'b0;
            if (!running) begin
                if (start) begin
                    running <= 1'b1;
                    k_index <= '0;
                    cycle_count <= 32'd1;
                    result_flat <= '0;
                    for (i = 0; i < N; i = i + 1) begin
                        for (j = 0; j < N; j = j + 1) begin
                            accum[i][j] <= '0;
                        end
                    end
                end
            end else begin
                cycle_count <= cycle_count + 1'b1;
                for (i = 0; i < N; i = i + 1) begin
                    for (j = 0; j < N; j = j + 1) begin
                        if (k_index == N - 1) begin
                            result_flat[((i*N + j)*ACC_W) +: ACC_W] <=
                                accum[i][j] +
                                {{(ACC_W-PRODUCT_W){product[i][j][PRODUCT_W-1]}},
                                  product[i][j]};
                        end else begin
                            accum[i][j] <= accum[i][j] +
                                {{(ACC_W-PRODUCT_W){product[i][j][PRODUCT_W-1]}},
                                  product[i][j]};
                        end
                    end
                end

                if (k_index == N - 1) begin
                    running <= 1'b0;
                    done <= 1'b1;
                end else begin
                    k_index <= k_index + 1'b1;
                end
            end
        end
    end
endmodule
