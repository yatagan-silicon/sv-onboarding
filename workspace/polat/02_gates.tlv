\m4_TLV_version 1d -p verilog --bestsv --noline: tl-x.org
\SV
   m4_include_lib(['https://raw.githubusercontent.com/os-fpga/Virtual-FPGA-Lab/3760a43f58573fbcf7b7893f13c8fa01da6260fc/tlv_lib/fpga_includes.tlv'])
   m4_lab()

// -------------------------- KODU AŞAĞIYA YAZIN ---------------------------

assign slideswitch = {10'b0, 2'b10, 2'b10, 2'b10};

// AND Kapısı
assign led[4] = slideswitch[0] & slideswitch[1];

//OR Kapısı
assign led[2] = slideswitch[2] | slideswitch[3];

// XOR Kapısı
assign led[6] = slideswitch[4] ^ slideswitch[5];


// -------------------------------------------------------------------------

\TLV
   /board
      m4+board(/board, /fpga, 3, ['*'])
\SV
   endmodule