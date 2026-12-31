# I2S responder

External-clock receiver and transmitter with WS alignment, frame sync and configurable TDM slot count.

## Connection

Compile sim/i2s_vip.f with UVM. Use i2s_responder_if on the peer side and connect external pins by name. clk is the reference clock and rst_n is asynchronous active low. The i2s_responder component in i2s_vip_pkg is a separate active component. Do not attach another active driver to its outputs. For non-default interface parameters, call serve directly from the testbench instead of using the default-width component.

~~~systemverilog
// In the build phase of an environment that owns a virtual interface named bus
uvm_config_db #(virtual i2s_responder_if)::set(this,"peer","vif",bus);
peer = i2s_vip_pkg::i2s_responder::type_id::create("peer",this);
~~~

Declare peer as i2s_vip_pkg::i2s_responder. The enclosing test owns phase objections. In UVM, subscribe to peer.observed. In direct mode, fork bus.serve() once and consume bus.requests directly. Do not use both consumers concurrently.

## Response policy

Use i2s_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Legacy queue contents persist by default. Set flush_on_reset to discard stale policy entries.

Use a rising frame pulse for TDM or falling WS for stereo. Set sample_bits <= slot_bits <= 32. Preload one packet per frame.

## Limits

Supply measured tuning and timing data for a specific oscillator. Set jitter so every edge interval stays positive. See [extension API](extensions.md) for details. No qualification results.

## Companion API

Call tdm_frame(width,slots,received) with one word per slot. For this framing use tdm=1, one_bit_delay=0 on the peer.

Use standalone interface tasks only with the corresponding driver quiescent, reset released and an external timeout. Do not run a second service loop on the same pins.


## Extended profile

[Behavioral fractional audio clock tracker and injected jitter](extensions.md). The extended profile documents optional modes beyond the baseline above. Verification is deferred.


## Measured clock time-error replay

See the [profile API and configuration](profiles.md). Runtime qualification is deferred.


## Charge-pump PLL clock synthesis

See the [advanced mode API and configuration](modes.md). Runtime qualification is deferred.


## Closed-loop PLL with measured tuning, jitter and time error

See the [combined mode API](combinations.md). Runtime qualification is deferred.


## Selectable slot alignment and active channel masks

See the [peer and monitor API](peer_modes.md). Runtime qualification is deferred.


## Slot-mask-specific frames

Key by active_slot_mask. A matching packet provides one return frame indexed by physical slot. A miss consumes the regular policy. Preload before the frame sync edge.

Call peer.post_key(key,response) or bus.post_key(key,response) before the selection point. Each key has its own FIFO. The call stores a packet copy. One matching selection consumes one entry. A keyed response does not create a reactive handshake. Configure blocking_reply only if the normal fallback packet can be provided in time.

### Reset and ownership

Each observation is a packet snapshot with a monotonically increasing ticket and the current reset epoch. The UVM post method copies its argument. Configure flush_on_reset before service to discard pending requests and queued responses at an asserted reset during service. This includes any keyed policies, AXI read replies, UART mirror or USB endpoint queues present in this interface. Configuration tables and mapped storage remain separate. The default retains queued traffic. Direct users can call discard_queued while service is quiescent. Runtime qualification remains deferred.


## Wide stereo and TDM

See [sample packing, frame sync and multiword masks](multislot.md).

## Asymmetric audio streams

See [independent sample formats and full-width frame policies](duplex.md).

## BCLK and slot ownership

See [audio clock and shared return configuration](clock_slots.md) for edge selection, rational phase lengths and high-impedance slots.

## Independent channel buffering

See [slot FIFOs and WS recovery](channel_fifo.md) for playback underruns, capture overflow and optional synchronization checks.
