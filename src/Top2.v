module mkTop2 (
  input clk100mhz, // 100 MHZ clock
  input reset,
  input [3:0] btn,

  output [7:0] led
);

  reg [31:0] DO;

  BlockRAM#(
    .ADDR_WIDTH(12),
    .DATA_WIDTH(32),
    .INIT_FILE("Mem.mem")
  ) blockRAM (
    .CLK(clk100mhz),
    .DI(32'hxxxxxxxx),
    .ADDR(12'h001),
    .WE(1'b0),
    .RE(1'b1),
    .DO(DO)
  );

  assign led = DO[23:16];

  always @(posedge clk100mhz) begin
    DO <= DO+1;
  end
endmodule
