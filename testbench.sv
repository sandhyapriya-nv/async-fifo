`timescale 1ns/1ns
module tb;
  reg wclk = 0, rclk = 0, wrst_n = 0, rrst_n = 0, wr_en = 0, rd_en = 0;
  reg [7:0] wdata = 0;
  wire [7:0] rdata;
  wire full, empty;

  reg [7:0] expected [0:1023];   // scoreboard
  integer wcount = 0, rcount = 0, errors = 0;
  integer wmode = 0, rmode = 0;  // 0 = off, 1 = always, 2 = random
  reg saw_full = 0;

  async_fifo #(.DW(8), .AW(3)) dut (.*);

  always #5 wclk = ~wclk;   // 100 MHz
  always #8 rclk = ~rclk;   // 62.5 MHz, unrelated to wclk

  // Drive inputs on the falling edge
  always @(negedge wclk) begin
    wr_en <= (wmode == 1) || (wmode == 2 && ($urandom % 2));
    wdata <= $urandom;
  end
  always @(negedge rclk)
    rd_en <= (rmode == 1) || (rmode == 2 && ($urandom % 2));

  // Record accepted writes
  always @(posedge wclk) if (wrst_n) begin
    if (full) saw_full = 1;
    if (wr_en && !full) begin
      expected[wcount] = wdata;
      wcount = wcount + 1;
    end
  end

  // Check accepted reads
  always @(posedge rclk) if (rrst_n && rd_en && !empty) begin
    if (rdata !== expected[rcount]) begin
      errors = errors + 1;
      $display("ERROR t=%0t got=%h exp=%h", $time, rdata, expected[rcount]);
    end
    rcount = rcount + 1;
  end

  // ---------- Assertions (immediate, checked on the falling edge) ----------
  integer afails = 0;
  reg [3:0] pwbin = 0, prbin = 0, pwgray = 0, prgray = 0;
  reg pfull = 0, pempty = 1;

  always @(negedge wclk) begin
    if (wrst_n) begin
      assert (((dut.wgray ^ pwgray) & ((dut.wgray ^ pwgray) - 4'd1)) == 0 || dut.wgray == pwgray)
        else begin afails = afails + 1; $error("write Gray pointer changed >1 bit"); end
      assert (!(pfull && wr_en) || dut.wbin == pwbin)
        else begin afails = afails + 1; $error("write accepted while full"); end
      assert (((dut.wbin - dut.rbin) & 4'hF) <= 8)
        else begin afails = afails + 1; $error("FIFO overflow"); end
    end
    pwbin = dut.wbin; pwgray = dut.wgray; pfull = full;
  end

  always @(negedge rclk) begin
    if (rrst_n) begin
      assert (((dut.rgray ^ prgray) & ((dut.rgray ^ prgray) - 4'd1)) == 0 || dut.rgray == prgray)
        else begin afails = afails + 1; $error("read Gray pointer changed >1 bit"); end
      assert (!(pempty && rd_en) || dut.rbin == prbin)
        else begin afails = afails + 1; $error("read accepted while empty"); end
    end
    prbin = dut.rbin; prgray = dut.rgray; pempty = empty;
  end

  // ---------- Functional coverage (manual counters) ----------
  integer c_full = 0, c_empty = 0, c_wr_full = 0, c_rd_empty = 0, c_both = 0, c_wrap = 0;
  integer hit = 0;

  always @(posedge wclk) if (wrst_n) begin
    if (full)           c_full = c_full + 1;
    if (full && wr_en)  c_wr_full = c_wr_full + 1;
    if (wr_en && rd_en) c_both = c_both + 1;
    if (wr_en && !full && dut.wbin[2:0] == 3'd7) c_wrap = c_wrap + 1;
  end

  always @(posedge rclk) if (rrst_n) begin
    if (empty)          c_empty = c_empty + 1;
    if (empty && rd_en) c_rd_empty = c_rd_empty + 1;
  end

  initial begin
    $dumpfile("dump.vcd");
    $dumpvars(0, tb);
    #30 wrst_n = 1; rrst_n = 1;

    wmode = 1; rmode = 0; #200;    // fill until full
    wmode = 0; rmode = 1; #300;    // drain until empty
    wmode = 2; rmode = 2; #2000;   // random traffic
    wmode = 0; rmode = 1; #400;    // final drain

    hit = (c_full > 0) + (c_empty > 0) + (c_wr_full > 0) +
          (c_rd_empty > 0) + (c_both > 0) + (c_wrap > 0);
    $display("full=%0d empty=%0d write_when_full=%0d", c_full, c_empty, c_wr_full);
    $display("read_when_empty=%0d read_and_write=%0d wraparound=%0d", c_rd_empty, c_both, c_wrap);
    $display("functional_coverage=%0d%%", hit * 100 / 6);
    $display("assertion_failures=%0d", afails);
    $display("writes=%0d reads=%0d errors=%0d saw_full=%0d empty=%0d",
             wcount, rcount, errors, saw_full, empty);
    if (errors == 0 && afails == 0 && wcount == rcount && saw_full && empty)
      $display("TEST PASSED");
    else
      $display("TEST FAILED");
    $finish;
  end
endmodule
