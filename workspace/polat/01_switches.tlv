\m4_TLV_version 1d -p verilog --bestsv --noline: tl-x.org
\SV
   m4_include_lib(['https://raw.githubusercontent.com/os-fpga/Virtual-FPGA-Lab/3760a43f58573fbcf7b7893f13c8fa01da6260fc/tlv_lib/fpga_includes.tlv'])
   m4_lab()

// -------------------------- KODU AŞAĞIYA YAZIN ---------------------------



assign slideswitch = {5'b0, 1'b0, 9'b010101011 ,1'b1};
assign led = {13'b0, slideswitch[1], 1'b0, slideswitch[0]};










// -------------------------------------------------------------------------

\TLV
   /board
      m4+board(/board, /fpga, 3, ['*'])
\SV
   endmodule