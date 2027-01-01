# I²S and TDM BCLK gap recovery

Set `bclk_edge_timeout` on the responder interface before `serve()`. Zero preserves the existing behavior. With a nonzero limit, each pending capture or launch edge has that much time to arrive. Choose a limit larger than the longest valid BCLK phase, including configured jitter or idle gaps. The responder still waits indefinitely for the initial WS edge while idle.

After a frame has begun, an expired edge wait publishes a partial packet with code 3 and increments `bclk_timeouts`. Its `count` contains the number of completed slots. `sync_slot` and `sync_bit` locate the next incomplete sample position. The responder clears internal sync alignment, restores the return line to its configured idle level and waits for a fresh WS start edge. No partial capture is committed to the capture FIFOs. Deferred playback and its queued layout remain available, while the default FIFO policy has already consumed reservations taken at frame start.

With return release enabled, a stopped clock after the last capture also releases the return line when the final launch wait expires. The completed frame remains published once. The edge timer applies to BCLK waits, including the initial delayed launch, and is independent of external reply callbacks.

For passive decoding, set `i2s_cfg.monitor_bclk_gap_timeout` to a limit greater than the longest valid interval **between capture edges**. An in-progress observation expires on a reference sample after that limit and reports `BCLK gap timeout`. The reference clock must continue during the stall. Passive decoding retains the sampled WS history and reacquires on a subsequent valid frame boundary. Idle gaps between complete frames are allowed.

[TI audio serial interface clocking configurations](https://www.ti.com/lit/an/slaa469a/slaa469a.pdf#page=5)

Runtime qualification remains NOT_RUN.
