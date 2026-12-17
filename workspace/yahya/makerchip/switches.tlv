\m4_TLV_version 1d -p verilog --bestsv --noline: tl-x.org
\SV
   m4_include_lib(['https://raw.githubusercontent.com/os-fpga/Virtual-FPGA-Lab/3760a43f58573fbcf7b7893f13c8fa01da6260fc/tlv_lib/fpga_includes.tlv'])
   m4_lab()

// -------------------------- KODU AŞAĞIYA YAZIN ---------------------------
                   
assign slideswitch ={12'b0,1'b1,1'b1,1'b1,1'b1};
assign led= {12'b0,slideswitch[3],slideswitch[2],slideswitch[1],slideswitch[0]};


// -------------------------------------------------------------------------

\TLV
   /board
      m4+board(/board, /fpga, 3, ['*'])
\SV
   endmodule
