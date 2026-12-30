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

Use i2s_responder_pkg::packet for exchanges. The fields data, mask and side are 32-bit queues. Transfer ownership after posting. The default next_reply policy consumes a preloaded bus.replies entry or returns an empty zero-delay packet. Set blocking_reply only when a policy is ready to supply packets before their deadline. Missing data reads as zero. A reset cancels the in-flight task. Queue contents persist across reset so the testbench must remove stale policy entries before deassertion.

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
