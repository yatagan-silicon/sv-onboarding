`timescale 1ns/1ps

module tb_mux2;
    logic a, b, sel, y, expected;
    int errors = 0;

    mux2 dut (
        .a (a),
        .b (b),
        .sel (sel),
        .y (y)
    );

    initial begin
        $dumpfile("mux2.vcd");
        $dumpvars(0, tb_mux2);

        for (int i = 0; i < 8; i++) begin
            {sel, a, b} = i[2:0];
            expected = sel ? b : a;
            #10;
            if (y !== expected) begin
                $error("FAIL: a=%b, b=%b, sel=%b | expected=%b, got=%b", a, b, sel, expected, y);
                errors++;
            end
        end

        if (errors != 0) begin
            $fatal(1, "FAIL: got %0d errors", errors);
        end else begin
            $display("PASS: All variations have been tested!");
        end

        $finish();
    end


endmodule

