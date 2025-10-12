
module mkTop (
  input clk100mhz, // 100 MHZ clock
  input reset,

  output tx,
  input rx,
  output [7:0] led
);

  wire clk83mhz;
  wire clk200mhz;
  wire clk333mhz;
  wire clk333mhz90;

  (* mark_debug="true" *) wire RST_N;
  clk_wiz pll (
    .clk_in1(clk100mhz),
    .clk_out1(clk83mhz),        // 100mhz
    .clk_out2(clk200mhz),    // 200mhz
    .clk_out3(clk333mhz),    // 333mhz
    .clk_out4(clk333mhz90),// 333mhz @ 90°
    .reset(reset),
    .locked(RST_N)
  );

  wire RST;
  assign RST = !RST_N;

  Core inst (
    .out(tx),
    .in0(rx),
    .clock(clk83mhz),
    .reset(RST)
  );

endmodule
