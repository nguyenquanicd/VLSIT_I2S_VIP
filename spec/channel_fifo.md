# Per-channel I2S and TDM buffering

Configure the frame and masks first. Call configure_streams before serve() for independent nonblocking playback and recording. Leaving this call out retains whole-frame reply selection. Streaming uses per-slot FIFOs and optional frame-scoped fallback samples. Keep physical slot timing fixed during service. Use queue_formats for per-frame sample changes.

```systemverilog
  logic clk,rst_n,bclk,ws,sd,sd_return;
  i2s_responder_if peer(clk,rst_n,bclk,ws,sd,sd_return);
  initial begin
    peer.tdm=1; peer.slots=4; peer.sample_bits=24;
    peer.slot_bits=48; peer.one_bit_delay=1;
    peer.separate_return=1; peer.return_bits=40;
    peer.return_masks='{32'h5};
    peer.configure_streams(8,4,1,1);
    peer.empty_policy[0]=1;
    peer.empty_policy[2]=2;
    if(!peer.push_return(0,'{32'h12345678,32'h9a}))
      $fatal(1,"Invalid return sample");
    peer.serve();
  end
```

## Queue behavior

configure_streams takes playback depth, record depth, overwrite-oldest enable, WS validation enable and TDM sync pulse width in bit clocks (default one). Depths are positive sample counts per channel. Validation in stereo mode expects two slots. Set the pulse width to the controller sync_bits in TDM mode.

push_return(channel,words) accepts one sample in low-first 32-bit chunks, using the [duplex packing](duplex.md) for the return direction. False indicates invalid geometry, inactive streaming mode or a full queue. Only enabled return slots consume samples. Queue samples before frame start. Each frame reserves all its playback samples together. An interrupted frame consumes these reservations.

| empty_policy[channel] | Behavior on empty playback FIFO |
| --- | --- |
| 0 or absent | Send zero |
| 1 | Repeat the last reserved sample, initially zero |
| 2 | Release the line throughout the slot |

pop_capture(channel,words) returns false and clears words when empty. A completed frame contributes one sample per enabled input slot. A full FIFO discards the newest sample by default. Set overwrite to retain the newest instead. Neither direction blocks the serial clock. The UVM responder forwards both methods. Its observed port retains the complete frame independently of FIFO overflows.

## Diagnostics

The packet starved and overflowed masks have one bit per slot in low-first 32-bit groups. The side mask describes configured return slots even during a high-impedance underrun. Interface counters underruns and overruns are indexed by channel.

With WS validation enabled, code 2 marks a partial frame. sync_slot and sync_bit identify the first mismatched capture edge, count gives the number of completed slots and sync_errors increments. The partial frame remains visible in requests. It contributes no samples to the capture FIFOs. The responder waits for the next frame sync edge. At the last delayed bit either a next-frame indication or idle is allowed. Use the [BCLK gap timeout](bclk_gap_timeout.md) to report and recover from a mid-frame clock stop.

Reset clears playback, recorded and repeat history. Configuration and cumulative counters persist. Runtime qualification remains NOT_RUN.

## Mixed slot peers

See [Decode and respond to independent I2S and TDM slot formats per frame](mixed_peers.md). Runtime qualification remains NOT_RUN.

## Mixed slot FIFOs

See [Combine variable slot formats with per-channel I2S capture and playback](mixed_fifo.md). Runtime qualification remains NOT_RUN.

## Slot FIFO policies

See [Configure I2S slot FIFO policies and admit playback groups atomically](slot_fifo_policy.md). Runtime qualification remains NOT_RUN.

## Atomic capture groups

See [Pop I2S capture samples atomically across selected slots](capture_groups.md). Runtime qualification remains NOT_RUN.

## Playback commit on frame completion

See [Commit I2S playback samples only after a completed frame](playback_commit.md). Runtime qualification remains NOT_RUN.

## Slot FIFO fallback samples

See [I2S and TDM slot FIFO fallback samples](stream_fallback.md). Runtime qualification remains NOT_RUN.
