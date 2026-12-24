`timescale 1ns/1ps

module basys3_top (
    input  logic        clk,
    input  logic        btnC,
    input  logic        btnU,
    output logic [15:0] led,
    output logic [6:0]  seg,
    output logic        dp,
    output logic [3:0]  an
);
    localparam logic [127:0] MATRIX_A = {
        -8'sd1, -8'sd2, -8'sd3, -8'sd4,
        -8'sd1, 8'sd1, 8'h80, 8'sd127,
        8'sd2, 8'sd1, 8'sd0, -8'sd1,
        8'sd4, 8'sd3, 8'sd2, 8'sd1
    };
    localparam logic [127:0] MATRIX_B = {
        8'sd1, -8'sd3, -8'sd1, 8'sd2,
        8'sd0, 8'sd4, 8'sd2, -8'sd1,
        8'sd1, 8'sd1, 8'sd3, 8'sd0,
        -8'sd2, 8'sd0, 8'sd1, 8'sd5
    };

    logic start_delayed;
    logic [31:0] cycle_count;
    logic [511:0] result_flat;
    logic busy;
    logic done;
    logic completed;
    logic [15:0] refresh_counter;
    logic [3:0] digit;
    logic [31:0] result_checksum;
    integer result_index;

    always_ff @(posedge clk) begin
        if (btnC) begin
            start_delayed <= 1'b0;
            refresh_counter <= '0;
            completed <= 1'b0;
        end else begin
            start_delayed <= btnU;
            refresh_counter <= refresh_counter + 1'b1;
            if (btnU && !start_delayed) begin
                completed <= 1'b0;
            end else if (done) begin
                completed <= 1'b1;
            end
        end
    end

    matrix_multiplier #(.N(4), .DATA_W(8), .ACC_W(32)) accelerator (
        .clk(clk),
        .reset(btnC),
        .start(btnU && !start_delayed),
        .a_flat(MATRIX_A),
        .b_flat(MATRIX_B),
        .result_flat(result_flat),
        .cycle_count(cycle_count),
        .busy(busy),
        .done(done)
    );

    always @* begin
        result_checksum = '0;
        for (result_index = 0; result_index < 16; result_index = result_index + 1) begin
            result_checksum = result_checksum ^
                result_flat[result_index*32 +: 32];
        end
    end

    always @* begin
        case (refresh_counter[15:14])
            2'd0: begin
                an = 4'b1110;
                digit = cycle_count[3:0];
            end
            2'd1: begin
                an = 4'b1101;
                digit = cycle_count[7:4];
            end
            2'd2: begin
                an = 4'b1011;
                digit = cycle_count[11:8];
            end
            default: begin
                an = 4'b0111;
                digit = cycle_count[15:12];
            end
        endcase

        case (digit)
            4'h0: seg = 7'b1000000;
            4'h1: seg = 7'b1111001;
            4'h2: seg = 7'b0100100;
            4'h3: seg = 7'b0110000;
            4'h4: seg = 7'b0011001;
            4'h5: seg = 7'b0010010;
            4'h6: seg = 7'b0000010;
            4'h7: seg = 7'b1111000;
            4'h8: seg = 7'b0000000;
            4'h9: seg = 7'b0010000;
            4'hA: seg = 7'b0001000;
            4'hB: seg = 7'b0000011;
            4'hC: seg = 7'b1000110;
            4'hD: seg = 7'b0100001;
            4'hE: seg = 7'b0000110;
            default: seg = 7'b0001110;
        endcase
    end

    assign dp = 1'b1;
    assign led = {result_checksum[13:0], busy, completed};
endmodule
