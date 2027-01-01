# BCLK timing and shared return slots

Configure the interface before the driver and responder start. Keep settings fixed during traffic. The controller uses configure_bclk(falling, setup_length, hold_length, divisor). Rising-edge capture and one reference cycle per phase are the defaults. Falling-edge capture launches on the rising edge. Set the same invert_bclk bit on every responder. The passive decoder and the checker inside i2s_if follow the interface setting. The samples port retains the physical BCLK level.

The setup and hold intervals count reference cycles in units of 1/divisor. Each must span at least one reference cycle. An invalid configuration returns zero without changing the prior values. Fractional cycles accumulate across phases until idle or reconfiguration. For a continuous stream the mean bit rate is reference frequency times divisor divided by the sum of both lengths. The example alternates five and six reference periods per bit. Increase the watchdog and decode_limit to cover the longest frame. Choose idle_ws opposite the active frame sync level for TDM. Keep the default high for ordinary stereo.

~~~systemverilog
  import i2s_vip_pkg::*;
  task automatic setup_audio(virtual i2s_if bus,virtual i2s_responder_if peer);
    if(!bus.configure_bclk(1,5,6,2)) $fatal(1,"BCLK format");
    peer.invert_bclk=bus.invert_bclk;
    bus.idle_ws=0;
    peer.tdm=1; peer.release_unused=1;
    peer.separate_return=1; peer.return_masks='{32'h1};
    bus.idle();
  endtask
~~~

## More than one return source

Wire each responder output to the same resolved tri net and connect that net to sd_in. Set release_unused on every shared responder. Give each one a disjoint return_masks allocation and configure the controller and monitor for the union. With separate_return disabled, the capture mask also controls return slots. A released responder drives Z while idle, outside its sample bits and in excluded slots. It releases the last sample on the following launch edge. With release_unused cleared the responder keeps the legacy zero padding.

Prequeue replies before sync. A missing nonblocking reply supplies zeros in owned sample positions. Multiple active drivers can resolve to X. Undriven samples can read Z. Capture uses four-state storage. This digital bus model does not specify physical turnaround margins. Runtime qualification is deferred.

## Codec master clock

See [Codec MCLK for I2S and TDM](codec_mclk.md) for continuous MCLK generation from the configured frame ratio and passive MCLK/BCLK measurement.

## Mixed return formats

See [shared slot decoding](shared_formats.md) for separate peer widths, alignment, bit order and per-slot line diagnostics.

## Split-slot shared returns

See [Receive independent left and right I2S return windows in one slot](split_slot_returns.md). Runtime qualification remains NOT_RUN.
