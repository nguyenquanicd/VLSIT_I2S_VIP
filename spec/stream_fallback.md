# I2S and TDM slot FIFO fallback samples

After configure_streams, call queue_stream_fallback to queue one frame layout with optional fallback samples. The API accepts the same slot formats as queue_formats, a physical-slot bit mask and the samples for the marked return slots in ascending slot order. Pack each sample in low-first 32-bit chunks using the width of that slot. Formats and fallback samples are validated together before adding the plan.

```systemverilog
import i2s_responder_pkg::*;
import i2s_vip_pkg::*;

function automatic void plan_frame(i2s_responder peer);
  frame_format_t formats;
  formats='{ '{16,16,0,0,0,0}, '{16,40,0,0,1,0} };
  if(!peer.queue_stream_fallback(formats,'{32'h2},'{32'h89abcdef,32'h12}))
    $fatal(1,"Invalid I2S fallback layout");
endfunction
```

A matching-width FIFO sample takes priority. If that slot has no usable sample, the responder transmits its frame fallback if configured, or applies its existing empty policy. A mismatched FIFO entry still follows hold_width. The request snapshot records starved for unusable FIFO heads and fallback_used for slots driven from the frame fallback. A fallback leaves FIFO repeat history unchanged.

With commit_on_frame_end enabled, a WS sync error retains the queued layout, its fallback and any reserved FIFO samples for the next frame. Capture continues through the existing per-slot FIFO for each completed frame. Reset clears the stream schedules and FIFOs.

This feature uses the existing slot timing. See [NXP I2S bus specification](https://www.nxp.com/docs/en/user-manual/UM11732.pdf#page=4) for I2S wire timing, and [slot streams](slot_stream.md) for the VIP's configurable TDM layout.

Runtime qualification remains NOT_RUN.
