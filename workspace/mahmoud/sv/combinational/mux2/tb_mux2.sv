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
            { sel, b, a } = i[2:0];
            #10;
            expected = sel ? b : a;
            if (y !== expected) begin
                $error("FAIL: sel=%b a=%b b=%b | got y=%b, expected=%b", sel, a, b, y, expected);
                errors++;
            end
        end

        if (errors == 0) begin
            $display("PASS: All combinations verified!");
        end else begin
            $fatal(1, "%0d error(s) found.", errors);
        end

        $finish();
    end

endmodule