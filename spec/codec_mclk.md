# Codec MCLK for I2S and TDM

Use `i2s_if.mclk` for codecs that need a separate system clock. Configure BCLK with `configure_bclk` first. Then call `configure_mclk_for_frame(channels, slot_width, mclk_fs)` and enable the clock with `codec_clock.enable(1)`. MCLK runs continuously, including before a command starts and while BCLK is idle. This lets the bench provide codec clock startup ahead of serial traffic.

For continuous traffic the nominal BCLK/frame ratio is `channels × slot_width`. The generator derives MCLK's period in reference cycles using that ratio, the configured BCLK phase durations and `mclk_fs`, the requested MCLK/frame ratio. The result must permit at least two reference cycles per MCLK period. Fractional periods accumulate over time and alternate the extra high or low tick in odd-length periods. The resulting average rate follows the configured ratio, with individual pulse widths quantized to the reference clock. This establishes a common frequency reference while allowing the existing BCLK driver to pause between commands.

~~~systemverilog
// 64 BCLK cycles per stereo frame and 256 MCLK cycles per frame.
// BCLK runs at one eighth of ref_clk, and MCLK at one half.
if(!bus.configure_bclk(0,4,4) ||
   !bus.configure_mclk_for_frame(2,32,256) ||
   !bus.codec_clock.enable(1))
  $fatal(1,"Unsupported audio clock configuration");
~~~

For TDM, pass the full slot count and slot width, including unused slots. Select ratios from the connected codec's mode. Stop MCLK with `codec_clock.enable(0)` and wait for `codec_clock.running` to clear before changing clock parameters. Disable finishes any active high pulse. Reset forces MCLK low and clears its phase accumulator. An enabled configuration restarts after reset. To generate MCLK alongside an external BCLK source, instantiate `i2s_codec_clock_if` independently and call `configure(period_num, period_den)` with the desired period in reference-clock cycles.

## Passive clock ratios

Instantiate `i2s_clock_ratio_monitor` on the observed MCLK, BCLK and WS lines. Configure `FRAME_BITS` for BCLK cycles per frame and `MCLK_FS` for MCLK cycles per frame. Set `FRAME_LEVEL` to the WS level indicating the beginning of a frame, such as 0 for ordinary stereo or 1 for active-high TDM sync. Set `FALLING_BCLK` if serial data is sampled on falling BCLK. Use a reference clock that samples every high and low phase of both observed clocks.

The monitor measures between successive frame-start transitions recognized on the selected BCLK sampling edge. Each report contains the BCLK capture edges and MCLK rising edges in that interval. Edges simultaneous with the frame start belong to the new interval. A startup interval begins only after a sampled transition into `FRAME_LEVEL`. A nonzero `FRAME_TIMEOUT_TICKS` reports an incomplete interval if the next frame start fails to arrive. Use zero for streams with unbounded gaps, or disarm the monitor across deliberate link idle.

| Report flag | Meaning |
| --- | --- |
| 0 | MCLK count differs from `MCLK_FS` by more than `MCLK_TOLERANCE`. |
| 1 | BCLK count differs from `FRAME_BITS`. |
| 2 | An observed pin was unknown during the measured interval. |
| 3 | The frame timeout expired. |

Read the snapshot when `report_valid` asserts. For asynchronous or quantized clock setups, set `MCLK_TOLERANCE` to the allowed difference at the frame boundary. Runtime qualification remains NOT_RUN.

[TI PCM3168A datasheet, serial format, system clock and bit-clock ratios](https://www.ti.com/lit/ds/symlink/pcm3168a.pdf#page=33)
