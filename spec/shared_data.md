# Shared TDM data direction

Set shared_sd on i2s_if before starting the agent. Use slot_stream or i2s_slot_stream_seq to schedule the forward and return windows. Connect sd to the resolved data pin through sd_oe and connect sd_in to that same pin. Connect the responder output to the resolved pin and enable release_unused on every responder. For multiple peers give each peer disjoint return windows and use matching frame layouts.

A nonzero width begins at the first or last eligible bit according to its alignment flag. The controller checks that the forward and reverse windows are disjoint on every slot before generating clocks. It drives only the forward window, releases through return windows and padding, and keeps the data pin released during sync-only clocks and after the transfer. BCLK and WS timing still follows slot_stream. This configuration models digital turnaround and assumes the harness and peer meet their timing constraints.

Returns are packed as before. With check_release enabled, flag bit 2 marks a driven bit in a window assigned to neither direction. Flag bit 0 also marks a mismatch between the forward bit and the observed resolved value while the controller drives. The normal X and Z return diagnostics still apply. Check release against a floating net when this diagnostic is enabled.

The example assigns the first half of slot zero to the controller and the second half to the responder. Slot one has only a reverse window. Configure the peer layouts and connect its return driver before using the sequence.

~~~systemverilog
  import i2s_vip_pkg::*;
  logic clk,rst_n;
  tri data_pin;
  i2s_if bus(clk,rst_n);
  assign data_pin=bus.sd_oe ? bus.sd : 1'bz;
  assign bus.sd_in=data_pin;
  task automatic example(i2s_agent agent);
    i2s_slot_stream_seq seq=new();
    bus.shared_sd=1;
    seq.command.p_channels=2; seq.command.p_slot_width=32;
    seq.command.p_sync_bits=1; seq.command.p_delayed=1;
    seq.command.p_tx_widths='{16,0}; seq.command.p_rx_widths='{16,24};
    seq.command.p_tx_rights='{0,0}; seq.command.p_rx_rights='{1,0};
    seq.command.p_tx_lsbs='{0,0}; seq.command.p_rx_lsbs='{0,1};
    seq.command.p_samples='{32'h1234};
    seq.command.p_check_release=1;
    seq.start(agent.sequencer);
  endtask
~~~


Runtime qualification remains NOT_RUN.

## Split-slot shared returns

See [Receive independent left and right I2S return windows in one slot](split_slot_returns.md). Runtime qualification remains NOT_RUN.
