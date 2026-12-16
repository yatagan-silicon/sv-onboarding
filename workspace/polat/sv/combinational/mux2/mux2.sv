module mux2(
    input logic a,
    input logic b,
    input logic sel,
    output logic y
);
    assign y = (sel ? b : a); // sel 1 ise y'yi b ye bağla sel 0 ise y'yi a ya bağla.
endmodule
