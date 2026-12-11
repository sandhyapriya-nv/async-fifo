`timescale 1ns/1ns
// Asynchronous FIFO: Gray-code pointers + 2-flop synchronizers
module async_fifo #(
  parameter DW = 8,   // data width
  parameter AW = 3    // address width (depth = 2^AW, AW >= 2)
)(
  input               wclk, wrst_n, wr_en,
  input      [DW-1:0] wdata,
  output reg          full,
  input               rclk, rrst_n, rd_en,
  output     [DW-1:0] rdata,
  output reg          empty
);
  reg [DW-1:0] mem [0:(1<<AW)-1];
  reg [AW:0] wbin, wgray, rbin, rgray;   // one extra bit for full/empty
  reg [AW:0] rgray_s1, rgray_s2;         // read pointer in write domain
  reg [AW:0] wgray_s1, wgray_s2;         // write pointer in read domain

  // Write domain
  wire [AW:0] wbin_next  = wbin + (wr_en & ~full);
  wire [AW:0] wgray_next = (wbin_next >> 1) ^ wbin_next;

  always @(posedge wclk)
    if (wr_en && !full) mem[wbin[AW-1:0]] <= wdata;

  always @(posedge wclk or negedge wrst_n)
    if (!wrst_n) begin
      wbin <= 0; wgray <= 0; full <= 0;
      rgray_s1 <= 0; rgray_s2 <= 0;
    end else begin
      wbin <= wbin_next;
      wgray <= wgray_next;
      rgray_s1 <= rgray;
      rgray_s2 <= rgray_s1;
      full <= (wgray_next == {~rgray_s2[AW:AW-1], rgray_s2[AW-2:0]});
    end

  // Read domain
  wire [AW:0] rbin_next  = rbin + (rd_en & ~empty);
  wire [AW:0] rgray_next = (rbin_next >> 1) ^ rbin_next;

  assign rdata = mem[rbin[AW-1:0]];

  always @(posedge rclk or negedge rrst_n)
    if (!rrst_n) begin
      rbin <= 0; rgray <= 0; empty <= 1;
      wgray_s1 <= 0; wgray_s2 <= 0;
    end else begin
      rbin <= rbin_next;
      rgray <= rgray_next;
      wgray_s1 <= wgray;
      wgray_s2 <= wgray_s1;
      empty <= (rgray_next == wgray_s2);
    end
endmodule
