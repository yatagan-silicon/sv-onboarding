\m4_TLV_version 1d -p verilog --bestsv --noline: tl-x.org
\SV
   m4_include_lib(['https://raw.githubusercontent.com/os-fpga/Virtual-FPGA-Lab/3760a43f58573fbcf7b7893f13c8fa01da6260fc/tlv_lib/fpga_includes.tlv'])
   m4_lab()

// -------------------------- KODU AŞAĞIYA YAZIN ---------------------------

   assign slideswitch = {14'b0, 1'b0, 1'b1};

   logic a, b, g_and, g_or, g_xor;
                  
   assign a = slideswitch[0];
   assign b = slideswitch[1];

   assign g_and = a & b;
   assign g_or = a | b;
   assign g_xor = a ^ b;

   assign led = {9'b0, g_xor, g_or, g_and, 4'b0};

// -------------------------------------------------------------------------

\TLV
   /board
      m4+board(/board, /fpga, 3, ['*'])
\SV
   endmodule