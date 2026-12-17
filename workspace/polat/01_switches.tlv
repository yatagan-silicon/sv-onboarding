\m4_TLV_version 1d -p verilog --bestsv --noline: tl-x.org
\SV
   m4_include_lib(['https://raw.githubusercontent.com/os-fpga/Virtual-FPGA-Lab/3760a43f58573fbcf7b7893f13c8fa01da6260fc/tlv_lib/fpga_includes.tlv'])
   m4_lab()

// -------------------------- KODU AŞAĞIYA YAZIN ---------------------------

assign slideswitch ={12'b0,4'b1111};

assign led [15:4] = 12'b0;
assign led[0] = slideswitch[0];
assign led[1] = slideswitch[1];
assign led[2] = slideswitch[2];
assign led[3] = slideswitch[3];



// -------------------------------------------------------------------------

\TLV
   /board
      m4+board(/board, /fpga, 3, ['*'])
\SV
   endmodule